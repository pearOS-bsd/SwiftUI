//
//  SwiftUI+UIColor.h
//  CSwiftUI
//
//  Audited for 6.0.87
//  Status: Complete

#ifndef SwiftUI_UIColor_h
#define SwiftUI_UIColor_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION

#import <UIKit/UIKit.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXPORT
BOOL _UIColorDependsOnTraitCollection(UIColor *color);

@interface UIColor (SwiftUI)

// Workaround Swift initializer limitation
- (instancetype)initWithColor__swiftUI__:(UIColor *)color;

@end

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION */

#endif /* SwiftUI_UIColor_h */
