package ${YYAndroidPackageName};

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProviderInfo;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ActivityInfo;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Bundle;
import android.util.Log;
import android.util.SizeF;
import android.widget.RemoteViews;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.Iterator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * Everything that must work while the game is closed. The files (in files/gmwidgets_data): kind_<id>.json = the scene, shown_<id> = the
 * state a background button chose, taps.json = taps the game hasn't heard of, images/<name>.png.
 */
final class GMWidgetsCore {
    static final int OK = 0, NOT_SUPPORTED = -1, NOT_FOUND = -3, STORAGE = -4, NOT_ALLOWED = -6, IO_ERROR = -7, FAILED = -8;
    static final String TAG = "GMWidgets";
    static final ExecutorService WORK = Executors.newSingleThreadExecutor();
    private static final Object LOCK = new Object();
    private static final int MAX_TAPS = 100;

    private GMWidgetsCore() { }

    // ---- files ------------------------------------------------------------------------------------------------------

    static File folder(Context c) { File f = new File(c.getFilesDir(), "gmwidgets_data"); f.mkdirs(); return f; }
    static String safe(String name) { return name.replaceAll("[^A-Za-z0-9_-]", "_"); }
    static File imageFile(Context c, String name) { File f = new File(folder(c), "images"); f.mkdirs(); return new File(f, safe(name) + ".png"); }
    private static File sceneFile(Context c, String kind) { return new File(folder(c), "kind_" + safe(kind) + ".json"); }
    private static File shownFile(Context c, String kind) { return new File(folder(c), "shown_" + safe(kind)); }

    static String read(File f) {
        if (!f.exists()) return "";
        try (InputStream in = new FileInputStream(f)) {
            byte[] b = new byte[(int) f.length()];
            int n = 0, r;
            while (n < b.length && (r = in.read(b, n, b.length - n)) > 0) n += r;
            return new String(b, 0, n, StandardCharsets.UTF_8);
        } catch (Exception e) { return ""; }
    }
    /** Writes beside the file and swaps: a reader never sees half a file */
    static boolean write(File f, String text) {
        File t = new File(f.getPath() + ".tmp");
        try (OutputStream o = new FileOutputStream(t)) { o.write(text.getBytes(StandardCharsets.UTF_8)); }
        catch (Exception e) { Log.e(TAG, "write " + f, e); return false; }
        return t.renameTo(f);
    }
    static boolean copyImage(Context c, String name, String path) {
        File out = imageFile(c, name), t = new File(out.getPath() + ".tmp");
        try (InputStream in = new FileInputStream(path); OutputStream o = new FileOutputStream(t)) {
            byte[] b = new byte[65536];
            int n;
            while ((n = in.read(b)) > 0) o.write(b, 0, n);
        } catch (Exception e) { Log.e(TAG, "image " + name, e); return false; }
        return t.renameTo(out);
    }

    static boolean saveScene(Context c, String kind, String json) {
        synchronized (LOCK) { shownFile(c, kind).delete(); return write(sceneFile(c, kind), json); }
    }
    static void deleteScene(Context c, String kind) { synchronized (LOCK) { shownFile(c, kind).delete(); sceneFile(c, kind).delete(); } }
    static void showState(Context c, String kind, String state) { synchronized (LOCK) { write(shownFile(c, kind), state); } }

    // ---- taps ---------------------------------------------------------------------------------------------------------

    static void queueTap(Context c, String tap, boolean background, boolean launched) {
        if (tap == null) return;
        synchronized (LOCK) {
            File f = new File(folder(c), "taps.json");
            JSONArray all;
            try { all = new JSONArray(read(f)); } catch (JSONException e) { all = new JSONArray(); }
            try {
                JSONObject o = new JSONObject(tap);
                o.put("time", System.currentTimeMillis() / 1000.0).put("background", background ? 1 : 0).put("launched", launched ? 1 : 0);
                while (all.length() >= MAX_TAPS) all.remove(0);
                all.put(o);
            } catch (JSONException e) { return; }
            write(f, all.toString());
        }
    }
    static JSONArray takeTaps(Context c) {
        synchronized (LOCK) {
            File f = new File(folder(c), "taps.json");
            String t = read(f);
            f.delete();
            try { return new JSONArray(t); } catch (JSONException e) { return new JSONArray(); }
        }
    }

    // ---- the widgets of this game ---------------------------------------------------------------------------------------

    /** The kind id of a provider class, from the manifest; null when the option is off */
    static String kindOf(Context c, Class<?> slot) {
        try {
            ActivityInfo i = c.getPackageManager().getReceiverInfo(new ComponentName(c, slot), PackageManager.GET_META_DATA);
            Object v = i.metaData == null ? null : i.metaData.get("gmwidgets.kind");
            return v == null ? null : String.valueOf(v);
        } catch (PackageManager.NameNotFoundException e) { return null; }
    }
    static ComponentName provider(Context c, String kind) {
        for (Class<?> s : GMWidgetsProvider.slots()) if (kind != null && kind.equals(kindOf(c, s))) return new ComponentName(c, s);
        return null;
    }
    static int[] widgetIds(Context c, String kind) {
        ComponentName p = provider(c, kind);
        int[] ids = p == null ? null : AppWidgetManager.getInstance(c).getAppWidgetIds(p);
        return ids == null ? new int[0] : ids;
    }
    static JSONArray installed(Context c) {
        JSONArray out = new JSONArray();
        for (Class<?> s : GMWidgetsProvider.slots()) {
            String kind = kindOf(c, s);
            if (kind == null) continue;
            for (int id : widgetIds(c, kind)) {
                SizeF z = sizes(c, id).get(0);
                try {
                    out.put(new JSONObject().put("kind", kind).put("family", nearest(z.getWidth(), z.getHeight(), null))
                            .put("width", Math.round(z.getWidth())).put("height", Math.round(z.getHeight())));
                } catch (JSONException e) { /* never */ }
            }
        }
        return out;
    }

    static boolean canPin(Context c) { return Build.VERSION.SDK_INT >= 26 && AppWidgetManager.getInstance(c).isRequestPinAppWidgetSupported(); }
    /** "" or what went wrong */
    static String requestPin(Context c, String kind) {
        ComponentName p = provider(c, kind);
        if (p == null) return "no widget \"" + kind + "\" in the app";
        if (Build.VERSION.SDK_INT < 26) return "Android 8 or later is needed";
        Bundle b = new Bundle();
        RemoteViews look = null;
        try { look = previewLook(c, kind, scene(c, kind), p); } catch (RuntimeException e) { Log.w(TAG, "preview: " + e); }
        if (look != null) b.putParcelable(AppWidgetManager.EXTRA_APPWIDGET_PREVIEW, look);
        Intent done = new Intent(c, GMWidgetsActions.class).setAction(GMWidgetsActions.PINNED);
        PendingIntent pi = PendingIntent.getBroadcast(c, 1, done, PendingIntent.FLAG_UPDATE_CURRENT | mutable());
        try { return AppWidgetManager.getInstance(c).requestPinAppWidget(p, b, pi) ? "" : "the home screen refused the request"; }
        catch (RuntimeException e) { return String.valueOf(e.getMessage()); }
    }

    static int immutable() { return Build.VERSION.SDK_INT >= 23 ? PendingIntent.FLAG_IMMUTABLE : 0; }
    private static int mutable() { return Build.VERSION.SDK_INT >= 31 ? PendingIntent.FLAG_MUTABLE : 0; }   // Android adds the widget id to it

    // ---- sizes ------------------------------------------------------------------------------------------------------------

    /** The sizes (dp) one widget can have: from Android 12 the exact list, before that portrait and landscape */
    static List<SizeF> sizes(Context c, int id) {
        AppWidgetManager m = AppWidgetManager.getInstance(c);
        Bundle o = m.getAppWidgetOptions(id);
        List<SizeF> out = new ArrayList<>();
        if (Build.VERSION.SDK_INT >= 31 && o != null) {
            ArrayList<SizeF> l = o.getParcelableArrayList(AppWidgetManager.OPTION_APPWIDGET_SIZES);
            if (l != null) for (SizeF z : l) if (z.getWidth() > 1 && z.getHeight() > 1 && out.size() < 8) out.add(z);
        }
        if (out.isEmpty() && o != null) {
            int w1 = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH), w2 = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH);
            int h1 = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT), h2 = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT);
            if (w1 > 1 && h2 > 1) out.add(new SizeF(w1, h2));          // portrait
            if (w2 > 1 && h1 > 1) out.add(new SizeF(w2, h1));          // landscape
        }
        if (out.isEmpty()) {
            AppWidgetProviderInfo i = m.getAppWidgetInfo(id);
            float d = c.getResources().getDisplayMetrics().density;
            out.add(i != null && i.minWidth > 0 ? new SizeF(i.minWidth / d, i.minHeight / d) : new SizeF(158, 158));
        }
        return out;
    }

    private static final Object[][] FAMILIES = { { "small", 158.0, 158.0 }, { "medium", 338.0, 158.0 }, { "large", 338.0, 354.0 } };
    /** The template size that is closest to w x h, of those in fam (null = all) */
    static String nearest(double w, double h, JSONObject fam) {
        String best = null;
        double least = 1e9;
        for (Object[] f : FAMILIES) {
            if (fam != null && !fam.has((String) f[0])) continue;
            double d = Math.abs(Math.log(w / (double) f[1])) + Math.abs(Math.log(h / (double) f[2]));
            if (d < least) { least = d; best = (String) f[0]; }
        }
        return best;
    }

    // ---- what to show now ---------------------------------------------------------------------------------------------------

    static JSONObject scene(Context c, String kind) {
        synchronized (LOCK) { try { return new JSONObject(read(sceneFile(c, kind))); } catch (JSONException e) { return null; } }
    }
    /** The sizes to draw: the state a button chose, or the newest schedule entry that has begun */
    private static JSONObject familiesNow(Context c, String kind, JSONObject scene, double now) {
        String shown;
        synchronized (LOCK) { shown = read(shownFile(c, kind)); }
        JSONObject st = shown.isEmpty() ? null : scene.optJSONObject("states");
        if (st != null && st.optJSONObject(shown) != null) return st.optJSONObject(shown).optJSONObject("fam");
        JSONArray e = scene.optJSONArray("entries");
        JSONObject out = null;
        for (int i = 0; e != null && i < e.length(); i++) if (i == 0 || e.optJSONObject(i).optDouble("at") <= now) out = e.optJSONObject(i).optJSONObject("fam");
        return out;
    }
    /** The next moment the widget must be drawn again: a schedule entry, the end of a countdown, a step of a timed bar; 0 = never */
    private static double nextChange(Context c, String kind, JSONObject scene, JSONObject fam, double now) {
        double next = Double.MAX_VALUE;
        JSONArray e = scene.optJSONArray("entries");
        for (int i = 1; e != null && i < e.length(); i++) { double at = e.optJSONObject(i).optDouble("at"); if (at > now) next = Math.min(next, at); }
        for (Iterator<String> k = fam.keys(); k.hasNext(); ) {
            JSONArray els = fam.optJSONObject(k.next()).optJSONArray("els");
            for (int i = 0; els != null && i < els.length(); i++) {
                JSONObject el = els.optJSONObject(i);
                String t = el.optString("t");
                double to = el.optDouble("to", 0);
                if (t.equals("cd") && !el.optBoolean("up") && to > now) next = Math.min(next, to);
                if ((t.equals("bar") || t.equals("ring")) && el.has("from") && to > now) {
                    double from = el.optDouble("from");
                    next = Math.min(next, from > now ? from : Math.min(to, now + Math.max(60, (to - from) / 20)));
                }
            }
        }
        return next == Double.MAX_VALUE ? 0 : next;
    }

    // ---- drawing on the home screen --------------------------------------------------------------------------------------------

    /** The texts a kind shows now, for the log: what is on the home screen can be checked without a picture */
    private static String texts(JSONObject fam) {
        java.util.Set<String> out = new java.util.LinkedHashSet<>();
        for (Iterator<String> k = fam.keys(); k.hasNext(); ) {
            JSONArray els = fam.optJSONObject(k.next()).optJSONArray("els");
            for (int i = 0; els != null && i < els.length(); i++) if (els.optJSONObject(i).optString("t").equals("txt")) out.add(els.optJSONObject(i).optString("s"));
        }
        return out.toString();
    }

    static void refreshLater(Context c, String kind) { WORK.execute(() -> refresh(c, kind)); }

    /** Draws every copy of a kind. On the WORK thread. */
    static void refresh(Context c, String kind) {
        if (kind == null) return;
        try {
            int[] ids = widgetIds(c, kind);
            JSONObject scene = scene(c, kind);
            if (ids.length == 0) { setAlarm(c, kind, 0); preview(c, kind, scene); return; }
            AppWidgetManager m = AppWidgetManager.getInstance(c);
            for (int id : ids) {
                // a phone refuses widgets whose pictures are too large for its screen: try again with smaller ones
                for (float quality = 1; quality > 0.2f; quality *= 0.6f) {
                    RemoteViews v = build(c, kind, scene, id, quality);
                    try { m.updateAppWidget(id, v); break; }
                    catch (IllegalArgumentException e) { Log.w(TAG, "widget too large, smaller pictures: " + e.getMessage()); }
                }
            }
            double now = System.currentTimeMillis() / 1000.0;
            JSONObject fam = scene == null ? null : familiesNow(c, kind, scene, now);
            Log.i(TAG, "home screen: " + kind + ", " + ids.length + " on it" + (fam == null ? ", nothing published" : ", texts " + texts(fam)));
            setAlarm(c, kind, fam == null ? 0 : nextChange(c, kind, scene, fam, now));
            preview(c, kind, scene);
        } catch (RuntimeException e) { Log.e(TAG, "refresh " + kind, e); }
    }

    private static RemoteViews build(Context c, String kind, JSONObject scene, int id, float quality) {
        List<SizeF> z = sizes(c, id);
        float q = quality / (float) Math.sqrt(z.size());                 // all the sizes travel together
        if (Build.VERSION.SDK_INT >= 31) {
            Map<SizeF, RemoteViews> all = new LinkedHashMap<>();
            for (SizeF s : z) all.put(s, lookOrEmpty(c, kind, scene, s, q));
            return new RemoteViews(all);
        }
        RemoteViews portrait = lookOrEmpty(c, kind, scene, z.get(0), q);
        return z.size() < 2 ? portrait : new RemoteViews(lookOrEmpty(c, kind, scene, z.get(1), q), portrait);
    }
    private static RemoteViews lookOrEmpty(Context c, String kind, JSONObject scene, SizeF s, float q) {
        RemoteViews v = look(c, kind, scene, s, q);
        return v != null ? v : GMWidgetsRenderer.empty(c, kind);
    }
    /** null when there is nothing to show */
    private static RemoteViews look(Context c, String kind, JSONObject scene, SizeF s, float q) {
        if (scene == null) return null;
        double now = System.currentTimeMillis() / 1000.0;
        JSONObject fam = familiesNow(c, kind, scene, now);
        String name = fam == null ? null : nearest(s.getWidth(), s.getHeight(), fam);
        return name == null ? null : new GMWidgetsRenderer(c, kind, now, q).draw(fam.optJSONObject(name), s.getWidth(), s.getHeight());
    }

    /** How the kind looks now, as one picture, in the size the phone adds it */
    private static RemoteViews previewLook(Context c, String kind, JSONObject scene, ComponentName p) {
        AppWidgetProviderInfo info = null;
        for (AppWidgetProviderInfo i : AppWidgetManager.getInstance(c).getInstalledProviders()) if (i.provider.equals(p)) info = i;
        float d = c.getResources().getDisplayMetrics().density;
        // about the size of 2x2, 4x2 and 4x4 cells on a phone
        SizeF z = info == null ? new SizeF(172, 224) : new SizeF(info.minWidth / d > 200 ? 360 : 172, info.minHeight / d > 200 ? 464 : 224);
        RemoteViews v = look(c, kind, scene, z, 1);
        return v == null ? null : GMWidgetsRenderer.flat(c, v, Math.round(z.getWidth() * d), Math.round(z.getHeight() * d));
    }
    private static final Map<String, Long> previewTime = new HashMap<>();
    /** Android 15: the widget list shows the real look instead of a fixed picture. Android allows about 2 an hour. */
    private static void preview(Context c, String kind, JSONObject scene) {
        if (Build.VERSION.SDK_INT < 35 || scene == null) return;
        Long last = previewTime.get(kind);
        if (last != null && System.currentTimeMillis() - last < 3600000L) return;
        previewTime.put(kind, System.currentTimeMillis());
        ComponentName p = provider(c, kind);
        if (p == null) return;
        try {
            RemoteViews v = previewLook(c, kind, scene, p);
            if (v != null) AppWidgetManager.class.getMethod("setWidgetPreview", ComponentName.class, int.class, RemoteViews.class)
                    .invoke(AppWidgetManager.getInstance(c), p, AppWidgetProviderInfo.WIDGET_CATEGORY_HOME_SCREEN, v);
        } catch (Exception e) { Log.w(TAG, "preview: " + e); }
    }

    // ---- the schedule ------------------------------------------------------------------------------------------------------------

    /** One alarm for each kind. It doesn't wake a sleeping phone: the widget changes when the screen goes on. at = unix seconds, 0 = none */
    static void setAlarm(Context c, String kind, double at) {
        if (kind == null) return;
        AlarmManager am = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
        Intent i = new Intent(c, GMWidgetsActions.class).setAction(GMWidgetsActions.ALARM).putExtra("kind", kind);
        PendingIntent pi = PendingIntent.getBroadcast(c, ("alarm " + kind).hashCode(), i, PendingIntent.FLAG_UPDATE_CURRENT | immutable());
        if (at <= 0) { am.cancel(pi); return; }
        long ms = (long) (at * 1000) + 50;
        try {
            if (Build.VERSION.SDK_INT < 31 || am.canScheduleExactAlarms()) am.setExact(AlarmManager.RTC, ms, pi);
            else am.setWindow(AlarmManager.RTC, ms, 600000L, pi);    // Android 12+ without the exact alarm permission: up to 10 minutes late
        } catch (RuntimeException e) { am.set(AlarmManager.RTC, ms, pi); }
    }
}
