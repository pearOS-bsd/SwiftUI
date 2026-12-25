//
//  ProtocolDescriptor.c
//  CSwiftUI
//
//  Audit for 6.5.4
//  Status: Complete

#include "ProtocolDescriptor.h"

SWIFTUI_EXPORT
const void *$s7SwiftUI5SceneMp;

SWIFTUI_EXPORT
const void *$s7SwiftUI8CommandsMp;

SWIFTUI_EXPORT
const void *$s7SwiftUI14ToolbarContentMp;

SWIFTUI_EXPORT
const void *$s7SwiftUI15PreviewProviderMp;

const void *_sceneProtocolDescriptor(void) {
    return &$s7SwiftUI5SceneMp;
}

const void *_commandsProtocolDescriptor(void) {
    return &$s7SwiftUI8CommandsMp;
}

const void *_toolbarContentProtocolDescriptor(void) {
    return &$s7SwiftUI14ToolbarContentMp;
}

const void *_previewProviderProtocolDescriptor(void) {
    return &$s7SwiftUI15PreviewProviderMp;
}

#if SWIFTUI_OPENCOMBINE
SWIFTUI_EXPORT
const void *$s11OpenCombine16ObservableObjectMp;

const void *_observableObjectProtocolDescriptor(void) {
    return &$s11OpenCombine16ObservableObjectMp;
}

#else
SWIFTUI_EXPORT
const void *$s7Combine16ObservableObjectMp;

const void *_observableObjectProtocolDescriptor(void) {
    return &$s7Combine16ObservableObjectMp;
}
#endif
