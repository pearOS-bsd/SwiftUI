//
//  _UIHitTestContext.h
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef _UIHitTestContext_h
#define _UIHitTestContext_h

#include "SwiftUIBase.h"
#include "UIGestureRecognizer_Private.h"

#if __has_include(<UIKit/UIKit.h>)

#import <UIKit/UIKit.h>

NS_HEADER_AUDIT_BEGIN(nullability, sendability)

@interface _UIHitTestContext : NSObject
+ (instancetype)contextWithPoint:(CGPoint)point radius:(CGFloat)radius;
@property (nonatomic, readonly) CGPoint point;
@property (nonatomic, readonly) CGFloat radius;
@end

@interface UIView (SwiftUI_HitTesting)
- (nullable UIResponder<_UIGestureRecognizerContainer> *)_hitTestWithContext:(nullable _UIHitTestContext *)context;
@end

SWIFTUI_EXPORT
_UIHitTestContext * _Nullable _UICurrentHitTestContext(void) SWIFTUI_SWIFT_NAME(getter:_UIHitTestContext.current());

NS_HEADER_AUDIT_END(nullability, sendability)

#endif /* __has_include(<UIKit/UIKit.h>) */

#endif /* _UIHitTestContext_h */
