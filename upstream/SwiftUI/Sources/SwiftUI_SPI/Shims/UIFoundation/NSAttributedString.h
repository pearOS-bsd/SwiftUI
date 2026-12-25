//
//  NSAttributedString.h
//  SwiftUI_SPI

#pragma once

#include "SwiftUIBase.h"

typedef long NSInteger;

// This defines currently supported values for NSUnderlineStyleAttributeName and NSStrikethroughStyleAttributeName. These values are or'ed together to produce an underline style.
// Underlines will be drawn with a solid pattern by default, so NSUnderlineStylePatternSolid does not need to be specified.
typedef SWIFTUI_OPTIONS(NSInteger, NSUnderlineStyle) {
    NSUnderlineStyleNone                                    = 0x00,
    NSUnderlineStyleSingle                                  = 0x01,
    NSUnderlineStyleThick API_AVAILABLE(macos(10.0), ios(7.0), tvos(9.0), watchos(2.0), visionos(1.0))      = 0x02,
    NSUnderlineStyleDouble API_AVAILABLE(macos(10.0), ios(7.0), tvos(9.0), watchos(2.0), visionos(1.0))     = 0x09,

    NSUnderlineStylePatternSolid API_AVAILABLE(macos(10.0), ios(7.0), tvos(9.0), watchos(2.0), visionos(1.0))      = 0x0000,
    NSUnderlineStylePatternDot API_AVAILABLE(macos(10.0), ios(7.0), tvos(9.0), watchos(2.0), visionos(1.0))        = 0x0100,
    NSUnderlineStylePatternDash API_AVAILABLE(macos(10.0), ios(7.0), tvos(9.0), watchos(2.0), visionos(1.0))       = 0x0200,
    NSUnderlineStylePatternDashDot API_AVAILABLE(macos(10.0), ios(7.0), tvos(9.0), watchos(2.0), visionos(1.0))    = 0x0300,
    NSUnderlineStylePatternDashDotDot API_AVAILABLE(macos(10.0), ios(7.0), tvos(9.0), watchos(2.0), visionos(1.0)) = 0x0400,

    NSUnderlineStyleByWord API_AVAILABLE(macos(10.0), ios(7.0), tvos(9.0), watchos(2.0), visionos(1.0))            = 0x8000
} API_AVAILABLE(macos(10.0), ios(6.0), tvos(9.0), watchos(2.0), visionos(1.0));

#if !SWIFTUI_TARGET_OS_DARWIN

typedef unsigned long NSUInteger;

// Support for Markdown:

// Presentation intents correspond to the Markdown constructs applied to a certain range.
// The system may supply a default presentation for these intents in certain contexts.

// Inline presentation intents.
// For use with NSInlinePresentationAttributeName.
typedef SWIFTUI_OPTIONS(NSUInteger, NSInlinePresentationIntent) {
    NSInlinePresentationIntentEmphasized                   = 1 << 0,
    NSInlinePresentationIntentStronglyEmphasized           = 1 << 1,
    NSInlinePresentationIntentCode                         = 1 << 2,
    NSInlinePresentationIntentStrikethrough                = 1 << 5,
    NSInlinePresentationIntentSoftBreak                    = 1 << 6,
    NSInlinePresentationIntentLineBreak                    = 1 << 7,
    NSInlinePresentationIntentInlineHTML                   = 1 << 8,
    NSInlinePresentationIntentBlockHTML                    = 1 << 9
} API_AVAILABLE(macos(12.0), ios(15.0), watchos(8.0), tvos(15.0)) SWIFTUI_SWIFT_NAME(InlinePresentationIntent);

#endif

#if SWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

@interface NSAttributedString (SwiftUI_SPI)
- (instancetype)initSwiftUIAttributedStringWithFormat:(NSAttributedString *)format options:(NSAttributedStringFormattingOptions)options locale:(NSLocale * _Nullable)locale arguments:(va_list)arguments;
- (NSAttributedString *)_ui_attributedSubstringFromRange_swiftui_safe_wrapper:(NSRange)range scaledByScaleFactor:(CGFloat)factor SWIFTUI_SWIFT_NAME(_ui_attributedSubstring(from:scaledBy:));
@end

@interface NSMutableAttributedString (SwiftUI_SPI)
@property(readonly, assign, nonatomic) BOOL isEmptyOrTerminatedByParagraphSeparator_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(isEmptyOrTerminatedByParagraphSeparator);
@end

@interface NSCharacterSet (SwiftUI_SPI)
@property(class, readonly, nonatomic) NSCharacterSet *ic_emojiCharacterSet;
@end

SWIFTUI_ASSUME_NONNULL_END

#endif
