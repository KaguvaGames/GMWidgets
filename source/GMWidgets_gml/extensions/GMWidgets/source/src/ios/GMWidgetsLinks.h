#pragma once
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Catches the links a widget opens the game with (<scheme>://tap?...), also the one that started it, and keeps them until
/// the game listens. GameMaker's app delegate has no hook for this, so the method is wrapped when the app has started.
@interface GMWidgetsLinks : NSObject
/// Runs on the main thread when a link arrives
+ (void)setHandler:(void (^)(void))handler;
/// The links so far: { url: NSURL, launched: BOOL }
+ (NSArray<NSDictionary<NSString*, id>*>*)take;
@end

NS_ASSUME_NONNULL_END
