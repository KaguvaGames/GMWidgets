// ##### extgen :: Auto-generated file do not edit!! #####

#import <objc/runtime.h>
#import "core/GMExtUtils.h"
#import "GMWidgetsInternal_ios.h"

#ifdef __cplusplus
#import "GMWidgets-Swift.h"
using namespace GMWidgets;
#endif


extern "C" const char* extOptGetString(char* _ext, char* _opt);

// Adapter: matches const signature expected by the C++ API
static const char* ExtOptGetString(const char* ext, const char* opt)
{
    return extOptGetString(const_cast<char*>(ext), const_cast<char*>(opt));
}

extern "C" const char* extGetVersion(char* _ext);

// Adapter: matches const signature expected by the C++ API
static const char* ExtGetVersion(const char* ext)
{
    return extGetVersion(const_cast<char*>(ext));
}

static BOOL GMIsSubclassOf(Class cls, Class base)
{
    for (Class c = cls; c != Nil; c = class_getSuperclass(c)) {
        if (c == base) return YES;
    }
    return NO;
}

static void GMInjectSelectorsIntoSubclass(Class subclass, Class base)
{
    // Build set of methods already defined on subclass
    unsigned subCount = 0;
    Method *subList = class_copyMethodList(subclass, &subCount);

    CFMutableSetRef owned = CFSetCreateMutable(kCFAllocatorDefault, 0, NULL);
    for (unsigned i = 0; i < subCount; ++i) {
        CFSetAddValue(owned, method_getName(subList[i]));
    }

    // Walk base class methods
    unsigned baseCount = 0;
    Method *baseList = class_copyMethodList(base, &baseCount);

    for (unsigned i = 0; i < baseCount; ++i) {
        SEL sel = method_getName(baseList[i]);
        const char *name = sel_getName(sel);

        // Only inject extension selectors (methods prefixed with __EXT_NATIVE__)
        if (!name || strncmp(name, "__EXT_NATIVE__", 13) != 0) continue;

        // Add only if subclass doesn't already have it
        if (!CFSetContainsValue(owned, sel)) {
            IMP imp = method_getImplementation(baseList[i]);
            const char *types = method_getTypeEncoding(baseList[i]);
            if (class_addMethod(subclass, sel, imp, types)) {
                CFSetAddValue(owned, sel);
            }
        }
    }

    if (subList) free(subList);
    if (baseList) free(baseList);
    if (owned) CFRelease(owned);
}

@interface GMWidgetsInternal ()
{
    GMWidgetsSwift * __impl;
}@end


@implementation GMWidgetsInternal

+ (void)load
{
    // Find all loaded classes
    int num = objc_getClassList(NULL, 0);
    if (num <= 0) return;

    Class *classes = (Class *)malloc(sizeof(Class) * (unsigned)num);
    num = objc_getClassList(classes, num);

    Class base = [GMWidgetsInternal class];

    for (int i = 0; i < num; ++i) {
        Class cls = classes[i];
        if (cls == base) continue;

        // We only care about direct or indirect subclasses
        if (GMIsSubclassOf(cls, base)) {
            GMInjectSelectorsIntoSubclass(cls, base);
        }
    }

    free(classes);

    gm::details::GMRTRunnerInterface ri{};
    ri.ExtOptGetString = &ExtOptGetString;
    ri.ExtGetVersion = &ExtGetVersion;
    GMExtensionInitialise(&ri, sizeof(ri));
}

- (instancetype)init
{
    self = [super init];
    if (self)
    {
        #ifdef __cplusplus
        // Create Swift object once
        __impl = new GMWidgetsSwift(GMWidgetsSwift::init());
        #endif
    }
    return self;
}
- (char*)__EXT_NATIVE__widgets_native_info
{
    static std::string __result;
    __result = (std::string)__impl->__EXT_SWIFT__widgets_native_info();
    return (char*)__result.c_str();
}

- (char*)__EXT_NATIVE__widgets_native_last_error
{
    static std::string __result;
    __result = (std::string)__impl->__EXT_SWIFT__widgets_native_last_error();
    return (char*)__result.c_str();
}

- (double)__EXT_NATIVE__widgets_native_publish:(char*)kind arg1:(char*)json
{
    double __result = __impl->__EXT_SWIFT__widgets_native_publish(kind, json);
    return __result;
}

- (double)__EXT_NATIVE__widgets_native_clear:(char*)kind
{
    double __result = __impl->__EXT_SWIFT__widgets_native_clear(kind);
    return __result;
}

- (double)__EXT_NATIVE__widgets_native_image:(char*)name arg1:(char*)path
{
    double __result = __impl->__EXT_SWIFT__widgets_native_image(name, path);
    return __result;
}

- (double)__EXT_NATIVE__widgets_native_installed:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    double __result = __impl->__EXT_SWIFT__widgets_native_installed(__arg_buffer, __arg_buffer_length);
    return __result;
}

- (double)__EXT_NATIVE__widgets_native_request_add:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    double __result = __impl->__EXT_SWIFT__widgets_native_request_add(__arg_buffer, __arg_buffer_length);
    return __result;
}

- (double)__EXT_NATIVE__widgets_native_listen:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    double __result = __impl->__EXT_SWIFT__widgets_native_listen(__arg_buffer, __arg_buffer_length);
    return __result;
}

- (char*)__EXT_NATIVE__widgets_native_live_start:(char*)json
{
    static std::string __result;
    __result = (std::string)__impl->__EXT_SWIFT__widgets_native_live_start(json);
    return (char*)__result.c_str();
}

- (double)__EXT_NATIVE__widgets_native_live_update:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    double __result = __impl->__EXT_SWIFT__widgets_native_live_update(__arg_buffer, __arg_buffer_length);
    return __result;
}

- (double)__EXT_NATIVE__widgets_native_live_end:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    double __result = __impl->__EXT_SWIFT__widgets_native_live_end(__arg_buffer, __arg_buffer_length);
    return __result;
}

- (char*)__EXT_NATIVE__widgets_native_live_list
{
    static std::string __result;
    __result = (std::string)__impl->__EXT_SWIFT__widgets_native_live_list();
    return (char*)__result.c_str();
}

- (double)__EXT_NATIVE__widgets_native_live_listen:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    double __result = __impl->__EXT_SWIFT__widgets_native_live_listen(__arg_buffer, __arg_buffer_length);
    return __result;
}

// Internal function used for fetching dispatched function calls to GML
- (double)__EXT_NATIVE__GMWidgets_invocation_handler:(char*)__ret_buffer arg1:(double)__ret_buffer_length
{
    return __impl->__EXT_SWIFT__GMWidgets_invocation_handler(__ret_buffer, __ret_buffer_length);
}

@end

