//
//  CALayer+SwiftUIAddition.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef CALayer_SwiftUIAdditions_h
#define CALayer_SwiftUIAdditions_h

#include "SwiftUIBase.h"

#if __has_include(<QuartzCore/QuartzCore.h>)

#import <QuartzCore/QuartzCore.h>

// MARK: - CALayer (SwiftUIAdditions)

@interface CALayer (SwiftUIAdditions)

@property (nonatomic, assign) uint64_t swiftUI_viewTestProperties;

@property (nonatomic, assign) int64_t swiftUI_displayListID;

- (void)swiftUI_setNoAnimationDelegate SWIFTUI_SWIFT_NAME(setNoAnimationDelegate());

@end

#endif /* __has_include(<QuartzCore/QuartzCore.h>) */

#endif /* CALayer_SwiftUIAdditions_h */
