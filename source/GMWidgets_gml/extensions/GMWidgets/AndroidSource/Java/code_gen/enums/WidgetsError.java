// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum WidgetsError
{
    Ok((int)0),
    NotSupported((int)-1),
    InvalidArgument((int)-2),
    NotFound((int)-3),
    StorageUnavailable((int)-4),
    TooLarge((int)-5),
    NotAllowed((int)-6),
    IoError((int)-7),
    Failed((int)-8);

    private final int value;
    private WidgetsError(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static WidgetsError from(int v)
    {
        switch (v)
        {
            case 0:
                return WidgetsError.Ok;
            case -1:
                return WidgetsError.NotSupported;
            case -2:
                return WidgetsError.InvalidArgument;
            case -3:
                return WidgetsError.NotFound;
            case -4:
                return WidgetsError.StorageUnavailable;
            case -5:
                return WidgetsError.TooLarge;
            case -6:
                return WidgetsError.NotAllowed;
            case -7:
                return WidgetsError.IoError;
            case -8:
                return WidgetsError.Failed;
            default:
                return null;
        }
    }
}