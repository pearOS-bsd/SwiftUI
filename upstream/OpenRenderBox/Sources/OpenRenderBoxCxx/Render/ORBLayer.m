//
//  ORBLayer.m
//  OpenRenderBox

#include <OpenRenderBox/ORBLayer.h>
#include <OpenRenderBox/ORBLayerDelegate.h>
#include <Render/Private/_ORBRaster.h>

#if ORB_OBJC_FOUNDATION

// RenderBox draws its display list on the GPU into the layer.  Ours renders it on the CPU into a bitmap of the
// layer's size and makes that the contents.  `-display` is overridden so that the delegate (the NSView that hosts
// the layer) is asked for the list and not for a drawRect.
@implementation ORBLayer

- (BOOL)isDrawableAvailable {
    return YES;
}

- (void)display {
    [self displayWithBounds:self.bounds callback:^(ORBDisplayList *list) {
        id delegate = self.delegate;
        if ([delegate respondsToSelector:@selector(RBLayer:draw:)]) {
            [(id<ORBLayerDelegate>)delegate RBLayer:self draw:list];
        } else {
            [self drawInDisplayList:list];
        }
    }];
}

- (BOOL)displayWithBounds:(CGRect)bounds callback:(void (ORB_NOESCAPE ^)(ORBDisplayList *list))callback {
    if (CGRectIsEmpty(bounds)) {
        return NO;
    }
    CGFloat scale = self.contentsScale > 0 ? self.contentsScale : 1;
    size_t width = (size_t)ceil(bounds.size.width * scale), height = (size_t)ceil(bounds.size.height * scale);
    ORBDisplayList *list = [[ORBDisplayList alloc] init];
    list.deviceScale = scale;
    list.contentRect = CGRectMake(0, 0, bounds.size.width, bounds.size.height);
    callback(list);
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef context = CGBitmapContextCreate(NULL, width, height, 8, 0, space,
                                                 (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    if (!context) {
        return NO;
    }
    // The list has y down.
    CGContextTranslateCTM(context, 0, height);
    CGContextScaleCTM(context, scale, -scale);
    [list _orb_replayInContext:context];
    CGImageRef image = CGBitmapContextCreateImage(context);
    CGContextRelease(context);
    self.contents = (__bridge id)image;
    CGImageRelease(image);
    return YES;
}

- (void)drawInDisplayList:(ORBDisplayList *)list {}

- (void)waitUntilAsyncRenderingCompleted {}

@end

#endif /* ORB_OBJC_FOUNDATION */
