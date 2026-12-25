//
//  CoreAnimation_Private.h
//  SwiftUI_SPI

#ifndef CoreAnimation_Private_h
#define CoreAnimation_Private_h

#include "SwiftUIBase.h"

#if __has_include(<QuartzCore/CoreAnimation.h>)

#import <QuartzCore/CoreAnimation.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

struct CAColorMatrix {
    float m11, m12, m13, m14, m15;
    float m21, m22, m23, m24, m25;
    float m31, m32, m33, m34, m35;
    float m41, m42, m43, m44, m45;
};
typedef struct CAColorMatrix CAColorMatrix;

@interface NSValue (SwiftUI_SPI)
+ (NSValue *)valueWithCAColorMatrix_swiftui_safe_wrapper:(CAColorMatrix)t SWIFTUI_SWIFT_NAME(init(caColorMatrix:));
@end

@interface CADisplay : NSObject {
    void * _impl;
}
@end

@interface CADisplayLink (SwiftUI_SPI)

+ (instancetype)displayLinkWithDisplay_swiftui_safe_wrapper:(CADisplay *)display target:(id)target selector:(SEL)selector SWIFTUI_SWIFT_NAME(init(display:target:selector:));

@property(readonly, assign, nonatomic) CADisplay* display_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(display);

- (void)setHighFrameRateReasons_swiftui_safe_wrapper:(const uint32_t *)reasons count:(NSInteger)count SWIFTUI_SWIFT_NAME(setHighFrameRateReasons(_:count:));
@end

// MARK: - CATransaction (Private)

@interface CATransaction (SwiftUI_Private)

/// Activate a background Core Animation context for off-main-thread rendering.
/// Must be called before any CA operations on a background thread.
+ (void)activateBackground:(BOOL)activate;

@end

SWIFTUI_ASSUME_NONNULL_END

#endif /* CoreAnimation.h */

#endif /* CoreAnimation_Private_h */
