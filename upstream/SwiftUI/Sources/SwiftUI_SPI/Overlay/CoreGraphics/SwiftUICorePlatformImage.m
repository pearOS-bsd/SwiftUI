//
//  SwiftUICorePlatformImage.m
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#include "SwiftUICorePlatformImage.h"

#if SWIFTUI_TARGET_OS_DARWIN

#include <Foundation/Foundation.h>
#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
#include <UIKit/UIKit.h>
#endif

#if SWIFTUI_TARGET_OS_OSX
#include <AppKit/AppKit.h>
#endif

// NOTE:
// On macOS, UIKit is not imported. Describe the needed UIImage selectors on a
// local protocol for non-AppKit system paths without adding them to NSObject.
#if SWIFTUI_TARGET_OS_OSX
typedef NS_ENUM(NSInteger, UIImageRenderingMode) {
    UIImageRenderingModeAutomatic,
    UIImageRenderingModeAlwaysOriginal,
    UIImageRenderingModeAlwaysTemplate,
};

@protocol SwiftUICorePlatformUIImage <NSObject>
@property (nonatomic, readonly) UIImageRenderingMode renderingMode;
@property (nonatomic, readonly) CGFloat baselineOffsetFromBottom;
@property (nullable, nonatomic, readonly) CGImageRef CGImage;
@property (nonatomic, readonly) CGFloat scale;
@property (nonatomic, readonly) NSInteger imageOrientation;
- (instancetype)initWithCGImage:(CGImageRef)cgImage scale:(CGFloat)scale orientation:(NSInteger)orientation;
- (id<SwiftUICorePlatformUIImage>)imageWithRenderingMode:(UIImageRenderingMode)renderingMode;
- (id<SwiftUICorePlatformUIImage>)imageWithBaselineOffsetFromBottom:(CGFloat)offset;
@end
#endif

Class _Nullable _SwiftUICorePlatformImageClass(SwiftUICoreSystem system) {
    static BOOL isValid;
    static Class imageClass;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        #if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
        Class class = NSClassFromString(@"UIImage");
        #elif SWIFTUI_TARGET_OS_OSX
        Class class = NSClassFromString(@"NSImage");
        #else
        Class class = nil;
        #endif
        imageClass = class;
        isValid = class != nil;
    });
    if (!isValid) {
        [NSException raise:@"Invalid image class" format:@""];
    }
    return imageClass;
}

NSObject* _SwiftUICorePlatformImageMakeKitImage(SwiftUICoreSystem system, CGImageRef cgImage, CGFloat scale, uint8_t orientation) {
    Class imageClass = _SwiftUICorePlatformImageClass(system);
    #if SWIFTUI_TARGET_OS_OSX
    if (system == SwiftUICoreSystemAppKit) {
        CGSize size = CGSizeMake(CGImageGetWidth(cgImage) / scale, CGImageGetHeight(cgImage) / scale);
        NSImage *kitImage = [[imageClass alloc] initWithCGImage:cgImage size:size];
        return kitImage;
    } else {
        id<SwiftUICorePlatformUIImage> kitImage = [(id<SwiftUICorePlatformUIImage>)[imageClass alloc] initWithCGImage:cgImage scale:scale orientation:orientation];
        if (kitImage.renderingMode == UIImageRenderingModeAlwaysTemplate) {
            kitImage = [kitImage imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
        }
        if (kitImage.baselineOffsetFromBottom > 0.0) {
            kitImage = [kitImage imageWithBaselineOffsetFromBottom:kitImage.baselineOffsetFromBottom];
        }
        return (NSObject *)kitImage;
    }
    #else
    UIImage *kitImage = [[imageClass alloc] initWithCGImage:cgImage scale:scale orientation:orientation];
    if (kitImage.renderingMode == UIImageRenderingModeAlwaysTemplate) {
        kitImage = [kitImage imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    }
    if (kitImage.baselineOffsetFromBottom > 0.0) {
        kitImage = [kitImage imageWithBaselineOffsetFromBottom:kitImage.baselineOffsetFromBottom];
    }
    return kitImage;
    #endif
}

BOOL _SwiftUICorePlatformImageIsTemplate(SwiftUICoreSystem system, id kitImage) {
    #if SWIFTUI_TARGET_OS_OSX
    if (system == SwiftUICoreSystemAppKit) {
        return NO;
    } else {
        return [(id<SwiftUICorePlatformUIImage>)kitImage renderingMode] == UIImageRenderingModeAlwaysTemplate;
    }
    #else
    return [(UIImage *)kitImage renderingMode] == UIImageRenderingModeAlwaysTemplate;
    #endif
}

CGImageRef _SwiftUICorePlatformImageGetCGImage(SwiftUICoreSystem system, id kitImage) {
    if (!kitImage) {
        return nil;
    }
    #if SWIFTUI_TARGET_OS_OSX
    if (system == SwiftUICoreSystemAppKit) {
        return [(NSImage *)kitImage CGImageForProposedRect:nil context:nil hints:nil];
    } else {
        return [(id<SwiftUICorePlatformUIImage>)kitImage CGImage];
    }
    #else
    return [(UIImage *)kitImage CGImage];
    #endif
}

CGSize _SwiftUICorePlatformImageGetSize(SwiftUICoreSystem system, id kitImage) {
    CGImageRef cgImage = _SwiftUICorePlatformImageGetCGImage(system, kitImage);
    if (!cgImage) {
        return CGSizeZero;
    }
    return CGSizeMake(CGImageGetWidth(cgImage), CGImageGetHeight(cgImage));
}

CGFloat _SwiftUICorePlatformImageGetScale(SwiftUICoreSystem system, id kitImage) {
    #if SWIFTUI_TARGET_OS_OSX
    if (system == SwiftUICoreSystemAppKit) {
        CGFloat kitImageWidth = [(NSImage *)kitImage size].width;
        CGFloat cgImageWidth = _SwiftUICorePlatformImageGetSize(SwiftUICoreSystemAppKit, kitImage).width;
        CGFloat scale = kitImageWidth / cgImageWidth;
        return scale;
    } else {
        return [(id<SwiftUICorePlatformUIImage>)kitImage scale];
    }
    #else
    return [(UIImage *)kitImage scale];
    #endif
}

uint8_t _SwiftUICorePlatformImageGetImageOrientation(SwiftUICoreSystem system, id kitImage) {
    #if SWIFTUI_TARGET_OS_OSX
    if (system == SwiftUICoreSystemAppKit) {
        return 0;
    } else {
        return (uint8_t)[(id<SwiftUICorePlatformUIImage>)kitImage imageOrientation];
    }
    #else
    return [(UIImage *)kitImage imageOrientation];
    #endif
}

CGFloat _SwiftUICorePlatformImageGetBaselineOffsetFromBottom(SwiftUICoreSystem system, id kitImage) {
    #if SWIFTUI_TARGET_OS_OSX
    if (system == SwiftUICoreSystemAppKit) {
        return [(NSImage *)kitImage alignmentRect].origin.y;
    } else {
        return [(id<SwiftUICorePlatformUIImage>)kitImage baselineOffsetFromBottom];
    }
    #else
    return [(UIImage *)kitImage baselineOffsetFromBottom];
    #endif
}

CGRect _SwiftUICorePlatformImageGetAlignmentRect(SwiftUICoreSystem system, id kitImage) {
    #if SWIFTUI_TARGET_OS_OSX
    if (system == SwiftUICoreSystemAppKit) {
        return [(NSImage *)kitImage alignmentRect];
    } else {
        return CGRectZero;
    }
    #else
    return CGRectZero;
    #endif
}

void _SwiftUICorePlatformImageSetAlignmentRect(SwiftUICoreSystem system, id kitImage, CGRect rect) {
    #if SWIFTUI_TARGET_OS_OSX
    if (system == SwiftUICoreSystemAppKit) {
        return [(NSImage *)kitImage setAlignmentRect:rect];
    } else {
        return;
    }
    #else
    return;
    #endif
}

#endif
