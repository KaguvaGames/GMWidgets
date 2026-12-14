// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum WidgetsFeature
{
    HomeScreen((int)0),
    LockScreen((int)1),
    BackgroundButtons((int)2),
    RequestAdd((int)3),
    LiveActivity((int)4),
    DynamicIsland((int)5);

    private final int value;
    private WidgetsFeature(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static WidgetsFeature from(int v)
    {
        switch (v)
        {
            case 0:
                return WidgetsFeature.HomeScreen;
            case 1:
                return WidgetsFeature.LockScreen;
            case 2:
                return WidgetsFeature.BackgroundButtons;
            case 3:
                return WidgetsFeature.RequestAdd;
            case 4:
                return WidgetsFeature.LiveActivity;
            case 5:
                return WidgetsFeature.DynamicIsland;
            default:
                return null;
        }
    }
}