// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName};

import java.nio.ByteBuffer;
import java.util.*;
import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.enums.*;

public abstract class GMWidgetsInternal extends RunnerSocial implements GMWidgetsInterface {

    private final GMExtWire.DispatchQueue __dispatch_queue = new GMExtWire.DispatchQueue();
    public double __EXT_NATIVE__GMWidgets_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __dispatch_queue.fetch(__ret_buffer);
    }

    public String __EXT_NATIVE__widgets_native_info()
    {
        String __result = widgets_native_info();
        return __result;
    }

    public String __EXT_NATIVE__widgets_native_last_error()
    {
        String __result = widgets_native_last_error();
        return __result;
    }

    public double __EXT_NATIVE__widgets_native_publish(String kind, String json)
    {
        int __result = widgets_native_publish(kind, json);
        return (double)__result;
    }

    public double __EXT_NATIVE__widgets_native_clear(String kind)
    {
        int __result = widgets_native_clear(kind);
        return (double)__result;
    }

    public double __EXT_NATIVE__widgets_native_image(String name, String path)
    {
        int __result = widgets_native_image(name, path);
        return (double)__result;
    }

    public double __EXT_NATIVE__widgets_native_installed(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = widgets_native_installed(callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__widgets_native_request_add(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: kind, type: String
        String kind = GMExtWire.readString(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = widgets_native_request_add(kind, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__widgets_native_listen(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = widgets_native_listen(callback);
        return (double)__result;
    }

    public String __EXT_NATIVE__widgets_native_live_start(String json)
    {
        String __result = widgets_native_live_start(json);
        return __result;
    }

    public double __EXT_NATIVE__widgets_native_live_update(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: id, type: String
        String id = GMExtWire.readString(__arg_buffer);

        // field: json, type: String
        String json = GMExtWire.readString(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = widgets_native_live_update(id, json, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__widgets_native_live_end(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: id, type: String
        String id = GMExtWire.readString(__arg_buffer);

        // field: json, type: String
        String json = GMExtWire.readString(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = widgets_native_live_end(id, json, callback);
        return (double)__result;
    }

    public String __EXT_NATIVE__widgets_native_live_list()
    {
        String __result = widgets_native_live_list();
        return __result;
    }

    public double __EXT_NATIVE__widgets_native_live_listen(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = widgets_native_live_listen(callback);
        return (double)__result;
    }

}