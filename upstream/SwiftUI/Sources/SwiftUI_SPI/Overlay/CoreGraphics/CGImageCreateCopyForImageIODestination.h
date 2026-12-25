//
//  CGImageCreateCopyForImageIODestination.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef CGImageCreateCopyForImageIODestination_h
#define CGImageCreateCopyForImageIODestination_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#include <CoreGraphics/CoreGraphics.h>

SWIFTUI_ASSUME_NONNULL_BEGIN
SWIFTUI_EXTERN_C_BEGIN
SWIFTUI_IMPLICIT_BRIDGING_ENABLED

SWIFTUI_EXPORT
CGImageRef _Nullable _CGImageCreateCopyForImageIODestination(CGImageRef image) CF_RETURNS_RETAINED;

SWIFTUI_IMPLICIT_BRIDGING_DISABLED
SWIFTUI_EXTERN_C_END
SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* CGImageCreateCopyForImageIODestination_h */
