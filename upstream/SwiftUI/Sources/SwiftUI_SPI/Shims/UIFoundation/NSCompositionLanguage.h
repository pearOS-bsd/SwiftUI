//
//  NSCompositionLanguage.h
//  SwiftUI_SPI

#pragma once

#import "SwiftUIBase.h"

SWIFTUI_ASSUME_NONNULL_BEGIN

typedef SWIFTUI_ENUM(uint8_t, NSCompositionLanguage)
{
    NSCompositionLanguageUnset,
    NSCompositionLanguageNone,
    NSCompositionLanguageJapanese,
    NSCompositionLanguageSimplifiedChinese,
    NSCompositionLanguageTraditionalChinese,
};

SWIFTUI_ASSUME_NONNULL_END
