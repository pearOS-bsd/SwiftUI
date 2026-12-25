//
//  Localization.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#pragma once

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXPORT
NSString *_LocalizeString(NSBundle *bundle, NSString *key, NSString * _Nullable table, NSLocale * _Nullable locale);

SWIFTUI_EXPORT
NSAttributedString *_LocalizeAttributedString(NSBundle *bundle, NSString *key, NSString * _Nullable table, NSLocale * _Nullable locale);

SWIFTUI_EXPORT
BOOL _isBeginningOfSentence(NSString *string, NSString *substring, NSLocale * _Nullable locale);

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */
