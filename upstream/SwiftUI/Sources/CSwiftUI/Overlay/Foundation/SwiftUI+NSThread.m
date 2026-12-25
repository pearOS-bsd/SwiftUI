//
//  SwiftUI+NSThread.h
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#include "SwiftUI+NSThread.h"

#if SWIFTUI_TARGET_OS_DARWIN

@interface NSThread (CSwiftUI_NSThread)
- (BOOL)startAndReturnError:(NSError **)error;
@end

BOOL _NSThreadStart(NSThread *thread) {
    if ([thread respondsToSelector:@selector(startAndReturnError:)]) {
        return [thread startAndReturnError:nil];
    } else {
        [thread start];
        return YES;
    }
}

#endif /* SWIFTUI_TARGET_OS_DARWIN */
