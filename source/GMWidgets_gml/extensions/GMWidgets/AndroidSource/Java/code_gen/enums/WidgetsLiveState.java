// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum WidgetsLiveState
{
    Active((int)0),
    Stale((int)1),
    Ended((int)2),
    Dismissed((int)3);

    private final int value;
    private WidgetsLiveState(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static WidgetsLiveState from(int v)
    {
        switch (v)
        {
            case 0:
                return WidgetsLiveState.Active;
            case 1:
                return WidgetsLiveState.Stale;
            case 2:
                return WidgetsLiveState.Ended;
            case 3:
                return WidgetsLiveState.Dismissed;
            default:
                return null;
        }
    }
}