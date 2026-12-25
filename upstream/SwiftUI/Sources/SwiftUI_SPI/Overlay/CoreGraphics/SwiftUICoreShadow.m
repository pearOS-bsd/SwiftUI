//
//  SwiftUICoreShadow.m
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#include "SwiftUICoreShadow.h"

#if SWIFTUI_TARGET_OS_DARWIN

#include "SwiftUICoreColor.h"

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
#include <UIKit/UIKit.h>
#elif SWIFTUI_TARGET_OS_OSX
#include <AppKit/AppKit.h>
#endif

CGSize SwiftUICoreShadowGetOffset(id shadow) {
    return [(NSShadow *)shadow shadowOffset];
}

CGFloat SwiftUICoreShadowGetBlurRadius(id shadow) {
    return [(NSShadow *)shadow shadowBlurRadius];
}

id _Nullable SwiftUICoreShadowGetPlatformColor(id shadow) {
    return [(NSShadow *)shadow shadowColor];
}

Class _Nullable SwiftUICoreShadowClass(void) {
    static BOOL isValid = false;
    static Class shadowClass = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        Class class = NSClassFromString(@"NSShadow");
        shadowClass = class;
        isValid = class != nil;
    });
    if (isValid) {
        return shadowClass;
    }
    return nil;
}

id _Nullable SwiftUICoreMakeNSShadow(
    id color,
    CGFloat offsetX,
    CGFloat offsetY,
    CGFloat blurRadius
) {
    NSShadow *shadow = [[SwiftUICoreShadowClass() alloc] init];
    shadow.shadowOffset = CGSizeMake(offsetX, offsetY);
    shadow.shadowBlurRadius = blurRadius;
    shadow.shadowColor = color;
    return shadow;
}

static id custom_shadow_style_color(SwiftUICoreSystem system) {
    static id color;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        const CGFloat components[] = {
            -1.0,
            -1.0,
            -1.0,
            1.0 / 512.0,
        };
        CGColorSpaceRef colorSpace = CGColorSpaceCreateWithName(
            kCGColorSpaceExtendedSRGB
        );
        CGColorRef cgColor = CGColorCreate(colorSpace, components);
        CGColorSpaceRelease(colorSpace);
        color = [SwiftUICoreColorGetKitColorClass(system) colorWithCGColor:cgColor];
        CGColorRelease(cgColor);
    });
    return color;
}

id _Nullable SwiftUICoreMakeNSShadowWithCustomStyleIndex(
    SwiftUICoreSystem system,
    CGFloat index
) {
    NSShadow *shadow = [[SwiftUICoreShadowClass() alloc] init];
    shadow.shadowBlurRadius = index;
    shadow.shadowColor = custom_shadow_style_color(system);
    return shadow;
}

#endif
