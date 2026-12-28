//
//  ORBImageRenderer.m
//  OpenRenderBox
//
//  Modified for pearOS: the recorded display list is drawn into a bitmap with CoreGraphics.

#include <OpenRenderBox/ORBImageRenderer.h>

#if ORB_OBJC_FOUNDATION

#include <OpenRenderBox/ORBColorMode.h>
#include <OpenRenderBox/ORBDisplayList.h>
#include <Render/Private/_ORBRaster.h>
#include <math.h>

ORBImageRendererProperty const ORBImageRendererScale = @"scale";
ORBImageRendererProperty const ORBImageRendererColorMode = @"colorMode";
ORBImageRendererProperty const ORBImageRendererOpaque = @"opaque";
ORBImageRendererProperty const ORBImageRendererBackgroundGPUMode = @"backgroundGPUMode";

ORBDisplayList *ORBRasterListForImage(CGRect rect, NSDictionary<NSString *, id> *options, size_t *width, size_t *height) {
    NSNumber *scaleOption = options[ORBImageRendererScale];
    CGFloat scale = scaleOption ? scaleOption.doubleValue : 1;
    CGFloat w = ceil(rect.size.width * scale);
    CGFloat h = ceil(rect.size.height * scale);
    if (scale <= 0 || w <= 0 || h <= 0 || !isfinite(w) || !isfinite(h) || w > 16384 || h > 16384) {
        return nil;
    }
    ORBDisplayList *list = [[ORBDisplayList alloc] init];
    list.profile = 1;
    list.deviceScale = 1;
    list.contentRect = CGRectMake(0, 0, w, h);
    list.defaultColorSpace = ORBColorModeWorkingColorSpace([options[ORBImageRendererColorMode] intValue]);
    list.linearColors = list.defaultColorSpace == ORBColorSpaceLinearSRGB;
    list.CTM = CGAffineTransformMake(scale, 0, 0, scale, -rect.origin.x * scale, -rect.origin.y * scale);
    *width = (size_t)w;
    *height = (size_t)h;
    return list;
}

@implementation ORBNullDevice

+ (instancetype)sharedDevice {
    static ORBNullDevice *device;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        device = [[ORBNullDevice alloc] init];
    });
    return device;
}

- (CGImageRef)renderImageInRect:(CGRect)rect
                       options:(NSDictionary<ORBImageRendererProperty, id> *)options
                      renderer:(void (ORB_NOESCAPE ^)(ORBDisplayList *))renderer {
    size_t width = 0, height = 0;
    ORBDisplayList *list = ORBRasterListForImage(rect, options, &width, &height);
    if (!list) {
        return NULL;
    }
    renderer(list);

    // The CPU path (RBNullDevice draws with RB::CGContext into a bitmap).
    NSMutableData *pixels = [NSMutableData dataWithLength:width * height * 4];
    CGColorSpaceRef colorSpace = ORBRasterCopyColorSpace(list.defaultColorSpace);
    CGContextRef context = CGBitmapContextCreate(pixels.mutableBytes, width, height, 8, width * 4, colorSpace,
        (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(colorSpace);
    if (!context) {
        return NULL;
    }
    // The display list has its origin at the top left, with y down.
    CGContextTranslateCTM(context, 0, height);
    CGContextScaleCTM(context, 1, -1);
    [list _orb_replayInContext:context];
    CGContextRelease(context);
    return ORBRasterCreateImage(pixels, width, height, list.defaultColorSpace);
}

- (void)renderImageInRect:(CGRect)rect
                  options:(NSDictionary<ORBImageRendererProperty, id> *)options
                 renderer:(void (ORB_NOESCAPE ^)(ORBDisplayList *))renderer
          completionQueue:(dispatch_queue_t)queue
                  handler:(void (^)(CGImageRef _Nullable))handler {
    CGImageRef image = [self renderImageInRect:rect options:options renderer:renderer];
    dispatch_async(queue, ^{
        handler(image);
        if (image) {
            CGImageRelease(image);
        }
    });
}

@end

#endif /* ORB_OBJC_FOUNDATION */
