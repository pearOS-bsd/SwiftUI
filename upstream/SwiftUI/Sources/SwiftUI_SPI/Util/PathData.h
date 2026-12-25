//
//  PathData.h
//  SwiftUI_SPI

#ifndef PathData_h
#define PathData_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#include <CoreGraphics/CoreGraphics.h>
#include <OpenRenderBoxShims/OpenRenderBoxShims.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_IMPLICIT_BRIDGING_ENABLED

typedef union PathData {
    CGPathRef _Nullable cgPath;
    ORBPath rbPath;
    uint8_t buffer[0x60];
} PathData;

static inline PathData PathDataMakeEmpty(void) SWIFTUI_SWIFT_NAME(PathData.init());

static inline PathData PathDataMakeEmpty(void) {
    PathData data = {.buffer = {0}};
    return data;
}

SWIFTUI_ASSUME_NONNULL_END

SWIFTUI_IMPLICIT_BRIDGING_DISABLED

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* PathData_h */
