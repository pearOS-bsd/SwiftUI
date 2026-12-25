//
//  SwiftUIBase.h
//  SwiftUI
//
//  Audited for 3.5.2
//  Status: Complete

#ifndef SwiftUIBase_h
#define SwiftUIBase_h

#include <CoreFoundation/CoreFoundation.h>
#include <stdint.h>
#include <stdbool.h>
#include <stdio.h>
#include "SwiftUITargetConditionals.h"

#if SWIFTUI_TARGET_OS_DARWIN
#if (defined(__IPHONE_26_0) && __IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_26_0) || \
    (defined(__MAC_26_0) && __MAC_OS_X_VERSION_MAX_ALLOWED >= __MAC_26_0) || \
    (defined(__TV_26_0) && __TV_OS_VERSION_MAX_ALLOWED >= __TV_26_0) || \
    (defined(__WATCH_26_0) && __WATCH_OS_VERSION_MAX_ALLOWED >= __WATCH_26_0) || \
    (defined(__VISIONOS_26_0) && __VISION_OS_VERSION_MAX_ALLOWED >= __VISIONOS_26_0)
#define SWIFTUI_HAS_SDK_26_ADDITIONS 1
#else
#define SWIFTUI_HAS_SDK_26_ADDITIONS 0
#endif

#if (defined(__IPHONE_27_0) && __IPHONE_OS_VERSION_MAX_ALLOWED >= __IPHONE_27_0) || \
    (defined(__MAC_27_0) && __MAC_OS_X_VERSION_MAX_ALLOWED >= __MAC_27_0) || \
    (defined(__TV_27_0) && __TV_OS_VERSION_MAX_ALLOWED >= __TV_27_0) || \
    (defined(__WATCH_27_0) && __WATCH_OS_VERSION_MAX_ALLOWED >= __WATCH_27_0) || \
    (defined(__VISIONOS_27_0) && __VISION_OS_VERSION_MAX_ALLOWED >= __VISIONOS_27_0)
#define SWIFTUI_HAS_SDK_27_ADDITIONS 1
#else
#define SWIFTUI_HAS_SDK_27_ADDITIONS 0
#endif
#else
#define SWIFTUI_HAS_SDK_26_ADDITIONS 0
#define SWIFTUI_HAS_SDK_27_ADDITIONS 0
#endif

#if defined(__cplusplus)
#define SWIFTUI_INLINE inline
#else
#define SWIFTUI_INLINE
#endif

#if defined(__cplusplus)
#define SWIFTUI_EXTERN_C_BEGIN extern "C" {
#define SWIFTUI_EXTERN_C_END   }
#else
#define SWIFTUI_EXTERN_C_BEGIN
#define SWIFTUI_EXTERN_C_END
#endif

#if __has_feature(assume_nonnull)
#define SWIFTUI_ASSUME_NONNULL_BEGIN _Pragma("clang assume_nonnull begin")
#define SWIFTUI_ASSUME_NONNULL_END   _Pragma("clang assume_nonnull end")
#else
#define SWIFTUI_ASSUME_NONNULL_BEGIN
#define SWIFTUI_ASSUME_NONNULL_END
#endif

#if SWIFTUI_TARGET_OS_WIN32
    #if defined(__cplusplus)
        #define _SWIFTUI_EXTERN extern "C"
    #else
        #define _SWIFTUI_EXTERN extern
    #endif

    #if defined(_WINDLL)
        #if defined(SWIFTUI_EXPORTS)
            #define SWIFTUI_EXPORT _SWIFTUI_EXTERN __declspec(dllexport)
        #else
            #define SWIFTUI_EXPORT _SWIFTUI_EXTERN __declspec(dllimport)
        #endif
    #else
        #define SWIFTUI_EXPORT _SWIFTUI_EXTERN
    #endif
#else
#define SWIFTUI_EXPORT extern
#endif

#if __has_attribute(swift_private)
# define SWIFTUI_REFINED_FOR_SWIFT __attribute__((swift_private))
#else
# define SWIFTUI_REFINED_FOR_SWIFT
#endif

#if __has_attribute(swift_name)
# define SWIFTUI_SWIFT_NAME(_name) __attribute__((swift_name(#_name)))
#else
# define SWIFTUI_SWIFT_NAME(_name)
#endif

#if __has_attribute(swift_wrapper)
#define SWIFTUI_SWIFT_STRUCT __attribute__((swift_wrapper(struct)))
#else
#define SWIFTUI_SWIFT_STRUCT
#endif

#define SWIFTUI_ENUM CF_ENUM
#define SWIFTUI_CLOSED_ENUM CF_CLOSED_ENUM
#define SWIFTUI_OPTIONS CF_OPTIONS

#ifndef SWIFTUI_IMPLICIT_BRIDGING_ENABLED
#if __has_feature(arc_cf_code_audited)
#define SWIFTUI_IMPLICIT_BRIDGING_ENABLED _Pragma("clang arc_cf_code_audited begin")
#else
#define SWIFTUI_IMPLICIT_BRIDGING_ENABLED
#endif
#endif

#ifndef SWIFTUI_IMPLICIT_BRIDGING_DISABLED
#if __has_feature(arc_cf_code_audited)
#define SWIFTUI_IMPLICIT_BRIDGING_DISABLED _Pragma("clang arc_cf_code_audited end")
#else
#define SWIFTUI_IMPLICIT_BRIDGING_DISABLED
#endif
#endif

// Marks functions which return a CF type that needs to be released by the caller but whose names are not consistent with CoreFoundation naming rules. The recommended fix to this is to rename the functions, but this macro can be used to let the clang static analyzer know of any exceptions that cannot be fixed.
// This macro is ONLY to be used in exceptional circumstances, not to annotate functions which conform to the CoreFoundation naming rules.
#ifndef SWIFTUI_RETURNS_RETAINED
#if __has_feature(attribute_cf_returns_retained)
#define SWIFTUI_RETURNS_RETAINED __attribute__((cf_returns_retained))
#else
#define SWIFTUI_RETURNS_RETAINED
#endif
#endif

// Marks functions which return a CF type that may need to be retained by the caller but whose names are not consistent with CoreFoundation naming rules. The recommended fix to this is to rename the functions, but this macro can be used to let the clang static analyzer know of any exceptions that cannot be fixed.
// This macro is ONLY to be used in exceptional circumstances, not to annotate functions which conform to the CoreFoundation naming rules.
#ifndef SWIFTUI_RETURNS_NOT_RETAINED
#if __has_feature(attribute_cf_returns_not_retained)
#define SWIFTUI_RETURNS_NOT_RETAINED __attribute__((cf_returns_not_retained))
#else
#define SWIFTUI_RETURNS_NOT_RETAINED
#endif
#endif

#endif /* SwiftUIBase_h */
