// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName};
import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.enums.*;

public interface GMWidgetsInterface {
    public String widgets_native_info();
    public String widgets_native_last_error();
    public int widgets_native_publish(String kind, String json);
    public int widgets_native_clear(String kind);
    public int widgets_native_image(String name, String path);
    public int widgets_native_installed(GMFunction callback);
    public int widgets_native_request_add(String kind, GMFunction callback);
    public int widgets_native_listen(GMFunction callback);
    public String widgets_native_live_start(String json);
    public int widgets_native_live_update(String id, String json, GMFunction callback);
    public int widgets_native_live_end(String id, String json, GMFunction callback);
    public String widgets_native_live_list();
    public int widgets_native_live_listen(GMFunction callback);
}