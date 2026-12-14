public enum WidgetsError: Int32
{
    case Ok = 0
    case NotSupported = -1
    case InvalidArgument = -2
    case NotFound = -3
    case StorageUnavailable = -4
    case TooLarge = -5
    case NotAllowed = -6
    case IoError = -7
    case Failed = -8
}

public enum WidgetsFeature: Int32
{
    case HomeScreen = 0
    case LockScreen = 1
    case BackgroundButtons = 2
    case RequestAdd = 3
    case LiveActivity = 4
    case DynamicIsland = 5
}

public enum WidgetsLiveState: Int32
{
    case Active = 0
    case Stale = 1
    case Ended = 2
    case Dismissed = 3
}

