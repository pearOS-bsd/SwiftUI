//
//  SwiftUI+NSView.h
//  CSwiftUI
//
//  Audited for 6.0.87
//  Status: WIP

#ifndef SwiftUI_NSView_h
#define SwiftUI_NSView_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_OSX

#import <AppKit/AppKit.h>
#import <QuartzCore/CALayer.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

@interface NSView (SwiftUI)

@property (strong, nullable) NSView *maskView;

- (void)setFlipped:(BOOL)flipped;

@end

void _SetLayerViewDelegate(CALayer *layer, id view);

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_OSX */

#endif /* SwiftUI_NSView_h */
