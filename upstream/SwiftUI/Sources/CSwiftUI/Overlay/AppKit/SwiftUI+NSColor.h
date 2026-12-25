//
//  SwiftUI+NSColor.h
//  CSwiftUI
//
//  Audited for 6.0.87
//  Status: WIP

#ifndef SwiftUI_NSColor_h
#define SwiftUI_NSColor_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_OSX

#import <AppKit/AppKit.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXPORT
BOOL _NSColorDependsOnAppearance(NSColor *color);

@interface NSColor (SwiftUI_NSColor)

// Workaround Swift initializer limitation
- (instancetype)initWithColor__swiftUI__:(NSColor *)color;

@end

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_OSX */

#endif /* SwiftUI_NSColor_h */
