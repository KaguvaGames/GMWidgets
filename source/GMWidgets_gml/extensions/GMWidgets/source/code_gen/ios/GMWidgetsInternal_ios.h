// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#import <Foundation/Foundation.h>

@interface GMWidgetsInternal : NSObject
- (char*)__EXT_NATIVE__widgets_native_info;
- (char*)__EXT_NATIVE__widgets_native_last_error;
- (double)__EXT_NATIVE__widgets_native_publish:(char*)kind arg1:(char*)json;
- (double)__EXT_NATIVE__widgets_native_clear:(char*)kind;
- (double)__EXT_NATIVE__widgets_native_image:(char*)name arg1:(char*)path;
- (double)__EXT_NATIVE__widgets_native_installed:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__widgets_native_request_add:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__widgets_native_listen:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (char*)__EXT_NATIVE__widgets_native_live_start:(char*)json;
- (double)__EXT_NATIVE__widgets_native_live_update:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__widgets_native_live_end:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (char*)__EXT_NATIVE__widgets_native_live_list;
- (double)__EXT_NATIVE__widgets_native_live_listen:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__GMWidgets_invocation_handler:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
@end


