//
//  SwiftUI+NSView.m
//  CSwiftUI
//
//  Audited for 6.0.87
//  Status: WIP

#import "SwiftUI+NSView.h"

#if SWIFTUI_TARGET_OS_OSX

void _SetLayerViewDelegate(CALayer *layer, id view) {
    layer.delegate = view;
}

#endif
