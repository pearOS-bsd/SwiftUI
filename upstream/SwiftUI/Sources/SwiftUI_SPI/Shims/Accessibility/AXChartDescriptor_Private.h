//
//  AXChartDescriptor_Private.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef AXChartDescriptor_Private_h
#define AXChartDescriptor_Private_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import <Accessibility/Accessibility.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

@interface AXChartDescriptor (SwiftUI_SPI)
- (instancetype)initWithDictionary:(NSDictionary *)dictionary;
- (NSDictionary *)dictionaryRepresentation;
@end

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* AXChartDescriptor_Private_h */
