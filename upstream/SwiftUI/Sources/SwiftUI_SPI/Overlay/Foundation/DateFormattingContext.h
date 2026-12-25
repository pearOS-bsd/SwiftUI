//
//  DateFormattingContext.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#pragma once

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

NS_SWIFT_NAME(DateFormattingContext)
@interface SwiftUIDateFormattingContext : NSObject {
@private
    BOOL _isLuminanceReduced;
    NSDate *_referenceDate;
}

- (instancetype)initWithReferenceDate:(nullable NSDate *)referenceDate
                    isLuminanceReduced:(BOOL)isLuminanceReduced
    NS_DESIGNATED_INITIALIZER
    NS_SWIFT_NAME(init(referenceDate:isLuminanceReduced:));

@property (nonatomic, readonly, nullable) NSDate *referenceDate;
@property (nonatomic, readonly) BOOL isLuminanceReduced;

@end

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */
