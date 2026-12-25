//
//  SwiftUICoreColor.h
//  SwiftUI_SPI
//
//  Audited for 6.0.87
//  Status: Complete

#ifndef SwiftUICoreColor_h
#define SwiftUICoreColor_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#include <CoreGraphics/CoreGraphics.h>
#include "SwiftUICoreSystem.h"

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXPORT
BOOL SwiftUICoreColorPlatformColorGetComponents(SwiftUICoreSystem system, id color, CGFloat *red, CGFloat *green, CGFloat *blue, CGFloat *alpha) SWIFTUI_SWIFT_NAME(CoreColorPlatformColorGetComponents(system:color:red:green:blue:alpha:));

SWIFTUI_EXPORT
id _Nullable SwiftUICorePlatformColorForRGBA(SwiftUICoreSystem system, CGFloat red, CGFloat green, CGFloat blue, CGFloat alpha) SWIFTUI_SWIFT_NAME(CorePlatformColorForRGBA(system:red:green:blue:alpha:));

SWIFTUI_EXPORT
Class _Nullable SwiftUICoreColorGetKitColorClass(SwiftUICoreSystem system) SWIFTUI_SWIFT_NAME(CoreColorGetKitColorClass(system:));

SWIFTUI_SWIFT_NAME(CoreColor)
@interface SwiftUICoreColor : NSObject

+ (nullable NSObject *)colorWithSystem:(SwiftUICoreSystem)system cgColor: (CGColorRef)cgColor;
+ (nullable NSObject *)blackColorWithSystem:(SwiftUICoreSystem)system;
+ (nullable NSObject *)systemRedColorWithSystem:(SwiftUICoreSystem)system;
+ (nullable NSObject *)systemOrangeColorWithSystem:(SwiftUICoreSystem)system;
+ (nullable NSObject *)systemYellowColorWithSystem:(SwiftUICoreSystem)system;
+ (nullable NSObject *)systemGreenColorWithSystem:(SwiftUICoreSystem)system;
+ (nullable NSObject *)systemTealColorWithSystem:(SwiftUICoreSystem)system;
+ (nullable NSObject *)systemMintColorWithSystem:(SwiftUICoreSystem)system;
+ (nullable NSObject *)systemCyanColorWithSystem:(SwiftUICoreSystem)system;
+ (nullable NSObject *)systemBlueColorWithSystem:(SwiftUICoreSystem)system;
+ (nullable NSObject *)systemIndigoColorWithSystem:(SwiftUICoreSystem)system;
+ (nullable NSObject *)systemPurpleColorWithSystem:(SwiftUICoreSystem)system;
+ (nullable NSObject *)systemPinkColorWithSystem:(SwiftUICoreSystem)system;
+ (nullable NSObject *)systemBrownColorWithSystem:(SwiftUICoreSystem)system;
+ (nullable NSObject *)systemGrayColorWithSystem:(SwiftUICoreSystem)system;

- (instancetype)initWithCGColor:(CGColorRef)cgColor;
- (void)set;
- (void)setFill;
- (void)setStroke;
- (CGColorRef)CGColor;
- (SwiftUICoreColor *)colorWithAlphaComponent:(CGFloat)alpha;

@end

SWIFTUI_ASSUME_NONNULL_END

#endif

#endif /* SwiftUICoreColor_h */
