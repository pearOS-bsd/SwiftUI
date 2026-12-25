//
//  NSStringDrawing_Private.m
//  SwiftUI_SPI

#import "NSStringDrawing_Private.h"

#if SWIFTUI_TARGET_OS_DARWIN

void _NSStringDrawingContextSetBaselineOffset(NSStringDrawingContext *context, CGFloat offset) {
    context.baselineOffset = offset;
}

void _NSStringDrawingContextSetFirstBaselineOffset(NSStringDrawingContext *context, CGFloat offset) {
    context.firstBaselineOffset = offset;
}

#endif
