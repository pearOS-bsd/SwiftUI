//
//  CGBitmapContextCreate.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef CGBitmapContextCreate_h
#define CGBitmapContextCreate_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#include <CoreGraphics/CoreGraphics.h>

SWIFTUI_ASSUME_NONNULL_BEGIN
SWIFTUI_EXTERN_C_BEGIN
SWIFTUI_IMPLICIT_BRIDGING_ENABLED

/// Convenience wrapper around CGBitmapContextCreate with fixed defaults:
/// data = NULL, bitsPerComponent = 8, bytesPerRow = 0
SWIFTUI_EXPORT
CGContextRef _Nullable _CGBitmapContextCreate(
    size_t width,
    size_t height,
    CGColorSpaceRef _Nullable space,
    uint32_t bitmapInfo
);

SWIFTUI_IMPLICIT_BRIDGING_DISABLED
SWIFTUI_EXTERN_C_END
SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* CGBitmapContextCreate_h */
