//
//  AXChartDescriptor.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef AXChartDescriptor_h
#define AXChartDescriptor_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>

SWIFTUI_EXTERN_C_BEGIN
SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXPORT
id _Nullable _AXSwiftUIUnarchiveChartDescriptor(NSData *data);

SWIFTUI_ASSUME_NONNULL_END
SWIFTUI_EXTERN_C_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* AXChartDescriptor_h */
