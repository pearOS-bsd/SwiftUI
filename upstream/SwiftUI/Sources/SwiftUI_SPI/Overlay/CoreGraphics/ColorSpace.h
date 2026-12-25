//
//  ColorSpace.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef ColorSpace_h
#define ColorSpace_h

#include "SwiftUIBase.h"

#if __has_include(<CoreGraphics/CGColorSpace.h>)

#include <CoreGraphics/CGColorSpace.h>

SWIFTUI_EXTERN_C_BEGIN
SWIFTUI_IMPLICIT_BRIDGING_ENABLED

SWIFTUI_EXPORT
CGColorSpaceRef _Nullable _CGColorSpaceGetPerceptual(void);

SWIFTUI_IMPLICIT_BRIDGING_DISABLED
SWIFTUI_EXTERN_C_END

#endif /* CoreGraphics/CGColorSpace.h */

#endif /* ColorSpace_h */
