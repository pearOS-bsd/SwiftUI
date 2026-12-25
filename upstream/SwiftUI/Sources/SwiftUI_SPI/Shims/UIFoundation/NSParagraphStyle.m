//
//  NSParagraphStyle.m
//  SwiftUI_SPI


#include "NSParagraphStyle.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import "../SwiftUIShims.h"
#import <objc/runtime.h>

@implementation NSParagraphStyle (SwiftUI_SPI)

- (NSCompositionLanguage)compositionLanguage_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(NSCompositionLanguage, @"compositionLanguage", NSCompositionLanguageUnset);
    return func(self, selector);
}

- (BOOL)fullyJustified_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"isFullyJustified", NO);
    return func(self, selector);
}

- (NSTextHorizontalAlignment)horizontalAlignment_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(NSTextHorizontalAlignment, @"horizontalAlignment", NSTextHorizontalAlignmentNatural);
    return func(self, selector);
}

- (BOOL)spansAllLines_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"spansAllLines", NO);
    return func(self, selector);
}

- (NSLineBreakMode)secondaryLineBreakMode_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(NSLineBreakMode, @"secondaryLineBreakMode", NSLineBreakByWordWrapping);
    return func(self, selector);
}

@end

@implementation NSMutableParagraphStyle (SwiftUI_SPI)

- (void)setCompositionLanguage_swiftui_safe_wrapper:(NSCompositionLanguage)compositionLanguage {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"setCompositionLanguage:", , NSCompositionLanguage);
    func(self, selector, compositionLanguage);
}

- (void)setFullyJustified_swiftui_safe_wrapper:(BOOL)fullyJustified {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"setFullyJustified:", , BOOL);
    func(self, selector, fullyJustified);
}

- (void)setHorizontalAlignment_swiftui_safe_wrapper:(NSTextHorizontalAlignment)horizontalAlignment {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"setHorizontalAlignment:", , NSTextHorizontalAlignment);
    func(self, selector, horizontalAlignment);
}

- (void)setSpansAllLines_swiftui_safe_wrapper:(BOOL)spansAllLines {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"setSpansAllLines:", , BOOL);
    func(self, selector, spansAllLines);
}

- (void)setSecondaryLineBreakMode_swiftui_safe_wrapper:(NSLineBreakMode)secondaryLineBreakMode {
    SWIFTUI_SAFE_WRAPPER_IMP(void, @"setSecondaryLineBreakMode:", , NSLineBreakMode);
    func(self, selector, secondaryLineBreakMode);
}

@end

#endif
