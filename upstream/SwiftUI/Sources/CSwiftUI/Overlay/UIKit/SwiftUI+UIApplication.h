//
//  SwiftUI+UIApplication.h
//  CSwiftUI
//
//  Audited for 6.0.87
//  Status: Complete

#ifndef SwiftUI_UIApplication_h
#define SwiftUI_UIApplication_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION

#import <UIKit/UIKit.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXPORT
UIContentSizeCategory _UIApplicationDefaultContentSizeCategory();

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION */

#endif /* SwiftUI_UIApplication_h */
