//
//  DateFormattingContext.m
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#include "DateFormattingContext.h"

#if SWIFTUI_TARGET_OS_DARWIN

@implementation SwiftUIDateFormattingContext

- (instancetype)initWithReferenceDate:(NSDate * _Nullable)referenceDate
                    isLuminanceReduced:(BOOL)isLuminanceReduced {
    self = [super init];
    if (self) {
        _referenceDate = referenceDate;
        _isLuminanceReduced = isLuminanceReduced;
    }
    return self;
}

- (instancetype)init {
    return [self initWithReferenceDate:nil isLuminanceReduced:NO];
}

@end

#endif /* SWIFTUI_TARGET_OS_DARWIN */
