//
//  SwiftUICoreTextGraphicsContextProvider.h
//  SwiftUI_SPI
//
//  Audited for 6.0.87
//  Status: Complete

#ifndef SwiftUICoreTextGraphicsContextProvider_h
#define SwiftUICoreTextGraphicsContextProvider_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

@import UIFoundation_Private;

void InitializeCoreTextGraphicsContextProvider(void);

SWIFTUI_SWIFT_NAME(CoreTextGraphicsContextProvider)
@interface SwiftUICoreTextGraphicsContextProvider : NSObject<NSTextGraphicsContextProvider, NSTextGraphicsContext>

@property (readonly) CGContextRef CGContext;
@property (readonly, getter=isFlipped) BOOL flipped;
@property (readonly, getter=isDrawingToScreen) BOOL drawingToScreen;

+ (instancetype)sharedProvider;
+ (id<NSTextGraphicsContext>)graphicsContextForApplicationFrameworkContext:(id)context;
+ (Class)colorClassForApplicationFrameworkContext:(id)context;

- (BOOL)isFlipped;
- (BOOL)isDrawingToScreen;
- (CGContextRef)CGContext;
- (void)saveGraphicsState;
- (void)restoreGraphicsState;
- (void)becomeCurrentGraphicsContextDuringBlock:(void (^)(void))block;

@end

#endif

#endif /* SwiftUICoreTextGraphicsContextProvider_h */
