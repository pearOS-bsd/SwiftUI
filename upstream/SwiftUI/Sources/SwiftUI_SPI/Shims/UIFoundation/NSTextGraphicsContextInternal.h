//
//  NSTextGraphicsContextInternal.h
//  SwiftUI_SPI
//
//  Audited for 6.0.87
//  Status: Complete

#ifndef NSTextGraphicsContextInternal_h
#define NSTextGraphicsContextInternal_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#include "NSTextGraphicsContext.h"

@protocol NSTextGraphicsContextInternal <NSTextGraphicsContext>
@required
-(void)saveGraphicsState;
-(void)restoreGraphicsState;
@optional
- (void)becomeCurrentGraphicsContextDuringBlock:(void (^)(void))block;
@end

#endif

#endif /* NSTextGraphicsContextInternal_h */


