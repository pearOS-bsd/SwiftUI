//
//  SwiftUIViewSystem.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef SwiftUIViewSystem_h
#define SwiftUIViewSystem_h

#include "SwiftUIBase.h"

typedef SWIFTUI_CLOSED_ENUM(uint8_t, SwiftUIViewSystem) {
    SwiftUIViewSystemUIView,
    SwiftUIViewSystemNSView,
    SwiftUIViewSystemCALayer,
} SWIFTUI_SWIFT_NAME(ViewSystem);

#endif /* SwiftUIViewSystem_h */
