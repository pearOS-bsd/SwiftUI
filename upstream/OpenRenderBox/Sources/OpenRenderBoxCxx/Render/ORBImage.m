//
//  ORBImage.m
//  OpenRenderBox

#include <OpenRenderBox/ORBImage.h>

#if ORB_OBJC_FOUNDATION

// The unit square of the image (y down) onto the destination rectangle.
CGAffineTransform ORBImageSimpleTransform(CGRect destination) {
    return CGAffineTransformMake(destination.size.width, 0, 0, destination.size.height, destination.origin.x, destination.origin.y);
}

CGAffineTransform ORBTiledImageTransform(CGSize pixelSize, CGFloat scale, CGPoint origin, CGRect source) {
    return CGAffineTransformIdentity;
}

ORBImage ORBImageMakeCGImage(CGImageRef image) {
    return (ORBImage){ ORBImageTypeCGImage, (void *)image };
}

ORBImage ORBImageMakeIOSurface(IOSurfaceRef surface) {
    return (ORBImage){ ORBImageTypeIOSurface, (void *)surface };
}

CGImageRef ORBImageCopyCGImage(ORBImage image) {
    if (image.type == ORBImageTypeCGImage && image.data != NULL) {
        return CGImageRetain((CGImageRef)image.data);
    }
    return NULL;
}

#endif /* ORB_OBJC_FOUNDATION */
