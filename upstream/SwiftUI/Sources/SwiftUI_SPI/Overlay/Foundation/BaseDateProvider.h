//
//  BaseDateProvider.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#pragma once

#include "DateFormattingContext.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, SwiftUIBaseDateProviderUpdateType) {
    SwiftUIBaseDateProviderUpdateTypeInterval = 0,
    SwiftUIBaseDateProviderUpdateTypeWallClock = 1,
    SwiftUIBaseDateProviderUpdateTypeTimer = 2,
    SwiftUIBaseDateProviderUpdateTypeTimerIntervalCountdown = 3,
    SwiftUIBaseDateProviderUpdateTypeTimerIntervalCountup = 4,
} NS_SWIFT_NAME(BaseDateProvider.UpdateType);

NS_SWIFT_NAME(BaseDateProvider)
@interface SwiftUIBaseDateProvider : NSObject {
@private
    NSCalendar *_calendar;
    NSLocale *_locale;
    NSTimeZone *_timeZone;
}

- (instancetype)initWithCalendar:(NSCalendar *)calendar
                           locale:(NSLocale *)locale
                         timeZone:(nullable NSTimeZone *)timeZone NS_DESIGNATED_INITIALIZER;

@property (nonatomic, strong) NSCalendar *calendar;
@property (nonatomic, strong) NSLocale *locale;
@property (nonatomic, strong, nullable) NSTimeZone *timeZone;

@property (nonatomic, readonly) SwiftUIBaseDateProviderUpdateType updateType;
@property (nonatomic, readonly) NSCalendarUnit updateWallClockAlignment;
@property (nonatomic, readonly, nullable) NSDateInterval *timerInterval;
@property (nonatomic, readonly, nullable) NSDate *timerEndDate;

- (nullable NSNumber *)updateInterval;

- (nullable NSString *)formattedString;
- (nullable NSString *)formattedStringInContext:(SwiftUIDateFormattingContext *)context;

@end

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */
