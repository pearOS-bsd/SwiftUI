//
//  SwiftUI+NSThread.h
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXPORT
BOOL _NSThreadStart(NSThread *thread);

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */
