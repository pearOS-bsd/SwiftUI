//
//  SwiftUIShims.h
//  SwiftUI_SPI
//

#ifndef SwiftUIShims_h
#define SwiftUIShims_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#include <os/log.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXPORT
os_log_t swiftUIShimsLog(void);

#define SWIFTUI_SHIMS_LOG_ERROR(fmt, ...) os_log_error(swiftUIShimsLog(), fmt, ##__VA_ARGS__)

// For a instance method, we need a class which can be access via [self class] or object_getClass(self).
// For a class method, we need the metaclass. [self class] will return the class itself. object_getClass(self) will return the metaclass.
// Alternatively, we can use objc_getMetaClass(class_getName([self class])) to get the metaclass.
// In summary:
// Always metaclass: Use `objc_getMetaClass(class_getName([self class]))`
// Always class: Use `[self class]`
// object_getClass(self) will return the class if self is an object and a metaclass if self is a class.

#define SWIFTUI_SAFE_WRAPPER_IMP(ReturnType, SelectorName, DefaultReturnValue, ...) \
    typedef ReturnType (*Func)(id, SEL, ##__VA_ARGS__); \
    SEL selector = NSSelectorFromString(SelectorName); \
    Func func = nil; \
    if ([self respondsToSelector:selector]) { \
        IMP impl = class_getMethodImplementation(object_getClass(self), selector); \
        func = (Func)impl; \
    } else { \
        SWIFTUI_SHIMS_LOG_ERROR("%@ can't respond to selector %@", NSStringFromClass([self class]), NSStringFromSelector(selector)); \
    } \
    if (func == nil) { \
        SWIFTUI_SHIMS_LOG_ERROR("%@ can't get method implementation for selector %@", NSStringFromClass([self class]), NSStringFromSelector(selector)); \
        return DefaultReturnValue; \
    }


SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* SwiftUIShims_h */
