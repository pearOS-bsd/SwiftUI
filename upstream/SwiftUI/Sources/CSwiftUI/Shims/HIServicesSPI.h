//
//  HIServicesSPI.h
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef HIServicesSPI_h
#define HIServicesSPI_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_OSX

typedef CF_ENUM(int32_t, AXClientType) {
    kAXClientTypeNoActiveRequestFound = 0,
    kAXClientTypeUnknown,
    kAXClientTypeRaft,
    kAXClientTypeXCUITest,
    kAXClientTypeXCTest,
    kAXClientTypeScripter2,
    kAXClientTypeSystemEvents,
    kAXClientTypeVoiceOver,
    kAXClientTypeAssistiveControl,
    kAXClientTypeFullKeyboardAccess,
    kAXClientTypeDictation,
};

SWIFTUI_EXTERN_C_BEGIN

AXClientType _AXGetClientForCurrentRequestUntrusted(void);
void _AXSetClientIdentificationOverride(AXClientType clientType);

SWIFTUI_EXPORT
bool AXIsClientMakingRequest(void);

SWIFTUI_EXPORT
void AXOverrideIsClientMakingRequest(bool value);

SWIFTUI_EXTERN_C_END

#endif /* SWIFTUI_TARGET_OS_OSX */

#endif /* HIServicesSPI_h */
