//
//  CoreFoundation_Private.c
//  SwiftUI_SPI

#include "CoreFoundation_Private.h"
#include "Shims/dyld/dyld_Private.h"

bool _SwiftUICFMZEnabled(void);

#if !SWIFTUI_TARGET_OS_DARWIN
bool _CFMZEnabled(void) {
    return _SwiftUICFMZEnabled();
}
#endif

bool _SwiftUICFMZEnabled(void) {
    #if SWIFTUI_TARGET_OS_OSX || SWIFTUI_TARGET_OS_MACCATALYST
    return dyld_get_active_platform() == DYLD_PLATFORM_MACCATALYST || dyld_get_active_platform() == DYLD_PLATFORM_IOS;
    #else
    return false;
    #endif
}
