//
//  SwiftUICorePlatformImage.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef SwiftUICorePlatformImage_h
#define SwiftUICorePlatformImage_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#include <CoreGraphics/CoreGraphics.h>
#include "SwiftUICoreSystem.h"

SWIFTUI_IMPLICIT_BRIDGING_ENABLED

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXPORT
NSObject* _SwiftUICorePlatformImageMakeKitImage(SwiftUICoreSystem system, CGImageRef cgImage, CGFloat scale, uint8_t orientation) SWIFTUI_SWIFT_NAME(_CorePlatformImageMakeKitImage(system:cgImage:scale:orientation:));

SWIFTUI_EXPORT
BOOL _SwiftUICorePlatformImageIsTemplate(SwiftUICoreSystem system, id kitImage) SWIFTUI_SWIFT_NAME(_CorePlatformImageIsTemplate(system:kitImage:));

SWIFTUI_EXPORT
CGImageRef _Nullable _SwiftUICorePlatformImageGetCGImage(SwiftUICoreSystem system, id kitImage) SWIFTUI_SWIFT_NAME(_CorePlatformImageGetCGImage(system:kitImage:));

SWIFTUI_EXPORT
CGSize _SwiftUICorePlatformImageGetSize(SwiftUICoreSystem system, id kitImage) SWIFTUI_SWIFT_NAME(_CorePlatformImageGetSize(system:kitImage:));

SWIFTUI_EXPORT
CGFloat _SwiftUICorePlatformImageGetScale(SwiftUICoreSystem system, id kitImage) SWIFTUI_SWIFT_NAME(_CorePlatformImageGetScale(system:kitImage:));

SWIFTUI_EXPORT
uint8_t _SwiftUICorePlatformImageGetImageOrientation(SwiftUICoreSystem system, id kitImage) SWIFTUI_SWIFT_NAME(_CorePlatformImageGetImageOrientation(system:kitImage:));

SWIFTUI_EXPORT
CGFloat _SwiftUICorePlatformImageGetBaselineOffsetFromBottom(SwiftUICoreSystem system, id kitImage) SWIFTUI_SWIFT_NAME(_CorePlatformImageGetBaselineOffsetFromBottom(system:kitImage:));

SWIFTUI_EXPORT
CGRect _SwiftUICorePlatformImageGetAlignmentRect(SwiftUICoreSystem system, id kitImage) SWIFTUI_SWIFT_NAME(_CorePlatformImageGetAlignmentRect(system:kitImage:));

SWIFTUI_EXPORT
void _SwiftUICorePlatformImageSetAlignmentRect(SwiftUICoreSystem system, id kitImage, CGRect rect) SWIFTUI_SWIFT_NAME(_CorePlatformImageSetAlignmentRect(system:kitImage:_:));

SWIFTUI_ASSUME_NONNULL_END

SWIFTUI_IMPLICIT_BRIDGING_DISABLED

#endif

#endif /* SwiftUICorePlatformImage_h */
