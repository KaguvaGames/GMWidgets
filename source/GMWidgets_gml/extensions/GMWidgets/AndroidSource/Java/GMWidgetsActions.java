package ${YYAndroidPackageName};

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/** Background buttons, the schedule's alarms and "the widget was added". Only this app can send these. */
public class GMWidgetsActions extends BroadcastReceiver {
    static final String TAP = "gmwidgets.TAP", ALARM = "gmwidgets.ALARM", PINNED = "gmwidgets.PINNED";

    @Override
    public void onReceive(Context c, Intent i) {
        final Context app = c.getApplicationContext();
        final String what = i.getAction() == null ? "" : i.getAction(), kind = i.getStringExtra("kind");
        if (what.equals(PINNED)) {
            GMWidgets game = GMWidgets.instance;
            if (game != null) game.pinDone(0, "");
            return;
        }
        if (kind == null) return;
        if (what.equals(TAP)) {
            String show = i.getStringExtra("show");
            if (show != null && !show.isEmpty()) GMWidgetsCore.showState(app, kind, show);
            GMWidgetsCore.queueTap(app, i.getStringExtra(GMWidgets.EXTRA_TAP), true, false);
            GMWidgets game = GMWidgets.instance;
            if (game != null) game.deliver();
        }
        final PendingResult wait = goAsync();
        GMWidgetsCore.WORK.execute(() -> { try { GMWidgetsCore.refresh(app, kind); } finally { wait.finish(); } });
    }
}
