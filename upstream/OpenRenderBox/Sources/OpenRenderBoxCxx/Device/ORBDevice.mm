//
//  ORBDevice.mm
//  OpenRenderBox
//
//  Modified for pearOS: the device renders with Metal (Render/ORBMetal.m).

#include <OpenRenderBox/ORBDevice.h>

#if ORB_OBJC_FOUNDATION

#include <Foundation/Foundation.h>
#include <Render/Private/_ORBMetal.h>
#if TARGET_OS_OSX
#import <CoreGraphics/CoreGraphics.h>
#import <CoreGraphics/CGDirectDisplayMetal.h>
#endif

@implementation ORBDevice {
    id<MTLDevice> _metalDevice;
    _ORBMetalRenderer *_renderer;
}

+ (id)sharedDevice:(id<MTLDevice>)device {
    if (!device) {
        return nil;
    }
    static NSMapTable *devices;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        devices = [NSMapTable strongToStrongObjectsMapTable];
    });
    @synchronized(devices) {
        ORBDevice *result = [devices objectForKey:device];
        if (!result) {
            result = [[ORBDevice alloc] initWithDevice:device];
            if (result) {
                [devices setObject:result forKey:device];
            }
        }
        return result;
    }
}

// nil without a Metal device: SwiftUI then draws with ORBNullDevice (CoreGraphics), as with RenderBox.
+ (id)sharedDefaultDevice {
    static ORBDevice *device;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        device = [self sharedDevice:MTLCreateSystemDefaultDevice()];
    });
    return device;
}

#if TARGET_OS_OSX
+ (id)sharedDeviceForDisplay:(unsigned int)display {
    id<MTLDevice> device = CGDirectDisplayCopyCurrentMetalDevice(display);
    return device ? [self sharedDevice:device] : [self sharedDefaultDevice];
}
#endif

+ (id)allDevices {
    id device = [self sharedDefaultDevice];
    return device ? @[device] : @[];
}

+ (BOOL)isSupported {
    return [self sharedDefaultDevice] != nil;
}

- (instancetype)initWithDevice:(id<MTLDevice>)device {
    self = [super init];
    if (self) {
        _metalDevice = device;
        _renderer = [[_ORBMetalRenderer alloc] initWithDevice:device];
        if (!_renderer) {
            return nil;
        }
    }
    return self;
}

- (id<MTLDevice>)device {
    return _metalDevice;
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
    return [_renderer createImageWithList:list width:width height:height];
}

- (void)renderImageInRect:(CGRect)rect
                  options:(NSDictionary<ORBImageRendererProperty, id> *)options
                 renderer:(void (ORB_NOESCAPE ^)(ORBDisplayList *))renderer
          completionQueue:(dispatch_queue_t)queue
                  handler:(void (^)(CGImageRef _Nullable))handler {
    CGImageRef image = [self renderImageInRect:rect options:options renderer:renderer];
    dispatch_async(queue, ^{
        handler(image);
        CGImageRelease(image);
    });
}

@end

@implementation ORBDevice (ORBShader)

- (void)compileShader:(ORBShader *)shader completionQueue:(dispatch_queue_t)queue handler:(void (^)(NSError *))handler {
    if (handler) {
        dispatch_async(queue ?: dispatch_get_main_queue(), ^{
            handler([NSError errorWithDomain:NSCocoaErrorDomain code:NSFeatureUnsupportedError userInfo:nil]);
        });
    }
}

- (BOOL)compileShader:(ORBShader *)shader error:(NSError **)error {
    if (error) {
        *error = [NSError errorWithDomain:NSCocoaErrorDomain code:NSFeatureUnsupportedError userInfo:nil];
    }
    return NO;
}

@end

#endif /* ORB_OBJC_FOUNDATION */
