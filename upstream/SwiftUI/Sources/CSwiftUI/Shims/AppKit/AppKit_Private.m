//
//  AppKit_Private.m
//  SwiftUI_SPI
//
//  Status: WIP

#import "AppKit_Private.h"
#import "Shims/SwiftUIShims.h"

#if __has_include(<AppKit/AppKit.h>)

#import <objc/message.h>
#import <objc/runtime.h>

Class _Nullable AXNSTableRowClass(void) {
    static Class tableRowClass;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        tableRowClass = NSClassFromString(@"NSTableRow");
    });
    return tableRowClass;
}

Class _Nullable AXNSTableViewCellMockElementClass(void) {
    static Class tableViewCellMockElementClass;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        tableViewCellMockElementClass = NSClassFromString(@"NSTableViewCellMockElement");
    });
    return tableViewCellMockElementClass;
}

BOOL _SwiftUI_AppIsViewBridgeService(void) {
    Class serviceViewControllerClass = NSClassFromString(@"NSServiceViewController");
    SEL selector = @selector(currentAppIsViewService);
    if (serviceViewControllerClass != nil && [serviceViewControllerClass respondsToSelector:selector]) {
        return ((BOOL (*)(Class, SEL))objc_msgSend)(serviceViewControllerClass, selector);
    }
    return NO;
}

@implementation NSAppearance (SwiftUI_SPI)
- (CGSize)_frameSizeForWidget_swiftui_safe_wrapper:(NSDictionary *)options {
    SWIFTUI_SAFE_WRAPPER_IMP(CGSize, @"_frameSizeForWidget:", CGSizeZero, NSDictionary *);
    return func(self, selector, options);
}

- (NSEdgeInsets)_alignmentRectInsetsForWidget_swiftui_safe_wrapper:(NSDictionary *)options {
    SWIFTUI_SAFE_WRAPPER_IMP(NSEdgeInsets, @"_alignmentRectInsetsForWidget:", NSEdgeInsetsZero, NSDictionary *);
    return func(self, selector, options);
}
@end

@implementation NSColor (SwiftUI_SPI)
- (nullable NSColor *)_colorForSelectedTextBackground_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(NSColor *, @"_colorForSelectedTextBackground", nil);
    return func(self, selector);
}
@end

@implementation NSWorkspace (SwiftUI_SPI)
- (BOOL)accessibilityDisplayShouldShowToolbarButtonShapes_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"accessibilityDisplayShouldShowToolbarButtonShapes", NO);
    return func(self, selector);
}

- (BOOL)accessibilityDisplayShouldReduceHoverReveal_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"accessibilityDisplayShouldReduceHoverReveal", NO);
    return func(self, selector);
}
@end

@implementation NSView (SwiftUI_SPI)
- (NSViewSemanticContext)_effectiveSemanticContext_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(NSViewSemanticContext, @"_effectiveSemanticContext", NSViewSemanticContextUnspecified);
    return func(self, selector);
}
@end

@implementation NSWindow (SwiftUI_SPI)
- (BOOL)_hasActiveAppearanceIgnoringKeyFocus_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"_hasActiveAppearanceIgnoringKeyFocus", YES);
    return func(self, selector);
}

- (BOOL)hasMainAppearance_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"hasMainAppearance", self.isMainWindow);
    return func(self, selector);
}

- (BOOL)hasKeyAppearance_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"hasKeyAppearance", self.isKeyWindow);
    return func(self, selector);
}

- (void)_accessibilitySetSwiftUIDelegate_swiftui_safe_wrapper:(nullable id<NSWindowSwiftUIDelegate>)delegate {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_accessibilitySetSwiftUIDelegate:", , id<NSWindowSwiftUIDelegate>);
    func(self, selector, delegate);
}
@end

@implementation NSApplication (SwiftUI_SPI)

- (void)markAppLaunchComplete_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"markAppLaunchComplete",);
    func(self, selector);
}

- (void)startedTest_swiftui_safe_wrapper:(NSString *)name {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"startedTest:", , NSString *);
    func(self, selector, name);
}

- (void)finishedTest_swiftui_safe_wrapper:(NSString *)name extraResults:(nullable id)extraResults {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"finishedTest:extraResults:", , NSString *, id);
    func(self, selector, name, extraResults);
}

- (void)failedTest_swiftui_safe_wrapper:(NSString *)name withFailure:(NSError *)failure {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"failedTest:withFailure:", , NSString *, NSError *);
    func(self, selector, name, failure);
}
@end

@implementation NSMenu (SwiftUI_SPI)
+ (void)_setAlwaysCallDelegateBeforeSidebandUpdaters_swiftui_safe_wrapper:(BOOL)value {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_setAlwaysCallDelegateBeforeSidebandUpdaters:", , BOOL);
    func(self, selector, value);
}

+ (void)_setAlwaysInstallWindowTabItems_swiftui_safe_wrapper:(BOOL)value {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_setAlwaysInstallWindowTabItems:", , BOOL);
    func(self, selector, value);
}
@end

@implementation NSDocumentController (SwiftUI_SPI)
+ (void)_setUsingModernDocuments_swiftui_safe_wrapper:(BOOL)value {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"_setUsingModernDocuments:", , BOOL);
    func(self, selector, value);
}
@end

@implementation NSWindow (SwiftUITitlebar)
- (void)setTitlebarHidden_swiftui_safe_wrapper:(BOOL)hidden {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"setTitlebarHidden:", , BOOL);
    func(self, selector, hidden);
}

- (void)setTitlebarAlphaValue_swiftui_safe_wrapper:(double)value animated:(BOOL)animated {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"setTitlebarAlphaValue:", , double);
    if (animated) {
        // The animator proxy must receive the original setter.
        ((Func)objc_msgSend)(self.animator, selector, value);
    } else {
        func(self, selector, value);
    }
}
@end

@implementation NSPopover (SwiftUI_SPI)
- (void)setSafeAreaContentSize_swiftui_safe_wrapper:(NSSize)size {
    SEL selector = NSSelectorFromString(@"setSafeAreaContentSize:");
    if ([self respondsToSelector:selector]) {
        ((void (*)(id, SEL, NSSize))objc_msgSend)(self, selector, size);
    } else {
        self.contentSize = size;
    }
}
@end

#endif /* __has_include(<AppKit/AppKit.h>) */
