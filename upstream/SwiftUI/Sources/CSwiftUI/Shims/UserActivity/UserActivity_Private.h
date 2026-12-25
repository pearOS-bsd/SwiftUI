//
//  UserActivity_Private.h
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef UserActivity_Private_h
#define UserActivity_Private_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

@interface NSUserActivity (SwiftUI_SPI)
@property (nonatomic, readonly) BOOL _isUniversalLink;
@end

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* UserActivity_Private_h */
