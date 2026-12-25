//
//  ImageIO_Private.h
//  SwiftUI_SPI

#pragma once

#include "SwiftUIBase.h"

#if __has_include(<ImageIO/ImageIO.h>)
#include <ImageIO/ImageIO.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXPORT
CFDataRef _Nullable CGImageCopySourceData(CGImageRef image) CF_RETURNS_RETAINED;

SWIFTUI_EXPORT
CGImageRef _Nullable CGImageCreateByMatchingToColorSpace(
    CGImageRef image,
    CGColorSpaceRef colorSpace
) CF_RETURNS_RETAINED;

SWIFTUI_EXPORT
const CFStringRef kCGImageSourceFailForDataNotMatchingHint;

SWIFTUI_ASSUME_NONNULL_END

#endif /* ImageIO.h */
