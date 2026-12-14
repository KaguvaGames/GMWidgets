#import "GMWidgets_ios.h"
#import "GMWidgetsLinks.h"
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

@implementation GMWidgets
@end

namespace
{
    NSMutableArray* g_links = nil;
    void (^g_handler)(void) = nil;

    NSString* own_scheme() { return [[NSBundle.mainBundle objectForInfoDictionaryKey:@"GMWidgetsScheme"] lowercaseString]; }
    bool is_ours(NSURL* url) { return url && own_scheme().length > 0 && [url.scheme.lowercaseString isEqualToString:own_scheme()]; }

    void add_link(NSURL* url, bool launched)
    {
        @synchronized (GMWidgetsLinks.class)
        {
            if (!g_links) g_links = [NSMutableArray new];
            [g_links addObject:@{ @"url" : url, @"launched" : @(launched) }];
        }
        if (g_handler) g_handler();
    }

    // Other extensions may wrap the same method: ours takes only its own links and passes everything else on
    void hook(NSURL* launch_url)
    {
        id<UIApplicationDelegate> delegate = UIApplication.sharedApplication.delegate;
        static bool hooked = false;
        if (!delegate || hooked) return;
        hooked = true;
        Class cls = [delegate class];
        SEL sel = @selector(application:openURL:options:);
        Method m = class_getInstanceMethod(cls, sel);
        IMP original = m ? method_getImplementation(m) : nullptr;
        __block NSURL* first = launch_url;
        IMP ours = imp_implementationWithBlock(^BOOL(id self_, UIApplication* app, NSURL* url, NSDictionary* options) {
            if (is_ours(url))
            {
                add_link(url, first && [url isEqual:first]);
                first = nil;
                return YES;
            }
            if (original) return ((BOOL(*)(id, SEL, UIApplication*, NSURL*, NSDictionary*))(void*)original)(self_, sel, app, url, options);
            // only the old method exists: iOS skips it once the new one does, so call it ourselves
            SEL old_sel = @selector(application:openURL:sourceApplication:annotation:);
            if (![self_ respondsToSelector:old_sel]) return NO;
            IMP old_imp = [self_ methodForSelector:old_sel];
            return ((BOOL(*)(id, SEL, UIApplication*, NSURL*, NSString*, id))(void*)old_imp)(
                self_, old_sel, app, url, options[UIApplicationOpenURLOptionsSourceApplicationKey], options[UIApplicationOpenURLOptionsAnnotationKey]);
        });
        if (!class_addMethod(cls, sel, ours, "B@:@@@")) method_setImplementation(m, ours);
    }
}

@implementation GMWidgetsLinks

+ (void)load
{
    [NSNotificationCenter.defaultCenter addObserverForName:UIApplicationDidFinishLaunchingNotification object:nil queue:nil usingBlock:^(NSNotification* n) {
        NSURL* url = n.userInfo[UIApplicationLaunchOptionsURLKey];
        hook(is_ours(url) ? url : nil);
    }];
}

+ (void)setHandler:(void (^)(void))handler { g_handler = [handler copy]; }

+ (NSArray*)take
{
    @synchronized (GMWidgetsLinks.class)
    {
        NSArray* out = g_links ?: @[];
        g_links = nil;
        return out;
    }
}

@end
