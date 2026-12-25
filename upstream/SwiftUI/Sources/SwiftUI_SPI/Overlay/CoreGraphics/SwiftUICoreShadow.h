//
//  SwiftUICoreShadow.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef SwiftUICoreShadow_h
#define SwiftUICoreShadow_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#include <CoreGraphics/CoreGraphics.h>
#include "SwiftUICoreSystem.h"

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXPORT
CGSize SwiftUICoreShadowGetOffset(id shadow) SWIFTUI_SWIFT_NAME(CoreShadowGetOffset(_:));

SWIFTUI_EXPORT
CGFloat SwiftUICoreShadowGetBlurRadius(id shadow) SWIFTUI_SWIFT_NAME(CoreShadowGetBlurRadius(_:));

SWIFTUI_EXPORT
id _Nullable SwiftUICoreShadowGetPlatformColor(id shadow) SWIFTUI_SWIFT_NAME(CoreShadowGetPlatformColor(_:));

SWIFTUI_EXPORT
Class _Nullable SwiftUICoreShadowClass(void) SWIFTUI_SWIFT_NAME(CoreShadowClass());

SWIFTUI_EXPORT
id _Nullable SwiftUICoreMakeNSShadow(
    id color,
    CGFloat offsetX,
    CGFloat offsetY,
    CGFloat blurRadius
) SWIFTUI_SWIFT_NAME(CoreMakeNSShadow(color:offsetX:offsetY:blurRadius:));

SWIFTUI_EXPORT
id _Nullable SwiftUICoreMakeNSShadowWithCustomStyleIndex(
    SwiftUICoreSystem system,
    CGFloat index
) SWIFTUI_SWIFT_NAME(CoreMakeNSShadowWithCustomStyleIndex(system:index:));

SWIFTUI_ASSUME_NONNULL_END

#endif

#endif /* SwiftUICoreShadow_h */
