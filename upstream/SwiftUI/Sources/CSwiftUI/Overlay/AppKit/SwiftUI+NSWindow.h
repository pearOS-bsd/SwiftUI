//
//  SwiftUI+NSWindow.h
//  CSwiftUI

#ifndef SwiftUI_NSWindow_h
#define SwiftUI_NSWindow_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_OSX

#import <AppKit/AppKit.h>
#import <CoreGraphics/CGDirectDisplay.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXPORT
CGDirectDisplayID _NSWindowGetCGDisplayID(NSWindow * _Nullable window);

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_OSX */

#endif /* SwiftUI_NSWindow_h */

