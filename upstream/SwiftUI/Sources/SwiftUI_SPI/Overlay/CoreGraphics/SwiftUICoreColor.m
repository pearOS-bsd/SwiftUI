//
//  SwiftUICoreColor.m
//  SwiftUI_SPI
//
//  Audited for 6.0.87
//  Status: Complete

#include "SwiftUICoreColor.h"

#if SWIFTUI_TARGET_OS_DARWIN
#include "SwiftUICoreGraphicsContext.h"
#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
#include <UIKit/UIKit.h>
#else
#include <AppKit/AppKit.h>
#endif

Class SwiftUICoreColorClass(SwiftUICoreSystem system);

#if SWIFTUI_TARGET_OS_OSX
id NSColorSpaceForCGColorSpace(CGColorSpaceRef cgColorSpace);
Class NSColorSpaceClass(void);

@protocol SwiftUICorePlatformUIColor <NSObject>
- (instancetype)initWithRed:(CGFloat)red green:(CGFloat)green blue:(CGFloat)blue alpha:(CGFloat)alpha;
- (BOOL)getRed:(nullable CGFloat *)red green:(nullable CGFloat *)green blue:(nullable CGFloat *)blue alpha:(nullable CGFloat *)alpha;
@end
#endif

BOOL SwiftUICoreColorPlatformColorGetComponents(SwiftUICoreSystem system, id color, CGFloat *red, CGFloat *green, CGFloat *blue, CGFloat *alpha) {
    Class colorClass = SwiftUICoreColorClass(system);
    if (!colorClass) {
        return NO;
    }
    #if SWIFTUI_TARGET_OS_OSX
    if (system == SwiftUICoreSystemAppKit) {
        CGColorSpaceRef cgColorSpace = CGColorSpaceCreateWithName(kCGColorSpaceExtendedSRGB);
        id colorSpace = NSColorSpaceForCGColorSpace(cgColorSpace);
        CGColorSpaceRelease(cgColorSpace);
        NSColor *nameSpaceColor = [color colorUsingColorSpace:colorSpace];
        if (nameSpaceColor) {
            [nameSpaceColor getRed:red green:green blue: blue alpha: alpha];
            return YES;
        } else {
            return NO;
        }
    } else {
        return [(id<SwiftUICorePlatformUIColor>)color getRed:red green:green blue:blue alpha:alpha];
    }
    #else
    return [color getRed:red green:green blue:blue alpha:alpha];
    #endif
}

id SwiftUICorePlatformColorForRGBA(SwiftUICoreSystem system, CGFloat red, CGFloat green, CGFloat blue, CGFloat alpha) {
    Class colorClass = SwiftUICoreColorClass(system);
    if (!colorClass) {
        return nil;
    }
    #if SWIFTUI_TARGET_OS_OSX
    if (system == SwiftUICoreSystemAppKit) {
        CGColorSpaceRef cgColorSpace = CGColorSpaceCreateWithName(kCGColorSpaceExtendedSRGB);
        id colorSpace = NSColorSpaceForCGColorSpace(cgColorSpace);
        CGColorSpaceRelease(cgColorSpace);
        return [colorClass colorWithColorSpace:colorSpace components:(CGFloat[]){red, green, blue, alpha} count:4];
    } else {
        return [(id<SwiftUICorePlatformUIColor>)[colorClass alloc] initWithRed:red green:green blue:blue alpha:alpha];
    }
    #else
    return [[colorClass alloc] initWithRed:red green:green blue:blue alpha:alpha];
    #endif
}

Class _Nullable SwiftUICoreColorGetKitColorClass(SwiftUICoreSystem system) {
    return SwiftUICoreColorClass(system);
}

Class _Nullable SwiftUICoreColorClass(SwiftUICoreSystem system) {
    static BOOL isValid = true;
    static Class colorClass;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        #if SWIFTUI_TARGET_OS_OSX
        if (system == SwiftUICoreSystemUIKit) {
            Class class = NSClassFromString(@"UIColor");
            colorClass = class;
            isValid = class != nil;
        }
        if (system == SwiftUICoreSystemAppKit) {
            Class class = NSClassFromString(@"NSColor");
            colorClass = class;
            isValid = class != nil;
        }
        #else
        Class class = NSClassFromString(@"UIColor");
        colorClass = class;
        isValid = class != nil;
        #endif
    });
    if (isValid) {
        return colorClass;
    } else {
        [NSException raise:@"Invalid core color" format:@""];
    }
}

#if SWIFTUI_TARGET_OS_OSX
id NSColorSpaceForCGColorSpace(CGColorSpaceRef cgColorSpace) {
    Class colorSpaceClass = NSColorSpaceClass();
    if (colorSpaceClass) {
        return [[colorSpaceClass alloc] initWithCGColorSpace:cgColorSpace];
    } else {
        return nil;
    }
}

SWIFTUI_INLINE
Class NSColorSpaceClass(void) {
    static Class colorSpaceClass;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        colorSpaceClass = NSClassFromString(@"NSColorSpace");
    });
    return colorSpaceClass;
}
#endif

@interface SwiftUICoreColor () {
    CGColorRef _color;
}
@end

@implementation SwiftUICoreColor

+ (NSObject *)colorWithSystem:(SwiftUICoreSystem)system cgColor: (CGColorRef)cgColor {
    Class colorClass = SwiftUICoreColorClass(system);
    if (colorClass) {
        return [colorClass colorWithCGColor:cgColor];
    } else {
        return [[SwiftUICoreColor alloc] initWithCGColor:cgColor];
    }
}

+ (NSObject *)blackColorWithSystem:(SwiftUICoreSystem)system {
    Class colorClass = SwiftUICoreColorClass(system);
    return [colorClass blackColor];
}

+ (NSObject *)systemRedColorWithSystem:(SwiftUICoreSystem)system {
    Class colorClass = SwiftUICoreColorClass(system);
    return [colorClass systemRedColor];
}

+ (NSObject *)systemOrangeColorWithSystem:(SwiftUICoreSystem)system {
    Class colorClass = SwiftUICoreColorClass(system);
    return [colorClass systemOrangeColor];
}

+ (NSObject *)systemYellowColorWithSystem:(SwiftUICoreSystem)system {
    Class colorClass = SwiftUICoreColorClass(system);
    return [colorClass systemYellowColor];
}

+ (NSObject *)systemGreenColorWithSystem:(SwiftUICoreSystem)system {
    Class colorClass = SwiftUICoreColorClass(system);
    return [colorClass systemGreenColor];
}

+ (NSObject *)systemTealColorWithSystem:(SwiftUICoreSystem)system {
    Class colorClass = SwiftUICoreColorClass(system);
    return [colorClass systemTealColor];
}

+ (NSObject *)systemMintColorWithSystem:(SwiftUICoreSystem)system {
    Class colorClass = SwiftUICoreColorClass(system);
    return [colorClass systemMintColor];
}

+ (NSObject *)systemCyanColorWithSystem:(SwiftUICoreSystem)system {
    Class colorClass = SwiftUICoreColorClass(system);
    return [colorClass systemCyanColor];
}

+ (NSObject *)systemBlueColorWithSystem:(SwiftUICoreSystem)system {
    Class colorClass = SwiftUICoreColorClass(system);
    return [colorClass systemBlueColor];
}

+ (NSObject *)systemIndigoColorWithSystem:(SwiftUICoreSystem)system {
    Class colorClass = SwiftUICoreColorClass(system);
    return [colorClass systemIndigoColor];
}

+ (NSObject *)systemPurpleColorWithSystem:(SwiftUICoreSystem)system {
    Class colorClass = SwiftUICoreColorClass(system);
    return [colorClass systemPurpleColor];
}

+ (NSObject *)systemPinkColorWithSystem:(SwiftUICoreSystem)system {
    Class colorClass = SwiftUICoreColorClass(system);
    return [colorClass systemPinkColor];
}

+ (NSObject *)systemBrownColorWithSystem:(SwiftUICoreSystem)system {
    Class colorClass = SwiftUICoreColorClass(system);
    return [colorClass systemBrownColor];
}

+ (NSObject *)systemGrayColorWithSystem:(SwiftUICoreSystem)system {
    Class colorClass = SwiftUICoreColorClass(system);
    return [colorClass systemGrayColor];
}

- (instancetype)initWithCGColor:(CGColorRef)cgColor {
    if (self = [super init]) {
        _color = CGColorRetain(cgColor);
    }
    return self;
}

- (void)dealloc {
    CGColorRelease(_color);
}

- (void)set {
    CGContextRef context = SwiftUICoreGraphicsContext.current.CGContext;
    if (!context) {
        return;
    }
    CGContextSetFillColorWithColor(context, self.CGColor);
    CGContextSetStrokeColorWithColor(context, self.CGColor);
}

- (void)setFill {
    CGContextRef context = SwiftUICoreGraphicsContext.current.CGContext;
    if (!context) {
        return;
    }
    CGContextSetFillColorWithColor(context, self.CGColor);
}

- (void)setStroke {
    CGContextRef context = SwiftUICoreGraphicsContext.current.CGContext;
    if (!context) {
        return;
    }
    CGContextSetStrokeColorWithColor(context, self.CGColor);
}

- (CGColorRef)CGColor {
    return _color;
}

- (SwiftUICoreColor *)colorWithAlphaComponent:(CGFloat)alpha {
    CGColorRef newColor = CGColorCreateCopyWithAlpha(_color, alpha);
    SwiftUICoreColor *color = [[SwiftUICoreColor alloc] initWithCGColor:newColor];
    CGColorRelease(newColor);
    return color;
}

@end

#endif
