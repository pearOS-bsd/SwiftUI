//
//  SwiftUI+NSObject.h
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef SwiftUI_NSObject_h
#define SwiftUI_NSObject_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

@interface NSObject (SwiftUI)
+ (BOOL)_isFromSwiftUI;
- (void)_performSelector:(SEL)selector withObject:(nullable id)object;
@end

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* SwiftUI_NSObject_h */
