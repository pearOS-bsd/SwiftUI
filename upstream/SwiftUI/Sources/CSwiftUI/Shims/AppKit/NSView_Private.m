#import "NSView_Private.h"
#import "Shims/SwiftUIShims.h"

#if __has_include(<AppKit/AppKit.h>)

#import <objc/runtime.h>

@implementation NSView (SwiftUI_SPI)

- (BOOL)ignoreHitTest_swiftui_safe_wrapper {
	SWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"ignoreHitTest", NO);
	return func(self, selector);
}

- (void)setIgnoreHitTest_swiftui_safe_wrapper:(BOOL)ignoreHitTest {
	SWIFTUI_SAFE_WRAPPER_IMP(void, @"setIgnoreHitTest:", , BOOL);
	func(self, selector, ignoreHitTest);
}

@end

#endif /* __has_include(<AppKit/AppKit.h>) */
