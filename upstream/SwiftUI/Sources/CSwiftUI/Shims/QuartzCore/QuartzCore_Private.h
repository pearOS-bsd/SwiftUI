//
//  QuartzCore_Private.h
//  CSwiftUI

#ifndef QuartzCore_Private_h
#define QuartzCore_Private_h

#include "SwiftUIBase.h"

#if __has_include(<QuartzCore/QuartzCore.h>)

#import <QuartzCore/QuartzCore.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

@interface CATransactionCompletionItem : NSObject
+ (nullable CATransactionCompletionItem *)completionItem;
- (void)invalidate;
@end

SWIFTUI_EXPORT
void CALayerMapGeometry(
    CALayer * _Nullable fromLayer,
    CALayer * _Nullable toLayer,
    void (*map)(void *context, const CATransform3D *transform),
    void (*unmap)(void *context, const CATransform3D *transform),
    void *context
);

SWIFTUI_ASSUME_NONNULL_END

#endif /* __has_include(<QuartzCore/QuartzCore.h>) */

#endif /* QuartzCore_Private_h */

