//
//  UIKit_Private.m
//  SwiftUI_SPI
//
//  Status: WIP

#import "UIKit_Private.h"
#import "Shims/SwiftUIShims.h"

#if __has_include(<UIKit/UIKit.h>)

#import <objc/message.h>
#import <objc/runtime.h>

@implementation UIFocusSystem (SwiftUI_SPI)
- (void)_focusEnvironmentWillDisappear_swiftui_safe_wrapper:(id<UIFocusEnvironment>)environment {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_focusEnvironmentWillDisappear:", , id<UIFocusEnvironment>);
    func(self, selector, environment);
}

- (void)_focusEnvironmentDidAppear_swiftui_safe_wrapper:(id<UIFocusEnvironment>)environment {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_focusEnvironmentDidAppear:", , id<UIFocusEnvironment>);
    func(self, selector, environment);
}
@end

@implementation UIApplication (SwiftUI_SPI)
- (void)_performBlockAfterCATransactionCommits_swiftui_safe_wrapper:(void (^)(void))block {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_performBlockAfterCATransactionCommits:", block(),void (^)(void));
    func(self, selector, block);
}

- (void)startedTest_swiftui_safe_wrapper:(NSString *)name {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"startedTest:", , NSString *);
    func(self, selector, name);
}

- (void)finishedTest_swiftui_safe_wrapper:(NSString *)name {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"finishedTest:", , NSString *);
    func(self, selector, name);
}

- (void)failedTest_swiftui_safe_wrapper:(NSString *)name withFailure:(NSError *)failure {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"failedTest:withFailure:", , NSString *, NSError *);
    func(self, selector, name, failure);
}

- (NSString *)_launchTestName_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(NSString *, @"_launchTestName", nil);
    return func(self, selector);
}

- (void)_saveRestorationUserActivityStateForScene_swiftui_safe_wrapper:(UIScene *)scene {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_saveRestorationUserActivityStateForScene:", , UIScene *);
    func(self, selector, scene);
}
@end

@implementation UIView (SwiftUI_SPI)
- (void)_noteTraitsDidChangeRecursively_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_noteTraitsDidChangeRecursively", );
    func(self, selector);
}

- (UIResponder *)firstResponder_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(UIResponder *, @"firstResponder", nil);
    return func(self, selector);
}

- (BOOL)_shouldAnimatePropertyWithKey_swiftui_safe_wrapper:(NSString *)key {
    SWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"_shouldAnimatePropertyWithKey:", NO, NSString *);
    return func(self, selector, key);
}

- (void)_setFocusInteractionEnabled_swiftui_safe_wrapper:(BOOL)enabled {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_setFocusInteractionEnabled:", , BOOL);
    func(self, selector, enabled);
}

- (UIViewController *)_viewControllerForAncestor_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(UIViewController *, @"_viewControllerForAncestor", nil);
    return func(self, selector);
}

+ (BOOL)_isInAnimationBlockWithAnimationsEnabled_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"_isInAnimationBlockWithAnimationsEnabled", NO);
    return func(self, selector);
}

+ (NSTimeInterval)_currentAnimationDuration_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(NSTimeInterval, @"_currentAnimationDuration", 0.0);
    return func(self, selector);
}

+ (NSInteger)_currentAnimationCurve_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(NSInteger, @"_currentAnimationCurve", 0);
    return func(self, selector);
}
@end

@implementation UIViewController (SwiftUI_SPI)
- (void)_noWarn_setOverrideTraitCollection_swiftui_safe_wrapper:(UITraitCollection *)traits forChild:(UIViewController *)child {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_noWarn_setOverrideTraitCollection:forChild:", , UITraitCollection *, UIViewController *);
    func(self, selector, traits, child);
}

+ (UIViewController *)viewControllerForView_swiftui_safe_wrapper:(UIView *)view {
    SWIFTUI_SAFE_WRAPPER_IMP(UIViewController *, @"viewControllerForView:", nil, UIView *);
    return func(self, selector, view);
}

- (BOOL)_shouldIgnoreChildFocusRegions_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"_shouldIgnoreChildFocusRegions", NO);
    return func(self, selector);
}

- (BOOL)_canShowWhileLocked_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"_canShowWhileLocked", NO);
    return func(self, selector);
}
@end

@implementation UITabBarController (SwiftUI_SPI)
- (void)showBarWithTransition_swiftui_safe_wrapper:(int)transition duration:(NSTimeInterval)duration {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"showBarWithTransition:duration:", , int, NSTimeInterval);
    func(self, selector, transition, duration);
}

- (void)hideBarWithTransition_swiftui_safe_wrapper:(int)transition duration:(NSTimeInterval)duration {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"hideBarWithTransition:duration:", , int, NSTimeInterval);
    func(self, selector, transition, duration);
}
@end

#if SWIFTUI_TARGET_OS_VISION
@implementation UINavigationItem (SwiftUI_SPI)
- (void)_resetBackgroundOpacity_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_resetBackgroundOpacity", );
    func(self, selector);
}

- (void)_setBackgroundOpacity_swiftui_safe_wrapper:(double)opacity {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_setBackgroundOpacity:", , double);
    func(self, selector, opacity);
}

- (void)_setBackgroundOpacity_swiftui_safe_wrapper:(double)opacity animationDuration:(NSTimeInterval)duration {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_setBackgroundOpacity:animationDuration:", , double, NSTimeInterval);
    func(self, selector, opacity, duration);
}

- (void)_setNavigationBarBackgroundVisibility_swiftui_safe_wrapper:(NSInteger)visibility {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_setNavigationBarBackgroundVisibility:", , NSInteger);
    func(self, selector, visibility);
}

- (void)_setNavigationBarBackgroundVisibilityOnScrollDistance_swiftui_safe_wrapper:(double)distance {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_setNavigationBarBackgroundVisibilityOnScrollDistance:", , double);
    func(self, selector, distance);
}
@end
#endif

@implementation UIScreen (SwiftUI_SPI)
- (CGRect)_referenceBounds_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(CGRect, @"_referenceBounds", CGRectZero);
    return func(self, selector);
}
- (CGFloat)_pointsPerInch_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(CGFloat, @"_pointsPerInch", 0.0);
    return func(self, selector);
}
@end

@implementation UIWindow (SwiftUI_SPI)
- (UIWindowScene *) _windowHostingScene_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(UIWindowScene *, @"_windowHostingScene", nil);
    return func(self, selector);
}
@end

@implementation UIWindowScene (SwiftUI_SPI)
- (NSObject *)_focusSystemSceneComponent_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(NSObject *, @"_focusSystemSceneComponent", nil);
    return func(self, selector);
}

- (UIUserInterfaceStyle) _systemUserInterfaceStyle_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(UIUserInterfaceStyle, @"_systemUserInterfaceStyle", UIUserInterfaceStyleUnspecified);
    return func(self, selector);
}
#if SWIFTUI_LINK_BACKLIGHTSERVICES
- (BLSBacklightFBSSceneEnvironment *)_backlightSceneEnvironment_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(BLSBacklightFBSSceneEnvironment *, @"_backlightSceneEnvironment", nil);
    return func(self, selector);
}
#endif
@end

@implementation UITraitCollection (SwiftUI_SPI)
- (NSObject *)_environmentWrapper_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(NSObject *, @"_environmentWrapper", nil);
    return func(self, selector);
}
@end

@implementation UIBezierPath (SwiftUI_SPI)
+ (instancetype)_bezierPathWithArcRoundedRect_swiftui_safe_wrapper:(CGRect)rect cornerRadius:(CGFloat)cornerRadius {
    SWIFTUI_SAFE_WRAPPER_IMP(UIBezierPath *, @"_bezierPathWithArcRoundedRect:cornerRadius:", [self bezierPathWithRoundedRect:rect cornerRadius:cornerRadius], CGRect, CGFloat);
    return func(self, selector, rect, cornerRadius);
}
@end

void __UITextInputTraitSetForceEnableDictation(id<UITextInputTraits_Private> traits, BOOL value) {
    SEL selector = @selector(setForceEnableDictation:);
    if ([traits respondsToSelector:selector]) {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(traits, selector, value);
    }
}

void __UITextInputTraitSetForceDisableDictation(id<UITextInputTraits_Private> traits, BOOL value) {
    SEL selector = @selector(setForceDisableDictation:);
    if ([traits respondsToSelector:selector]) {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(traits, selector, value);
    }
}

void __UITextInputTraitSetForceSpellingDictation(id<UITextInputTraits_Private> traits, BOOL value) {
    SEL selector = @selector(setForceSpellingDictation:);
    if ([traits respondsToSelector:selector]) {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(traits, selector, value);
    }
}

void __UITextInputTraitSetPreferOnlineDictation(id<UITextInputTraits_Private> traits, BOOL value) {
    SEL selector = @selector(setPreferOnlineDictation:);
    if ([traits respondsToSelector:selector]) {
        ((void (*)(id, SEL, BOOL))objc_msgSend)(traits, selector, value);
    }
}

@implementation UITextField (SwiftUI_SPI)
- (NSRange)selectionRange_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(NSRange, @"selectionRange", NSMakeRange(NSNotFound, 0));
    return func(self, selector);
}

- (void)setSelectionRange_swiftui_safe_wrapper:(NSRange)range {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"setSelectionRange:", , NSRange);
    func(self, selector, range);
}
@end

@implementation UITextView (SwiftUI_SPI)
- (void)setAttributedPlaceholder_swiftui_safe_wrapper:(nullable NSAttributedString *)attributedPlaceholder {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"setAttributedPlaceholder:", , NSAttributedString *);
    func(self, selector, attributedPlaceholder);
}
@end

@implementation NSTextStorage (SwiftUI_SPI)
- (void)coordinateEditing_swiftui_safe_wrapper:(void (^)(NSTextStorage * _Nullable))block {
    SEL selector = NSSelectorFromString(@"coordinateEditing:");
    if ([self respondsToSelector:selector]) {
        ((void (*)(id, SEL, void (^)(NSTextStorage * _Nullable)))objc_msgSend)(self, selector, block);
        return;
    }
    [self beginEditing];
    block(self);
    [self endEditing];
}
@end

#endif /* __has_include(<UIKit/UIKit.h>) */
