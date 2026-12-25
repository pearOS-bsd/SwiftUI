//
//  CTCompositionLanguage.h
//  SwiftUI_SPI

#pragma once

#include "SwiftUIBase.h"

#if __has_include(<CoreText/CoreText.h>)
#import <CoreText/CoreText.h>
#endif

typedef SWIFTUI_ENUM(uint8_t, CTCompositionLanguage) {
    kCTCompositionLanguageUnset,
    kCTCompositionLanguageNone,
    kCTCompositionLanguageJapanese,
    kCTCompositionLanguageSimplifiedChinese,
    kCTCompositionLanguageTraditionalChinese,
};

SWIFTUI_EXTERN_C_BEGIN

#if __has_include(<CoreText/CoreText.h>)

CTCompositionLanguage CTParagraphStyleGetCompositionLanguageForLanguage(CFStringRef language);

#else

static inline CTCompositionLanguage CTParagraphStyleGetCompositionLanguageForLanguage(CFStringRef language) {
    return kCTCompositionLanguageUnset;
}

#endif

SWIFTUI_EXTERN_C_END
