package ${YYAndroidPackageName};

import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Canvas;
import android.graphics.LinearGradient;
import android.graphics.Paint;
import android.graphics.Path;
import android.graphics.PorterDuff;
import android.graphics.PorterDuffXfermode;
import android.graphics.RectF;
import android.graphics.Shader;
import android.graphics.Typeface;
import android.graphics.drawable.BitmapDrawable;
import android.graphics.drawable.Drawable;
import android.net.Uri;
import android.os.Build;
import android.os.SystemClock;
import android.text.Layout;
import android.text.SpannableString;
import android.text.Spanned;
import android.text.StaticLayout;
import android.text.TextPaint;
import android.text.style.StyleSpan;
import android.text.style.TypefaceSpan;
import android.util.DisplayMetrics;
import android.util.TypedValue;
import android.view.View;
import android.widget.RemoteViews;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.io.File;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.Iterator;
import java.util.List;
import java.util.Map;

/**
 * Turns one size of a scene (see scripts/GMWidgets_layout) into RemoteViews. Panels, pictures, bars and rings that follow each other
 * are painted into one bitmap; texts are real TextViews and countdowns Chronometers, so they stay sharp and run by themselves.
 * A home screen cell has any shape: positions stretch to it, text and round shapes keep their form.
 */
final class GMWidgetsRenderer {
    private final Context c;
    private final String kind, pkg;
    private final double now;
    private final float quality, density;
    private float sx, sy, k;           // points -> pixels: across, down, and for sizes
    private int width, height;
    private float scale = 1;           // bitmap pixels for one screen pixel
    private boolean cutCorners;
    private final Map<String, Bitmap> images = new HashMap<>();

    GMWidgetsRenderer(Context c, String kind, double now, float quality) {
        this.c = c; this.kind = kind; this.now = now; this.quality = quality;
        pkg = c.getPackageName();
        density = c.getResources().getDisplayMetrics().density;
    }

    private static int id(Context c, String name, String type) { return c.getResources().getIdentifier(name, type, c.getPackageName()); }

    /** Nothing published yet: the game's icon, a tap opens the game */
    static RemoteViews empty(Context c, String kind) {
        RemoteViews v = new RemoteViews(c.getPackageName(), id(c, "gmwidgets_empty", "layout"));
        Bitmap b = icon(c);
        if (b != null) v.setImageViewBitmap(id(c, "gmw_icon", "id"), b);
        v.setOnClickPendingIntent(android.R.id.background, open(c, kind, "", ""));
        return v;
    }
    private static Bitmap icon(Context c) {
        try {
            Drawable d = c.getPackageManager().getApplicationIcon(c.getPackageName());
            if (d instanceof BitmapDrawable) { Bitmap b = ((BitmapDrawable) d).getBitmap(); return b.getWidth() > 192 ? Bitmap.createScaledBitmap(b, 192, 192, true) : b; }
            Bitmap b = Bitmap.createBitmap(192, 192, Bitmap.Config.ARGB_8888);
            d.setBounds(0, 0, 192, 192);
            d.draw(new Canvas(b));
            return b;
        } catch (Exception e) { return null; }
    }

    /** The whole look as one picture. The phone's widget list and its "add" question show a preview in a box of any size,
     *  where views placed for one size would fall apart. */
    static RemoteViews flat(Context c, RemoteViews look, int w, int h) {
        View v = look.apply(c, new android.widget.FrameLayout(c));
        v.measure(View.MeasureSpec.makeMeasureSpec(w, View.MeasureSpec.EXACTLY), View.MeasureSpec.makeMeasureSpec(h, View.MeasureSpec.EXACTLY));
        v.layout(0, 0, w, h);
        Bitmap b = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888);
        v.draw(new Canvas(b));
        RemoteViews one = new RemoteViews(c.getPackageName(), id(c, "gmwidgets_image", "layout"));
        one.setImageViewBitmap(id(c, "gmw_view", "id"), b);
        return one;
    }

    RemoteViews draw(JSONObject f, float wDp, float hDp) {
        width = Math.max(1, Math.round(wDp * density));
        height = Math.max(1, Math.round(hDp * density));
        sx = width / (float) f.optDouble("w", 158);
        sy = height / (float) f.optDouble("h", 158);
        k = Math.min(sx, sy);
        cutCorners = Build.VERSION.SDK_INT < 31;                          // from Android 12 the home screen cuts them itself
        JSONArray els = f.optJSONArray("els");
        if (els == null) els = new JSONArray();

        // Android allows 1.5 screens of pictures for a widget: stay under one
        long area = 0;
        for (List<JSONObject> g : groups(els)) if (!g.isEmpty() && graphic(g.get(0))) { RectF r = union(g); area += (long) (r.width() * r.height()); }
        DisplayMetrics dm = c.getResources().getDisplayMetrics();
        double most = dm.widthPixels * (double) dm.heightPixels * quality * quality;
        scale = area > most ? (float) Math.sqrt(most / area) : 1;
        if (quality < 1) scale = Math.min(scale, Math.max(quality, 0.5f));

        RemoteViews root = new RemoteViews(pkg, id(c, "gmwidgets_root", "layout"));
        root.removeAllViews(android.R.id.background);
        for (List<JSONObject> g : groups(els)) {
            JSONObject e = g.get(0);
            RemoteViews v = null;
            if (graphic(e)) v = picture(g);
            else switch (e.optString("t")) {
                case "txt": v = text(e, e.optString("s")); break;
                case "cd": v = countdown(e); break;
                case "cus": v = custom(e); break;
                case "tap": v = tap(e); break;
            }
            if (v != null) root.addView(android.R.id.background, v);
        }
        JSONObject t = f.optJSONObject("tap");
        root.setOnClickPendingIntent(android.R.id.background, open(c, kind, t == null ? "" : t.optString("a"), t == null ? "" : t.optString("d")));
        return root;
    }

    // ---- geometry -----------------------------------------------------------------------------------------------------

    private static boolean graphic(JSONObject e) { String t = e.optString("t"); return t.equals("rect") || t.equals("img") || t.equals("bar") || t.equals("ring"); }
    private static List<List<JSONObject>> groups(JSONArray els) {
        List<List<JSONObject>> out = new ArrayList<>();
        for (int i = 0; i < els.length(); i++) {
            JSONObject e = els.optJSONObject(i);
            List<JSONObject> last = out.isEmpty() ? null : out.get(out.size() - 1);
            if (last == null || !graphic(e) || !graphic(last.get(0))) { last = new ArrayList<>(); out.add(last); }
            last.add(e);
        }
        return out;
    }
    private RectF box(JSONObject e) {
        float x = (float) e.optDouble("x") * sx, y = (float) e.optDouble("y") * sy;
        return new RectF(x, y, x + (float) e.optDouble("w") * sx, y + (float) e.optDouble("h") * sy);
    }
    private RectF union(List<JSONObject> g) {
        RectF r = null;
        for (JSONObject e : g) { RectF b = box(e); if (r == null) r = b; else r.union(b); }
        r.left = (float) Math.floor(Math.max(0, r.left)); r.top = (float) Math.floor(Math.max(0, r.top));
        r.right = (float) Math.ceil(Math.min(width, Math.max(r.left + 1, r.right))); r.bottom = (float) Math.ceil(Math.min(height, Math.max(r.top + 1, r.bottom)));
        return r;
    }
    /** Every element is a full-size transparent holder; its padding puts the view inside in place */
    private RemoteViews place(String layout, RectF r) {
        RemoteViews v = new RemoteViews(pkg, id(c, layout, "layout"));
        v.setViewPadding(id(c, "gmw_box", "id"), Math.round(r.left), Math.round(r.top), Math.max(0, width - Math.round(r.right)), Math.max(0, height - Math.round(r.bottom)));
        return v;
    }
    private static int colour(JSONObject e, String key) {
        try { return (int) Long.parseLong(e.optString(key, "#FFFFFFFF").substring(1), 16); } catch (RuntimeException x) { return 0xFFFFFFFF; }
    }

    // ---- painted elements ------------------------------------------------------------------------------------------------

    private RemoteViews picture(List<JSONObject> g) {
        RectF r = union(g);
        Bitmap b = Bitmap.createBitmap(Math.max(1, Math.round(r.width() * scale)), Math.max(1, Math.round(r.height() * scale)), Bitmap.Config.ARGB_8888);
        Canvas cv = new Canvas(b);
        cv.scale(b.getWidth() / r.width(), b.getHeight() / r.height());
        cv.translate(-r.left, -r.top);
        for (JSONObject e : g) paint(cv, e);
        if (cutCorners) {
            Path all = new Path(), in = new Path();
            all.addRect(r, Path.Direction.CW);
            float q = 16 * density;
            in.addRoundRect(new RectF(0, 0, width, height), q, q, Path.Direction.CW);
            all.op(in, Path.Op.DIFFERENCE);
            Paint p = new Paint(Paint.ANTI_ALIAS_FLAG);
            p.setXfermode(new PorterDuffXfermode(PorterDuff.Mode.CLEAR));
            cv.drawPath(all, p);
        }
        RemoteViews v = place("gmwidgets_image", r);
        v.setImageViewBitmap(id(c, "gmw_view", "id"), b);
        return v;
    }

    private void paint(Canvas cv, JSONObject e) {
        RectF r = box(e);
        if (r.width() <= 0 || r.height() <= 0) return;
        Paint p = new Paint(Paint.ANTI_ALIAS_FLAG | Paint.FILTER_BITMAP_FLAG);
        float rad = Math.min((float) e.optDouble("r", 0) * k, Math.min(r.width(), r.height()) / 2);
        switch (e.optString("t")) {
            case "rect": {
                p.setColor(colour(e, "c"));
                if (e.has("c2")) {
                    double a = Math.toRadians(e.optDouble("an", 90)), dx = Math.cos(a), dy = Math.sin(a);
                    float half = (float) (Math.abs(dx) * r.width() + Math.abs(dy) * r.height()) / 2;
                    p.setColor(0xFF000000);
                    p.setShader(new LinearGradient(r.centerX() - (float) dx * half, r.centerY() - (float) dy * half, r.centerX() + (float) dx * half, r.centerY() + (float) dy * half,
                            colour(e, "c"), colour(e, "c2"), Shader.TileMode.CLAMP));
                }
                cv.drawRoundRect(r, rad, rad, p);
            } break;
            case "img": {
                Bitmap b = image(e.optString("n"));
                if (b == null) return;
                if (e.optBoolean("px")) p.setFilterBitmap(false);
                float bw = b.getWidth(), bh = b.getHeight();
                String fit = e.optString("fit", "fit");
                RectF to = new RectF(r);
                if (!fit.equals("stretch")) {
                    float q = fit.equals("fill") ? Math.max(r.width() / bw, r.height() / bh) : Math.min(r.width() / bw, r.height() / bh);
                    to.set(r.centerX() - bw * q / 2, r.centerY() - bh * q / 2, r.centerX() + bw * q / 2, r.centerY() + bh * q / 2);
                }
                if (rad > 0) {                                            // a round cut with smooth edges: the picture as a paint
                    android.graphics.BitmapShader s = new android.graphics.BitmapShader(b, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP);
                    android.graphics.Matrix m = new android.graphics.Matrix();
                    m.setRectToRect(new RectF(0, 0, bw, bh), to, android.graphics.Matrix.ScaleToFit.FILL);
                    s.setLocalMatrix(m);
                    p.setShader(s);
                    RectF in = new RectF(to);
                    if (in.intersect(r)) cv.drawRoundRect(in, rad, rad, p);
                } else {
                    cv.save();
                    cv.clipRect(r);
                    cv.drawBitmap(b, null, to, p);
                    cv.restore();
                }
            } break;
            case "bar": {
                float v = value(e);
                p.setColor(colour(e, "tc"));
                cv.drawRoundRect(r, rad, rad, p);
                if (v > 0) {
                    p.setColor(colour(e, "c"));
                    cv.drawRoundRect(new RectF(r.left, r.top, r.left + Math.max(r.width() * v, Math.min(rad * 2, r.width())), r.bottom), rad, rad, p);
                }
            } break;
            case "ring": {
                float th = (float) e.optDouble("k", 6) * k, q = Math.min(r.width(), r.height()) / 2 - th / 2;
                RectF o = new RectF(r.centerX() - q, r.centerY() - q, r.centerX() + q, r.centerY() + q);
                p.setStyle(Paint.Style.STROKE);
                p.setStrokeWidth(th);
                p.setColor(colour(e, "tc"));
                cv.drawOval(o, p);
                p.setColor(colour(e, "c"));
                cv.drawArc(o, -90, 360 * value(e), false, p);
            } break;
        }
    }
    private float value(JSONObject e) {
        double v = e.has("from") ? (now - e.optDouble("from")) / Math.max(0.001, e.optDouble("to") - e.optDouble("from")) : e.optDouble("v", 0);
        return (float) Math.max(0, Math.min(1, v));
    }
    private Bitmap image(String name) {
        if (!images.containsKey(name)) {
            File f = GMWidgetsCore.imageFile(c, name);
            images.put(name, f.exists() ? BitmapFactory.decodeFile(f.getPath()) : null);
        }
        return images.get(name);
    }

    // ---- texts --------------------------------------------------------------------------------------------------------------

    private static String family(JSONObject e) {
        switch (e.optString("f")) { case "serif": return "serif"; case "mono": return "monospace"; default: return "sans-serif"; }
    }
    private static final String[] H = { "l", "c", "r" }, V = { "t", "m", "b" };

    private RemoteViews text(JSONObject e, String s) {
        if (s.isEmpty()) return null;
        RectF r = box(e);
        int lines = Math.max(1, e.optInt("ln", 1));
        boolean bold = e.optInt("wt") == 1;
        TextPaint p = new TextPaint(Paint.ANTI_ALIAS_FLAG);
        p.setTypeface(Typeface.create(family(e), bold ? Typeface.BOLD : Typeface.NORMAL));
        float size = (float) e.optDouble("z", 14) * k, least = size / 2, w = Math.max(1, r.width());
        // smaller until it fits, at most down to half; after that "..."
        for (; size > least; size *= 0.95f) {
            p.setTextSize(size);
            if (lines == 1 ? p.measureText(s) <= w : new StaticLayout(s, p, (int) w, Layout.Alignment.ALIGN_NORMAL, 1, 0, false).getLineCount() <= lines) break;
        }
        SpannableString t = new SpannableString(s);
        if (bold) t.setSpan(new StyleSpan(Typeface.BOLD), 0, s.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
        if (!family(e).equals("sans-serif")) t.setSpan(new TypefaceSpan(family(e)), 0, s.length(), Spanned.SPAN_EXCLUSIVE_EXCLUSIVE);
        RemoteViews v = place("gmwidgets_text_" + H[e.optInt("al") % 3] + V[e.optInt("va") % 3], grow(r, p, e.optInt("va"), lines));
        int view = id(c, "gmw_view", "id");
        v.setTextViewText(view, t);
        v.setTextColor(view, colour(e, "c"));
        v.setTextViewTextSize(view, TypedValue.COMPLEX_UNIT_PX, size);
        v.setInt(view, "setMaxLines", lines);
        return v;
    }
    /** A view lower than its text would cut letters: give it the height of the lines, around the same middle */
    private RectF grow(RectF r, TextPaint p, int va, int lines) {
        Paint.FontMetrics m = p.getFontMetrics();
        float more = (m.descent - m.ascent) * lines + 2 - r.height();
        if (more <= 0) return r;
        return new RectF(r.left, r.top - more * va / 2, r.right, r.bottom + more * (2 - va) / 2);
    }

    private RemoteViews countdown(JSONObject e) {
        double to = e.optDouble("to");
        boolean up = e.optBoolean("up");
        boolean runs = up ? now >= to : to > now;
        if (!runs || (!up && Build.VERSION.SDK_INT < 24)) {               // finished, or Android 6 and older: text
            if (!up && to <= now && e.has("done")) return text(e, e.optString("done"));
            long s = up ? 0 : (long) Math.max(0, Math.ceil(to - now));
            return text(e, s >= 3600 ? String.format(java.util.Locale.US, "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String.format(java.util.Locale.US, "%02d:%02d", s / 60, s % 60));
        }
        boolean bold = e.optInt("wt") == 1;
        RectF r = box(e);
        TextPaint p = new TextPaint(Paint.ANTI_ALIAS_FLAG);
        p.setTypeface(Typeface.create(family(e), bold ? Typeface.BOLD : Typeface.NORMAL));
        float size = (float) e.optDouble("z", 14) * k;
        String wide = Math.abs(to - now) >= 36000 ? "00:00:00" : Math.abs(to - now) >= 3600 ? "0:00:00" : "00:00";
        p.setTextSize(size);
        if (p.measureText(wide) > r.width()) { size *= r.width() / p.measureText(wide); p.setTextSize(size); }
        // one line of known height: the holder is moved instead of a layout for each vertical place
        Paint.FontMetrics m = p.getFontMetrics();
        float h = m.descent - m.ascent + 2, top = r.top + (r.height() - h) * e.optInt("va", 1) / 2;
        String font = e.optString("f").equals("serif") ? "s" : e.optString("f").equals("mono") ? "m" : "n";
        RemoteViews v = place("gmwidgets_clock_" + H[e.optInt("al") % 3] + (bold ? "b" : "n") + font, new RectF(r.left, top, r.right, top + h));
        int view = id(c, "gmw_view", "id");
        v.setTextColor(view, colour(e, "c"));
        v.setTextViewTextSize(view, TypedValue.COMPLEX_UNIT_PX, size);
        v.setChronometer(view, SystemClock.elapsedRealtime() + (long) ((to - System.currentTimeMillis() / 1000.0) * 1000), null, true);
        if (Build.VERSION.SDK_INT >= 24) v.setChronometerCountDown(view, !up);
        return v;
    }

    // ---- the game's own layouts ------------------------------------------------------------------------------------------------

    /** A layout file of the game. The start of a value's name says what it sets: image_ a picture, progress_ a ProgressBar (0..1),
     *  show_ visible or not; everything else is text. */
    private RemoteViews custom(JSONObject e) {
        int layout = id(c, e.optString("n"), "layout");
        RectF r = box(e);
        if (layout == 0) { missing("layout", e.optString("n")); return null; }
        RemoteViews holder = place("gmwidgets_custom", r), v = new RemoteViews(pkg, layout);
        JSONObject d = e.optJSONObject("d");
        if (d != null) for (Iterator<String> it = d.keys(); it.hasNext(); ) {
            String key = it.next();
            int view = id(c, key, "id");
            if (view == 0) { missing("view id", key); continue; }
            if (key.startsWith("image_")) { Bitmap b = image(d.optString(key)); if (b != null) v.setImageViewBitmap(view, b); }
            else if (key.startsWith("progress_")) v.setProgressBar(view, 1000, (int) Math.round(d.optDouble(key, 0) * 1000), false);
            else if (key.startsWith("show_")) v.setViewVisibility(view, d.optDouble(key, d.optBoolean(key) ? 1 : 0) > 0.5 ? View.VISIBLE : View.GONE);
            else v.setTextViewText(view, plain(d.opt(key)));
        }
        holder.removeAllViews(id(c, "gmw_view", "id"));
        holder.addView(id(c, "gmw_view", "id"), v);
        return holder;
    }
    private static void missing(String what, String name) { android.util.Log.w(GMWidgetsCore.TAG, "custom widget: no " + what + " \"" + name + "\" in the app"); }
    private static String plain(Object o) {
        if (o instanceof Number && ((Number) o).doubleValue() == Math.rint(((Number) o).doubleValue())) return String.valueOf(((Number) o).longValue());
        return String.valueOf(o);
    }

    // ---- taps ----------------------------------------------------------------------------------------------------------------------

    private static String tapJson(String kind, String action, String data) {
        try { return new JSONObject().put("source", "widget").put("kind", kind).put("action", action).put("data", data).toString(); }
        catch (JSONException e) { return "{}"; }
    }
    /** Opens the game; the game hears about the tap when the action has a name */
    static PendingIntent open(Context c, String kind, String action, String data) {
        Intent i = c.getPackageManager().getLaunchIntentForPackage(c.getPackageName());
        if (i == null) i = new Intent();
        i.setFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP | Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_NEW_TASK);
        if (!action.isEmpty()) i.putExtra(GMWidgets.EXTRA_TAP, tapJson(kind, action, data));
        String key = kind + "|" + action + "|" + data;
        if (Build.VERSION.SDK_INT >= 29) i.setIdentifier("gmwidgets:" + key);       // two buttons are two intents
        return PendingIntent.getActivity(c, ("open " + key).hashCode(), i, PendingIntent.FLAG_UPDATE_CURRENT | GMWidgetsCore.immutable());
    }
    private RemoteViews tap(JSONObject e) {
        String a = e.optString("a"), d = e.optString("d");
        PendingIntent p;
        if (e.optBoolean("bg")) {
            Intent i = new Intent(c, GMWidgetsActions.class).setAction(GMWidgetsActions.TAP);
            i.setData(Uri.fromParts("gmwidgets", kind + "/" + a + "/" + e.optString("show"), d));
            i.putExtra("kind", kind).putExtra("show", e.optString("show")).putExtra(GMWidgets.EXTRA_TAP, tapJson(kind, a, d));
            p = PendingIntent.getBroadcast(c, 0, i, PendingIntent.FLAG_UPDATE_CURRENT | GMWidgetsCore.immutable());
        } else p = open(c, kind, a, d);
        RemoteViews v = place("gmwidgets_tap", box(e));
        v.setOnClickPendingIntent(id(c, "gmw_view", "id"), p);
        v.setContentDescription(id(c, "gmw_view", "id"), e.optString("l", a));   // for TalkBack
        return v;
    }
}
