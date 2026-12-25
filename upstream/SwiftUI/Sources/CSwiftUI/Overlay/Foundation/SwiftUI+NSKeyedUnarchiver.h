//
//  SwiftUI+NSKeyedUnarchiver.h
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef SwiftUI_NSKeyedUnarchiver_h
#define SwiftUI_NSKeyedUnarchiver_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

@interface NSKeyedUnarchiver (SwiftUI)
// Preserve nil results when no NSError is reported.
+ (NSObject * _Nullable)swiftui_unarchiveTopLevelLNActionWithData:(NSData *)data
                                                             error:(NSError * _Nullable * _Nullable)error
    __attribute__((swift_error(nonnull_error)))
    NS_SWIFT_NAME(swiftui_unarchiveTopLevelLNAction(with:));
@end

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* SwiftUI_NSKeyedUnarchiver_h */
