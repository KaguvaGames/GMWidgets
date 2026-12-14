// ##### extgen :: Auto-generated file do not edit!! #####

// #####################################################################
// # Macros
// #####################################################################

// #####################################################################
// # Enums
// #####################################################################

enum WidgetsError
{
    Ok = 0,
    NotSupported = -1,
    InvalidArgument = -2,
    NotFound = -3,
    StorageUnavailable = -4,
    TooLarge = -5,
    NotAllowed = -6,
    IoError = -7,
    Failed = -8
}

enum WidgetsFeature
{
    HomeScreen = 0,
    LockScreen = 1,
    BackgroundButtons = 2,
    RequestAdd = 3,
    LiveActivity = 4,
    DynamicIsland = 5
}

enum WidgetsLiveState
{
    Active = 0,
    Stale = 1,
    Ended = 2,
    Dismissed = 3
}

// #####################################################################
// # Constructors
// #####################################################################

// #####################################################################
// # Codecs
// #####################################################################

// #####################################################################
// # Functions
// #####################################################################

// Skipping function widgets_native_info (no wrapper is required)


// Skipping function widgets_native_last_error (no wrapper is required)


// Skipping function widgets_native_publish (no wrapper is required)


// Skipping function widgets_native_clear (no wrapper is required)


// Skipping function widgets_native_image (no wrapper is required)


/**
 * @param {Function} _callback
 * @returns {Real}
 */
function widgets_native_installed(_callback)
{
    var __available__ = __GMWidgets_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMWidgets_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __widgets_native_installed(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {String} _kind
 * @param {Function} _callback
 * @returns {Real}
 */
function widgets_native_request_add(_kind, _callback)
{
    var __available__ = __GMWidgets_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMWidgets_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _kind, type: String
    if (!is_string(_kind)) show_error($"{_GMFUNCTION_} :: _kind expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_kind));
    buffer_write(__args_buffer__, buffer_string, _kind);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __widgets_native_request_add(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Function} _callback
 * @returns {Real}
 */
function widgets_native_listen(_callback)
{
    var __available__ = __GMWidgets_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMWidgets_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __widgets_native_listen(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function widgets_native_live_start (no wrapper is required)


/**
 * @param {String} _id
 * @param {String} _json
 * @param {Function} _callback
 * @returns {Real}
 */
function widgets_native_live_update(_id, _json, _callback)
{
    var __available__ = __GMWidgets_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMWidgets_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _id, type: String
    if (!is_string(_id)) show_error($"{_GMFUNCTION_} :: _id expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_id));
    buffer_write(__args_buffer__, buffer_string, _id);

    // param: _json, type: String
    if (!is_string(_json)) show_error($"{_GMFUNCTION_} :: _json expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_json));
    buffer_write(__args_buffer__, buffer_string, _json);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __widgets_native_live_update(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {String} _id
 * @param {String} _json
 * @param {Function} _callback
 * @returns {Real}
 */
function widgets_native_live_end(_id, _json, _callback)
{
    var __available__ = __GMWidgets_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMWidgets_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _id, type: String
    if (!is_string(_id)) show_error($"{_GMFUNCTION_} :: _id expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_id));
    buffer_write(__args_buffer__, buffer_string, _id);

    // param: _json, type: String
    if (!is_string(_json)) show_error($"{_GMFUNCTION_} :: _json expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_json));
    buffer_write(__args_buffer__, buffer_string, _json);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __widgets_native_live_end(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function widgets_native_live_list (no wrapper is required)


/**
 * @param {Function} _callback
 * @returns {Real}
 */
function widgets_native_live_listen(_callback)
{
    var __available__ = __GMWidgets_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMWidgets_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __widgets_native_live_listen(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/// @ignore
function __GMWidgets_get_decoders()
{
    static __decoders__ = [];
    return __decoders__;
}
/// @ignore
function __GMWidgets_get_dispatcher()
{
    static __dispatcher__ = new __GMNativeFunctionDispatcher(__GMWidgets_invocation_handler, __GMWidgets_get_decoders());
    return __dispatcher__;
}
/// @ignore
function __GMWidgets_is_available()
{
    static __available__ = extension_exists("GMWidgets");
    return __available__;
}
// #####################################################################
// # Exports
// #####################################################################

#export WidgetsError, WidgetsFeature, WidgetsLiveState, widgets_native_installed, widgets_native_request_add, widgets_native_listen, widgets_native_live_update, widgets_native_live_end, widgets_native_live_listen
