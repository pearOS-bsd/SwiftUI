//
//  _ORBMetal.h
//  OpenRenderBox
//
//  Added for pearOS (BSD-2-Clause): the Metal renderer of a display list.

#pragma once

#include <Render/Private/_ORBRaster.h>

#if ORB_OBJC_FOUNDATION

#import <Metal/Metal.h>

NS_ASSUME_NONNULL_BEGIN

@interface _ORBMetalRenderer : NSObject
/// nil if the shaders do not compile on this device.
- (nullable instancetype)initWithDevice:(id<MTLDevice>)device;
@property (readonly, nonatomic) id<MTLCommandQueue> commandQueue;
/// Draws the list into an IOSurface backed RGBA8 texture and returns the pixels as an image.
- (nullable CGImageRef)createImageWithList:(ORBDisplayList *)list width:(size_t)width height:(size_t)height CF_RETURNS_RETAINED;
@end

NS_ASSUME_NONNULL_END

#endif /* ORB_OBJC_FOUNDATION */
