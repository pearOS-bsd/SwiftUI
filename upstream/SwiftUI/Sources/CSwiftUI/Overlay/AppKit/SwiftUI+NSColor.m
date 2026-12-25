//
//  SwiftUI+NSColor.m
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: WIP

#import "SwiftUI+NSColor.h"

#if SWIFTUI_TARGET_OS_OSX

BOOL _NSColorDependsOnAppearance(NSColor *color) {
    return [color isKindOfClass:NSClassFromString(@"NSDynamicNamedColor")];
}

@implementation NSColor (SwiftUI_NSColor)

- (instancetype)initWithColor__swiftUI__:(NSColor *)color {
    self = color;
    return self;
}

@end

#endif
