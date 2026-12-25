//
//  SwiftUICoreSystem.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef SwiftUICoreSystem_h
#define SwiftUICoreSystem_h

#include "SwiftUIBase.h"

typedef SWIFTUI_ENUM(uint8_t, SwiftUICoreSystem) {
    /// UIKit based system (iOS, visionOS, Mac Catalyst)
    SwiftUICoreSystemUIKit,

    /// AppKit based system (macOS)
    SwiftUICoreSystemAppKit,

    /// Placeholder for unsupported platforms (eg. Linux)
    SwiftUICoreSystemUnknown,
} SWIFTUI_SWIFT_NAME(CoreSystem);

#endif /* SwiftUICoreSystem_h */
