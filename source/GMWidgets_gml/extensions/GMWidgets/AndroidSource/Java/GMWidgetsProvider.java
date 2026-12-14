package ${YYAndroidPackageName};

import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.Context;
import android.os.Bundle;

/** What Android calls for the widgets on the home screen. One class for each widget of the extension options. */
public class GMWidgetsProvider extends AppWidgetProvider {
    public static class Slot1 extends GMWidgetsProvider { }
    public static class Slot2 extends GMWidgetsProvider { }
    public static class Slot3 extends GMWidgetsProvider { }
    public static class Slot4 extends GMWidgetsProvider { }

    static Class<?>[] slots() { return new Class<?>[] { Slot1.class, Slot2.class, Slot3.class, Slot4.class }; }

    private void refresh(Context c) {
        final PendingResult wait = goAsync();
        GMWidgetsCore.WORK.execute(() -> {
            try { GMWidgetsCore.refresh(c.getApplicationContext(), GMWidgetsCore.kindOf(c, getClass())); }
            finally { if (wait != null) wait.finish(); }
        });
    }

    /** A new widget, or the phone has started: draw again (this also sets the schedule's alarm again) */
    @Override public void onUpdate(Context c, AppWidgetManager m, int[] ids) { refresh(c); }
    @Override public void onAppWidgetOptionsChanged(Context c, AppWidgetManager m, int id, Bundle options) { refresh(c); }
    @Override public void onDisabled(Context c) { GMWidgetsCore.setAlarm(c, GMWidgetsCore.kindOf(c, getClass()), 0); }
}
