/**
 * @function_partial widgets_native_info
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial widgets_native_last_error
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial widgets_native_publish
 * @param {String} kind
 * @param {String} json
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial widgets_native_clear
 * @param {String} kind
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial widgets_native_image
 * @param {String} name
 * @param {String} path
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial widgets_native_installed
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial widgets_native_request_add
 * @param {String} kind
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial widgets_native_listen
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial widgets_native_live_start
 * @param {String} json
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial widgets_native_live_update
 * @param {String} id
 * @param {String} json
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial widgets_native_live_end
 * @param {String} id
 * @param {String} json
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial widgets_native_live_list
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial widgets_native_live_listen
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @enum_partial WidgetsError
 * @member Ok
 * @member NotSupported
 * @member InvalidArgument
 * @member NotFound
 * @member StorageUnavailable
 * @member TooLarge
 * @member NotAllowed
 * @member IoError
 * @member Failed
 * @enum_end
 */

/**
 * @enum_partial WidgetsFeature
 * @member HomeScreen
 * @member LockScreen
 * @member BackgroundButtons
 * @member RequestAdd
 * @member LiveActivity
 * @member DynamicIsland
 * @enum_end
 */

/**
 * @enum_partial WidgetsLiveState
 * @member Active
 * @member Stale
 * @member Ended
 * @member Dismissed
 * @enum_end
 */

