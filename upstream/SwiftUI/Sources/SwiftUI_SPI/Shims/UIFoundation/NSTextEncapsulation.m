//
//  NSTextEncapsulation.m
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#include "NSTextEncapsulation.h"

#if SWIFTUI_TARGET_OS_DARWIN

@implementation NSTextEncapsulation (SwiftUICore)

- (void)setPlatformColor:(NSObject * _Nullable)platformColor {
    self.color = platformColor;
}

@end

#endif
