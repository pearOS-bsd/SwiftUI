//
//  ProtocolDescriptor.c
//  SwiftUI_SPI
//
//  Audit for 6.5.4
//  Status: Complete

#include "ProtocolDescriptor.h"

void _SwiftUI_callVisitViewType(void *visitor_value,
                                    const void *view_type,
                                    const void *view_type2,
                                    const void *view_pwt);

SWIFTUI_EXPORT
const void *$s7SwiftUI4ViewMp;

const void *_SwiftUI_viewProtocolDescriptor(void) {
    return &$s7SwiftUI4ViewMp;
}

SWIFTUI_EXPORT
const void *$s7SwiftUI12ViewModifierMp;

const void *_SwiftUI_viewModifierProtocolDescriptor(void) {
    return &$s7SwiftUI12ViewModifierMp;
}

SWIFTUI_EXPORT
const void *$s7SwiftUI7GestureMp;

const void *_SwiftUI_gestureProtocolDescriptor(void) {
    return &$s7SwiftUI7GestureMp;
}

SWIFTUI_EXPORT
const void *$s7SwiftUI15GestureModifierMp;

const void *_SwiftUI_gestureModifierProtocolDescriptor(void) {
    return &$s7SwiftUI15GestureModifierMp;
}

SWIFTUI_EXPORT
const void *$s7SwiftUI20DefaultStyleModifierMp;

const void *_SwiftUI_defaultStyleModifierProtocolDescriptor(void) {
    return &$s7SwiftUI20DefaultStyleModifierMp;
}

SWIFTUI_EXPORT
const void *$s7SwiftUI21StyleOverrideModifierMp;

const void *_SwiftUI_styleOverrideModifierProtocolDescriptor(void) {
    return &$s7SwiftUI21StyleOverrideModifierMp;
}

SWIFTUI_EXPORT
const void *$s7SwiftUI27StyleWriterOverrideModifierMp;

const void *_SwiftUI_styleWriterOverrideModifierProtocolDescriptor(void) {
    return &$s7SwiftUI27StyleWriterOverrideModifierMp;
}

SWIFTUI_EXPORT
const void *$s7SwiftUI12StyleContextMp;

const void *_SwiftUI_styleContextProtocolDescriptor(void) {
    return &$s7SwiftUI12StyleContextMp;
}
