//
//  NSAttributedString.m
//  SwiftUI_SPI

#include "NSAttributedString.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import "../SwiftUIShims.h"
#import <objc/runtime.h>
#import <Foundation/Foundation.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

@implementation NSAttributedString (SwiftUI_SPI)

- (instancetype)initSwiftUIAttributedStringWithFormat:(NSAttributedString *)format
                                                  options:(NSAttributedStringFormattingOptions)options
                                                   locale:(NSLocale * _Nullable)locale
                                                arguments:(va_list)arguments {
    return [self initWithFormat:format options:options locale:locale arguments:arguments];
}

- (NSAttributedString *)_ui_attributedSubstringFromRange_swiftui_safe_wrapper:(NSRange)range scaledByScaleFactor:(CGFloat)factor {
    SWIFTUI_SAFE_WRAPPER_IMP(NSAttributedString *, @"_ui_attributedSubstringFromRange:scaledByScaleFactor:", nil, NSRange, CGFloat);
    return func(self, selector, range, factor);
}

@end

@implementation NSMutableAttributedString (SwiftUI_SPI)

- (BOOL)isEmptyOrTerminatedByParagraphSeparator_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"isEmptyOrTerminatedByParagraphSeparator", false);
    return func(self, selector);
}

@end

SWIFTUI_ASSUME_NONNULL_END

#endif
