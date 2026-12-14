import Foundation
import os.log
import CxxStdlib

open class GMWidgetsInternalSwift
{
    internal var __dispatch_queue: GMDispatchQueue = GMDispatchQueue()

    public init()
    {
    }

    open func widgets_native_info() -> String
    {
        // default stub for widgets_native_info
        return ""
    }

    open func widgets_native_last_error() -> String
    {
        // default stub for widgets_native_last_error
        return ""
    }

    open func widgets_native_publish(kind: String, json: String) -> Int32
    {
        // default stub for widgets_native_publish
        return 0
    }

    open func widgets_native_clear(kind: String) -> Int32
    {
        // default stub for widgets_native_clear
        return 0
    }

    open func widgets_native_image(name: String, path: String) -> Int32
    {
        // default stub for widgets_native_image
        return 0
    }

    open func widgets_native_installed(callback: GMFunction) -> Int32
    {
        // default stub for widgets_native_installed
        return 0
    }

    open func widgets_native_request_add(kind: String, callback: GMFunction) -> Int32
    {
        // default stub for widgets_native_request_add
        return 0
    }

    open func widgets_native_listen(callback: GMFunction) -> Int32
    {
        // default stub for widgets_native_listen
        return 0
    }

    open func widgets_native_live_start(json: String) -> String
    {
        // default stub for widgets_native_live_start
        return ""
    }

    open func widgets_native_live_update(id: String, json: String, callback: GMFunction) -> Int32
    {
        // default stub for widgets_native_live_update
        return 0
    }

    open func widgets_native_live_end(id: String, json: String, callback: GMFunction) -> Int32
    {
        // default stub for widgets_native_live_end
        return 0
    }

    open func widgets_native_live_list() -> String
    {
        // default stub for widgets_native_live_list
        return ""
    }

    open func widgets_native_live_listen(callback: GMFunction) -> Int32
    {
        // default stub for widgets_native_live_listen
        return 0
    }

    public func __EXT_SWIFT__widgets_native_info() -> String
    {
        let __result = self.widgets_native_info()
        return __result
    }

    public func __EXT_SWIFT__widgets_native_last_error() -> String
    {
        let __result = self.widgets_native_last_error()
        return __result
    }

    public func __EXT_SWIFT__widgets_native_publish(_ kind: String, arg1 json: String) -> Double
    {
        let __result = self.widgets_native_publish(kind: kind, json: json)
        return Double(__result)
    }

    public func __EXT_SWIFT__widgets_native_clear(_ kind: String) -> Double
    {
        let __result = self.widgets_native_clear(kind: kind)
        return Double(__result)
    }

    public func __EXT_SWIFT__widgets_native_image(_ name: String, arg1 path: String) -> Double
    {
        let __result = self.widgets_native_image(name: name, path: path)
        return Double(__result)
    }

    public func __EXT_SWIFT__widgets_native_installed(_ __arg_buffer: UnsafeMutablePointer<CChar>?, arg1 __arg_buffer_length: Double) -> Double
    {
        do
        {
            var __br = BufferReader(base: UnsafeRawPointer(__arg_buffer!), size: Int(__arg_buffer_length))

            // field: callback, type: Function
            let callback: GMFunction = try __br.readGMFunction(__dispatch_queue)

            let __result = self.widgets_native_installed(callback: callback)
            return Double(__result)
        }
        catch
        {
            os_log("Corrupted buffer when calling 'widgets_native_installed'", log: .default, type: .error)
            return -1
        }
    }

    public func __EXT_SWIFT__widgets_native_request_add(_ __arg_buffer: UnsafeMutablePointer<CChar>?, arg1 __arg_buffer_length: Double) -> Double
    {
        do
        {
            var __br = BufferReader(base: UnsafeRawPointer(__arg_buffer!), size: Int(__arg_buffer_length))

            // field: kind, type: String
            let kind: String = try __br.readRaw(String.self)

            // field: callback, type: Function
            let callback: GMFunction = try __br.readGMFunction(__dispatch_queue)

            let __result = self.widgets_native_request_add(kind: kind, callback: callback)
            return Double(__result)
        }
        catch
        {
            os_log("Corrupted buffer when calling 'widgets_native_request_add'", log: .default, type: .error)
            return -1
        }
    }

    public func __EXT_SWIFT__widgets_native_listen(_ __arg_buffer: UnsafeMutablePointer<CChar>?, arg1 __arg_buffer_length: Double) -> Double
    {
        do
        {
            var __br = BufferReader(base: UnsafeRawPointer(__arg_buffer!), size: Int(__arg_buffer_length))

            // field: callback, type: Function
            let callback: GMFunction = try __br.readGMFunction(__dispatch_queue)

            let __result = self.widgets_native_listen(callback: callback)
            return Double(__result)
        }
        catch
        {
            os_log("Corrupted buffer when calling 'widgets_native_listen'", log: .default, type: .error)
            return -1
        }
    }

    public func __EXT_SWIFT__widgets_native_live_start(_ json: String) -> String
    {
        let __result = self.widgets_native_live_start(json: json)
        return __result
    }

    public func __EXT_SWIFT__widgets_native_live_update(_ __arg_buffer: UnsafeMutablePointer<CChar>?, arg1 __arg_buffer_length: Double) -> Double
    {
        do
        {
            var __br = BufferReader(base: UnsafeRawPointer(__arg_buffer!), size: Int(__arg_buffer_length))

            // field: id, type: String
            let id: String = try __br.readRaw(String.self)

            // field: json, type: String
            let json: String = try __br.readRaw(String.self)

            // field: callback, type: Function
            let callback: GMFunction = try __br.readGMFunction(__dispatch_queue)

            let __result = self.widgets_native_live_update(id: id, json: json, callback: callback)
            return Double(__result)
        }
        catch
        {
            os_log("Corrupted buffer when calling 'widgets_native_live_update'", log: .default, type: .error)
            return -1
        }
    }

    public func __EXT_SWIFT__widgets_native_live_end(_ __arg_buffer: UnsafeMutablePointer<CChar>?, arg1 __arg_buffer_length: Double) -> Double
    {
        do
        {
            var __br = BufferReader(base: UnsafeRawPointer(__arg_buffer!), size: Int(__arg_buffer_length))

            // field: id, type: String
            let id: String = try __br.readRaw(String.self)

            // field: json, type: String
            let json: String = try __br.readRaw(String.self)

            // field: callback, type: Function
            let callback: GMFunction = try __br.readGMFunction(__dispatch_queue)

            let __result = self.widgets_native_live_end(id: id, json: json, callback: callback)
            return Double(__result)
        }
        catch
        {
            os_log("Corrupted buffer when calling 'widgets_native_live_end'", log: .default, type: .error)
            return -1
        }
    }

    public func __EXT_SWIFT__widgets_native_live_list() -> String
    {
        let __result = self.widgets_native_live_list()
        return __result
    }

    public func __EXT_SWIFT__widgets_native_live_listen(_ __arg_buffer: UnsafeMutablePointer<CChar>?, arg1 __arg_buffer_length: Double) -> Double
    {
        do
        {
            var __br = BufferReader(base: UnsafeRawPointer(__arg_buffer!), size: Int(__arg_buffer_length))

            // field: callback, type: Function
            let callback: GMFunction = try __br.readGMFunction(__dispatch_queue)

            let __result = self.widgets_native_live_listen(callback: callback)
            return Double(__result)
        }
        catch
        {
            os_log("Corrupted buffer when calling 'widgets_native_live_listen'", log: .default, type: .error)
            return -1
        }
    }

    public func __EXT_SWIFT__GMWidgets_invocation_handler(_ __ret_buffer: UnsafeMutablePointer<CChar>?, arg1 __ret_buffer_length: Double) -> Double
    {
        var __bw = BufferWriter(base: UnsafeMutableRawPointer(__ret_buffer!), size: Int(__ret_buffer_length))
        return __dispatch_queue.fetch(into: &__bw)
    }

}
