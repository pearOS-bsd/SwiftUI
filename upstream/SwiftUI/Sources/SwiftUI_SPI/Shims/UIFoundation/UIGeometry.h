//
//  UIGeometry.h
//  SwiftUI_SPI

#pragma once

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

@interface NSValue (SwiftUI_UIGeometry)

+ (NSValue *)valueWithCGPoint_swiftui_safe_wrapper:(CGPoint)point SWIFTUI_SWIFT_NAME(init(cgPoint:));
+ (NSValue *)valueWithCGSize_swiftui_safe_wrapper:(CGSize)size SWIFTUI_SWIFT_NAME(init(cgSize:));
+ (NSValue *)valueWithCGRect_swiftui_safe_wrapper:(CGRect)rect SWIFTUI_SWIFT_NAME(init(cgRect:));

@end

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */
