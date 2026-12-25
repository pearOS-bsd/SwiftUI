//
//  SwiftUITesting_Swizzles.h
//  CSwiftUI
//
//  Audited for 6.0.87
//  Status: Complete

#ifndef SwiftUITesting_Swizzles_h
#define SwiftUITesting_Swizzles_h

#include "SwiftUIBase.h"

SWIFTUI_ASSUME_NONNULL_BEGIN

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION

SWIFTUI_EXPORT
void _PerformTestingSwizzles();

SWIFTUI_EXPORT
void _SwizzleMethods(Class class, SEL originalSelector, SEL swizzledSelector);

#endif /* SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION */

SWIFTUI_ASSUME_NONNULL_END

#endif /* SwiftUITesting_Swizzles_h */
