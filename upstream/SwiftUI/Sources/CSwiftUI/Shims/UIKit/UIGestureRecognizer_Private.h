//
//  UIGestureRecognizer_Private.h
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef UIGestureRecognizer_Private_h
#define UIGestureRecognizer_Private_h

#include "SwiftUIBase.h"
#include "UIScrollEvent_Private.h"
#include "UITransformEvent_Private.h"

#if __has_include(<UIKit/UIKit.h>)

#import <UIKit/UIKit.h>

NS_HEADER_AUDIT_BEGIN(nullability, sendability)

@protocol _UIGestureRecognizerContainer <NSObject>
- (void)addGestureRecognizer:(UIGestureRecognizer *)gestureRecognizer SWIFTUI_SWIFT_NAME(addGestureRecognizer(_:));
- (void)removeGestureRecognizer:(UIGestureRecognizer *)gestureRecognizer SWIFTUI_SWIFT_NAME(removeGestureRecognizer(_:));
- (NSComparisonResult)_compareGestureRecognizerContainer:(id<_UIGestureRecognizerContainer>)container SWIFTUI_SWIFT_NAME(_compareGestureRecognizerContainer(_:));
@property (nonatomic, readonly) NSArray<UIGestureRecognizer *> *gestureRecognizers;
@property (nonatomic, readonly, nullable) id<_UIGestureRecognizerContainer> _parentGestureRecognizerContainer SWIFTUI_SWIFT_NAME(_parentContainer);
@property (nonatomic, readonly) NSArray<id<_UIGestureRecognizerContainer>> *_childGestureRecognizerContainers SWIFTUI_SWIFT_NAME(_childContainers);
@property (nonatomic, readonly, nullable) id<_UIGestureRecognizerContainer> _actingParentGestureRecognizerContainer SWIFTUI_SWIFT_NAME(_actingParentContainer);
@property (nonatomic, readonly, nullable) UIWindow *_eventReceivingWindow;
@property (nonatomic, readonly, nullable) UIView *_proxyView;
@end

@interface UIView (SwiftUI_GestureRecognizerContainer) <_UIGestureRecognizerContainer>
@property (nonatomic, readonly) NSArray<id<_UIGestureRecognizerContainer>> *_childGestureRecognizerContainers SWIFTUI_SWIFT_NAME(_childContainers);
@end

@protocol UIGestureRecognizerDelegatePrivate <UIGestureRecognizerDelegate>

@optional
- (BOOL)_gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldRequireFailureOfGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer;

- (BOOL)_gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldBeRequiredToFailByGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer;

- (BOOL)_gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer;

- (BOOL)_gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer;

- (BOOL)_gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldReceiveTouch:(UITouch *)touch;

- (BOOL)_gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldReceivePress:(UIPress *)press;

- (BOOL)_gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    canPreventGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer;

- (BOOL)_gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    canBePreventedByGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer;

- (BOOL)_gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    shouldReceiveEvent:(UIEvent *)event;

- (BOOL)_gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    canBeCancelledByGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer;

- (BOOL)_gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
    canCancelGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer;

@end

@interface UIGestureRecognizer (SwiftUI_Private)

@property (nonatomic, readonly) BOOL _hasUnmetFailureRequirements;

- (BOOL)_isGestureType:(NSInteger)type;

- (NSUInteger)numberOfTapsRequired;

- (NSUInteger)numberOfTouchesRequired;

- (UIEventButtonMask)buttonMaskRequired;

- (void)_updateForActiveEvents;

- (void)_transformChangedWithEvent:(UITransformEvent *)event;

- (void)_scrollingChangedWithEvent:(UIScrollEvent *)event;

@end

SWIFTUI_EXPORT
NSComparisonResult SwiftUIGestureRecognizerContainerCompare(
    id<_UIGestureRecognizerContainer> gestureContainer,
    id<_UIGestureRecognizerContainer> otherContainer,
    BOOL usePresentationValues
) SWIFTUI_SWIFT_NAME(_UIGestureRecognizerContainerCompare(_:_:_:));

SWIFTUI_EXPORT
void SwiftUIGestureRecognizerRegisterInContainer(UIGestureRecognizer *recognizer, id<_UIGestureRecognizerContainer> container) SWIFTUI_SWIFT_NAME(_UIGestureRecognizerRegisterInContainer(_:_:));

SWIFTUI_EXPORT
void SwiftUIGestureRecognizerUnregisterFromContainer(UIGestureRecognizer *recognizer, id<_UIGestureRecognizerContainer> container) SWIFTUI_SWIFT_NAME(_UIGestureRecognizerUnregisterFromContainer(_:_:));

SWIFTUI_EXPORT
NSString *SwiftUIGestureRecognizerContainerAncestralDescription(
    id<_UIGestureRecognizerContainer> container,
    NSString * _Nullable (^description)(id<_UIGestureRecognizerContainer>)
) SWIFTUI_SWIFT_NAME(_UIGestureRecognizerContainerAncestralDescription(_:_:));

NS_HEADER_AUDIT_END(nullability, sendability)

#endif
#endif
