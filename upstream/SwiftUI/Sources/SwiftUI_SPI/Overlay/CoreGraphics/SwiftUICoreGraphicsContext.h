//
//  SwiftUICoreGraphicsContext.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef SwiftUICoreGraphicsContext_h
#define SwiftUICoreGraphicsContext_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#include <CoreGraphics/CoreGraphics.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXTERN_C_BEGIN

SWIFTUI_EXPORT
void _CGContextSetShapeDistance(CGContextRef ctx, CGFloat distance);

SWIFTUI_EXTERN_C_END

SWIFTUI_SWIFT_NAME(CoreGraphicsContext)
@interface SwiftUICoreGraphicsContext : NSObject

@property (class, nonatomic, readonly, nullable) SwiftUICoreGraphicsContext *current;
@property (nonatomic, readonly) CGContextRef CGContext;

- (instancetype)initWithCGContext:(CGContextRef)ctx;
- (void)push;
- (void)pop;

@end

SWIFTUI_ASSUME_NONNULL_END

#endif

#endif /* SwiftUICoreGraphicsContext_h */
