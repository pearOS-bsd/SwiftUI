//
//  SwiftUICoreTextGraphicsContextProvider.m
//  SwiftUI_SPI
//
//  Audited for 6.0.87
//  Status: Complete

#include "SwiftUICoreTextGraphicsContextProvider.h"

#if SWIFTUI_TARGET_OS_DARWIN

#include "SwiftUICoreColor.h"
#include "SwiftUICoreGraphicsContext.h"

void InitializeCoreTextGraphicsContextProvider(void) {
    (void)SwiftUICoreTextGraphicsContextProvider.sharedProvider;
}

@implementation SwiftUICoreTextGraphicsContextProvider

+ (instancetype)sharedProvider {
    static SwiftUICoreTextGraphicsContextProvider *sharedPvdr = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        sharedPvdr = [[SwiftUICoreTextGraphicsContextProvider alloc] init];
        [NSTextGraphicsContextProvider setTextGraphicsContextProviderClass:SwiftUICoreTextGraphicsContextProvider.class];
    });
    return sharedPvdr;
}

+ (id<NSTextGraphicsContext>)graphicsContextForApplicationFrameworkContext:(id)context {
    return SwiftUICoreTextGraphicsContextProvider.sharedProvider;
}

+ (Class)colorClassForApplicationFrameworkContext:(id)context {
    return SwiftUICoreColor.class;
}

- (BOOL)isFlipped {
    return YES;
}

- (BOOL)isDrawingToScreen {
    return YES;
}

- (CGContextRef)CGContext {
    return SwiftUICoreGraphicsContext.current.CGContext;
}

- (void)saveGraphicsState {
    CGContextRef context = SwiftUICoreGraphicsContext.current.CGContext;
    if (context) {
        CGContextSaveGState(context);
    }
}

- (void)restoreGraphicsState {
    CGContextRef context = SwiftUICoreGraphicsContext.current.CGContext;
    if (context) {
        CGContextRestoreGState(context);
    }
}

- (void)becomeCurrentGraphicsContextDuringBlock:(void (^)(void))block {
    block();
}

@end

#endif
