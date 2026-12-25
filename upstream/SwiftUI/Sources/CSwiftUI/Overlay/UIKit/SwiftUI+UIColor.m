//
//  SwiftUI+UIColor.m
//  CSwiftUI
//
//  Audited for 6.0.87
//  Status: Complete

#import "SwiftUI+UIColor.h"

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION

BOOL _UIColorDependsOnTraitCollection(UIColor *color) {
    static IMP UIColor_imp = nil;
    static dispatch_once_t once;

    SEL selector = @selector(resolvedColorWithTraitCollection:);
    dispatch_once(&once, ^{
        UIColor_imp = [UIColor instanceMethodForSelector:selector];
    });
    return [color methodForSelector:selector] != UIColor_imp;
}

@implementation UIColor (SwiftUI)

- (instancetype)initWithColor__swiftUI__:(UIColor *)color {
    self = color;
    return self;
}

@end

#endif
