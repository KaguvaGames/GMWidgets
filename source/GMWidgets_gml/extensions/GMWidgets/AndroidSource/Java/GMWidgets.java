package ${YYAndroidPackageName};

import ${YYAndroidPackageName}.GMExtWire.GMFunction;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.os.Handler;
import android.os.Looper;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/**
 * GMWidgets for Android: the functions the game calls. The work that also happens while the game is closed (drawing widgets, the
 * schedule, background buttons) is in GMWidgetsCore; GMWidgetsRenderer turns a scene into RemoteViews.
 *
 * Callbacks: each request is answered exactly once, with one JSON string. Taps reach the game only while it is in front; until then
 * they wait in a file, so none is lost when Android ends the process.
 */
public class GMWidgets extends GMWidgetsInternal {
    static final String EXTRA_TAP = "gmwidgets_tap";
    private static final int PIN_WAIT_MS = 1200;

    static volatile GMWidgets instance;

    private final Handler main = new Handler(Looper.getMainLooper());
    private String error = "";
    private GMFunction tapListener;
    private GMFunction pinCallback;
    private volatile boolean inFront = true;
    private boolean launchRead = false;

    public GMWidgets() { instance = this; }

    private static Context context() {
        Activity a = RunnerActivity.CurrentActivity;
        return a == null ? null : a.getApplicationContext();
    }

    private int result(int code, String message) { error = code == 0 ? "" : message; return code; }

    static String reply(int code, String message) {
        JSONObject o = new JSONObject();
        try { o.put("success", code == 0 ? 1 : 0).put("error", code).put("message", code == 0 ? "" : message); } catch (JSONException e) { /* never */ }
        return o.toString();
    }

    // ---- life of the game -------------------------------------------------------------------------------------------

    @Override public void onPause() { inFront = false; }

    @Override
    public void onResume() {
        inFront = true;
        deliver();
        // Android tells us when a widget was added, not when the player closed the request: once the game is back, wait a moment
        main.postDelayed(() -> pinDone(GMWidgetsCore.NOT_ALLOWED, "the player didn't add the widget"), PIN_WAIT_MS);
    }

    @Override public void onNewIntent(Intent intent) { readIntent(intent, false); deliver(); }

    /** A tap that opened the game: put it in the queue behind the background taps */
    private void readIntent(Intent intent, boolean launched) {
        Context c = context();
        if (c == null || intent == null || !intent.hasExtra(EXTRA_TAP)) return;
        String tap = intent.getStringExtra(EXTRA_TAP);
        intent.removeExtra(EXTRA_TAP);
        if ((intent.getFlags() & Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0) return;   // opened from the recent apps: an old tap
        GMWidgetsCore.queueTap(c, tap, false, launched);
    }

    /** Hands the waiting taps to the game, when it is in front and listening */
    void deliver() {
        Context c = context();
        GMFunction l;
        synchronized (this) { l = tapListener; }
        if (c == null || l == null || !inFront) return;
        JSONArray all = GMWidgetsCore.takeTaps(c);
        for (int i = 0; i < all.length(); i++) l.call(all.optJSONObject(i).toString());
    }

    // ---- functions --------------------------------------------------------------------------------------------------

    @Override public String widgets_native_last_error() { return error; }

    @Override
    public String widgets_native_info() {
        Context c = context();
        JSONObject o = new JSONObject();
        JSONArray f = new JSONArray();
        f.put(0).put(2);                                                // home screen, background buttons
        if (c != null && GMWidgetsCore.canPin(c)) f.put(3);             // "add to home screen?"
        try { o.put("os", "android").put("features", f).put("storage", c != null ? 1 : 0).put("app_group", ""); } catch (JSONException e) { /* never */ }
        return o.toString();
    }

    @Override
    public int widgets_native_publish(String kind, String json) {
        Context c = context();
        if (c == null) return result(GMWidgetsCore.STORAGE, "the app is not ready");
        if (!GMWidgetsCore.saveScene(c, kind, json)) return result(GMWidgetsCore.IO_ERROR, "could not save the widget");
        GMWidgetsCore.refreshLater(c, kind);
        return result(0, "");
    }

    @Override
    public int widgets_native_clear(String kind) {
        Context c = context();
        if (c == null) return result(GMWidgetsCore.STORAGE, "the app is not ready");
        GMWidgetsCore.deleteScene(c, kind);
        GMWidgetsCore.refreshLater(c, kind);
        return result(0, "");
    }

    @Override
    public int widgets_native_image(String name, String path) {
        Context c = context();
        if (c == null) return result(GMWidgetsCore.STORAGE, "the app is not ready");
        if (path.isEmpty()) { GMWidgetsCore.imageFile(c, name).delete(); return result(0, ""); }
        return GMWidgetsCore.copyImage(c, name, path) ? result(0, "") : result(GMWidgetsCore.IO_ERROR, "could not read the picture " + path);
    }

    @Override
    public int widgets_native_installed(GMFunction callback) {
        Context c = context();
        if (c == null) { callback.call(reply(GMWidgetsCore.STORAGE, "the app is not ready")); return result(GMWidgetsCore.STORAGE, "the app is not ready"); }
        JSONObject o = new JSONObject();
        try { o.put("success", 1).put("error", 0).put("message", "").put("widgets", GMWidgetsCore.installed(c)); } catch (JSONException e) { /* never */ }
        callback.call(o.toString());
        return result(0, "");
    }

    @Override
    public int widgets_native_request_add(String kind, GMFunction callback) {
        Context c = context();
        int code = 0;
        String why = "";
        GMFunction old;
        synchronized (this) { old = pinCallback; }
        if (c == null) { code = GMWidgetsCore.STORAGE; why = "the app is not ready"; }
        else if (old != null) { code = GMWidgetsCore.FAILED; why = "another request is open"; }
        else if (!GMWidgetsCore.canPin(c)) { code = GMWidgetsCore.NOT_SUPPORTED; why = "this home screen can't be asked to add a widget (Android 8 or later)"; }
        else {
            synchronized (this) { pinCallback = callback; }
            why = GMWidgetsCore.requestPin(c, kind);
            if (why.isEmpty()) return result(0, "");
            code = GMWidgetsCore.FAILED;
            synchronized (this) { pinCallback = null; }
        }
        callback.call(reply(code, why));
        return result(code, why);
    }

    void pinDone(int code, String message) {
        GMFunction cb;
        synchronized (this) { cb = pinCallback; pinCallback = null; }
        if (cb != null) cb.call(reply(code, message));
    }

    @Override
    public int widgets_native_listen(GMFunction callback) {
        synchronized (this) { tapListener = callback; }
        Activity a = RunnerActivity.CurrentActivity;
        if (a != null && !launchRead) { launchRead = true; readIntent(a.getIntent(), true); }
        deliver();
        return result(0, "");
    }

    // ---- Live Activities are an iPhone feature ------------------------------------------------------------------------

    private static final String NO_LIVE = "Live Activities exist on iOS only";

    @Override
    public String widgets_native_live_start(String json) {
        JSONObject o = new JSONObject();
        try { o.put("id", "").put("error", GMWidgetsCore.NOT_SUPPORTED).put("message", NO_LIVE); } catch (JSONException e) { /* never */ }
        return o.toString();
    }
    @Override public int widgets_native_live_update(String id, String json, GMFunction callback) { return noLive(callback); }
    @Override public int widgets_native_live_end(String id, String json, GMFunction callback) { return noLive(callback); }
    private int noLive(GMFunction callback) {
        callback.call(reply(GMWidgetsCore.NOT_SUPPORTED, NO_LIVE));
        return result(GMWidgetsCore.NOT_SUPPORTED, NO_LIVE);
    }
    @Override public String widgets_native_live_list() { return "[]"; }
    @Override public int widgets_native_live_listen(GMFunction callback) { return result(GMWidgetsCore.NOT_SUPPORTED, NO_LIVE); }
}
