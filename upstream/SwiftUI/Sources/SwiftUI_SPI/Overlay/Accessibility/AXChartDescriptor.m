//
//  AXChartDescriptor.m
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#include "AXChartDescriptor.h"

#if SWIFTUI_TARGET_OS_DARWIN

id _Nullable _AXSwiftUIUnarchiveChartDescriptor(NSData *data) {
    // Preserve support for dictionaries archived without secure coding.
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    return [NSKeyedUnarchiver unarchiveTopLevelObjectWithData:data error:NULL];
#pragma clang diagnostic pop
}

#endif /* SWIFTUI_TARGET_OS_DARWIN */
