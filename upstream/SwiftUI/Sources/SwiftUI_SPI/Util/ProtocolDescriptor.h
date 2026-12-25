//
//  ProtocolDescriptor_h
//  SwiftUI_SPI
//
//  Audit for 6.5.4
//  Status: Complete

#ifndef ProtocolDescriptor_h
#define ProtocolDescriptor_h

#include "SwiftUIBase.h"

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXPORT
const void *_SwiftUI_viewProtocolDescriptor(void) SWIFTUI_SWIFT_NAME(_viewProtocolDescriptor());

SWIFTUI_EXPORT
const void *_SwiftUI_viewModifierProtocolDescriptor(void) SWIFTUI_SWIFT_NAME(_viewModifierProtocolDescriptor());

SWIFTUI_EXPORT
const void *_SwiftUI_gestureProtocolDescriptor(void) SWIFTUI_SWIFT_NAME(_gestureProtocolDescriptor());

SWIFTUI_EXPORT
const void *_SwiftUI_gestureModifierProtocolDescriptor(void) SWIFTUI_SWIFT_NAME(_gestureModifierProtocolDescriptor());

SWIFTUI_EXPORT
const void *_SwiftUI_defaultStyleModifierProtocolDescriptor(void) SWIFTUI_SWIFT_NAME(_defaultStyleModifierProtocolDescriptor());

SWIFTUI_EXPORT
const void *_SwiftUI_styleOverrideModifierProtocolDescriptor(void) SWIFTUI_SWIFT_NAME(_styleOverrideModifierProtocolDescriptor());

SWIFTUI_EXPORT
const void *_SwiftUI_styleWriterOverrideModifierProtocolDescriptor(void) SWIFTUI_SWIFT_NAME(_styleWriterOverrideModifierProtocolDescriptor());

SWIFTUI_EXPORT
const void *_SwiftUI_styleContextProtocolDescriptor(void) SWIFTUI_SWIFT_NAME(_styleContextProtocolDescriptor());

SWIFTUI_ASSUME_NONNULL_END

#endif /* ProtocolDescriptor_h */
