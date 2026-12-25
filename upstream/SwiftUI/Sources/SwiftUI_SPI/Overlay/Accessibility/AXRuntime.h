//
//  AXRuntime.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef AXRuntime_h
#define AXRuntime_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>

SWIFTUI_EXTERN_C_BEGIN
SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXPORT
void *AXRuntimeLibrary(void);

SWIFTUI_EXPORT
NSString *AXSwiftUIInteractionLocationDescriptorDefaultName(void);

SWIFTUI_EXPORT
NSString *AXSwiftUIMoveToElementNotificationKeyElement(void);

SWIFTUI_EXPORT
NSString *AXSwiftUIPerformElementUpdateImmediatelyToken(void);

SWIFTUI_ASSUME_NONNULL_END
SWIFTUI_EXTERN_C_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* AXRuntime_h */
