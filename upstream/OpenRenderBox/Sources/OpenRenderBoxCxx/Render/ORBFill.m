//
//  ORBFill.m
//  OpenRenderBox
//
//  Modified for pearOS: solid colours and linear and radial gradients for the CoreGraphics rasterizer.

#include <Render/Private/_ORBRaster.h>

#if ORB_OBJC_FOUNDATION

@implementation _ORBPaint

- (instancetype)init {
    self = [super init];
    if (self) {
        _transform = CGAffineTransformIdentity;
    }
    return self;
}

- (instancetype)copyPaint {
    _ORBPaint *paint = [[_ORBPaint alloc] init];
    paint->_kind = _kind;
    paint->_color = _color;
    paint->_colors = _colors;
    paint->_locations = _locations;
    paint->_flags = _flags;
    paint->_start = _start;
    paint->_end = _end;
    paint->_startRadius = _startRadius;
    paint->_endRadius = _endRadius;
    paint->_transform = _transform;
    paint->_image = _image;
    paint->_tinted = _tinted;
    paint->_quality = _quality;
    return paint;
}

- (void)drawInContext:(CGContextRef)context colorSpace:(ORBColorSpace)space {
    CGColorSpaceRef colorSpace = ORBRasterCopyPaintColorSpace(space);
    if (_kind == ORBPaintKindColor) {
        CGFloat components[4] = { _color.red, _color.green, _color.blue, _color.alpha };
        CGColorRef color = CGColorCreate(colorSpace, components);
        CGContextSetFillColorWithColor(context, color);
        CGContextFillRect(context, CGContextGetClipBoundingBox(context));
        CGColorRelease(color);
        CGColorSpaceRelease(colorSpace);
        return;
    }

    if (_kind == ORBPaintKindImage) {
        CGContextConcatCTM(context, _transform);
        CGContextTranslateCTM(context, 0, 1);
        CGContextScaleCTM(context, 1, -1);
        CGRect unit = CGRectMake(0, 0, 1, 1);
        CGContextSetInterpolationQuality(context, _quality);
        if (_tinted) {
            CGContextBeginTransparencyLayer(context, NULL);
            CGContextDrawImage(context, unit, (__bridge CGImageRef)_image);
            CGFloat components[4] = { _color.red, _color.green, _color.blue, _color.alpha };
            CGColorRef color = CGColorCreate(colorSpace, components);
            CGContextSetBlendMode(context, kCGBlendModeSourceIn);
            CGContextSetFillColorWithColor(context, color);
            CGContextFillRect(context, unit);
            CGColorRelease(color);
            CGContextEndTransparencyLayer(context);
        } else {
            CGContextDrawImage(context, unit, (__bridge CGImageRef)_image);
        }
        CGColorSpaceRelease(colorSpace);
        return;
    }

    size_t count = _colors.length / sizeof(ORBColor);
    const ORBColor *colors = _colors.bytes;
    ORBInterpolationSpace interpolation = ORBRasterInterpolationSpace(_flags, space);
    const CGFloat *locations = _locations.bytes;
    // CoreGraphics interpolates in the space of the gradient: linear light is one of its spaces, Oklab is not and is
    // sampled into short segments of the working space instead.
    if (interpolation == ORBInterpolationSpaceLinear) {
        CGColorSpaceRelease(colorSpace);
        colorSpace = ORBRasterCopyColorSpace(ORBColorSpaceLinearSRGB);
    }
    size_t samples = interpolation == ORBInterpolationSpaceOklab && count > 1 ? 32 : 1;    // RenderBox: 33 stops for two
    size_t total = (count - 1) * samples + 1;
    CGFloat *components = malloc(total * 4 * sizeof(CGFloat));
    CGFloat *positions = malloc(total * sizeof(CGFloat));
    for (size_t i = 0; i < total; ++i) {
        size_t from = MIN(i / samples, count - 1), to = MIN(from + 1, count - 1);
        float t = (float)(i - from * samples) / samples;
        ORBColor a = ORBRasterStopColor(colors[from], interpolation, space);
        ORBColor b = ORBRasterStopColor(colors[to], interpolation, space);
        ORBColor c = { a.red + (b.red - a.red) * t, a.green + (b.green - a.green) * t,
                       a.blue + (b.blue - a.blue) * t, a.alpha + (b.alpha - a.alpha) * t };
        if (interpolation == ORBInterpolationSpaceOklab) {
            c = ORBRasterColorFromOklab(c, space);
        }
        components[4 * i] = c.red;
        components[4 * i + 1] = c.green;
        components[4 * i + 2] = c.blue;
        components[4 * i + 3] = c.alpha;
        positions[i] = locations[from] + (locations[to] - locations[from]) * t;
    }
    CGGradientRef gradient = CGGradientCreateWithColorComponents(colorSpace, components, positions, total);
    free(positions);
    free(components);
    CGContextConcatCTM(context, _transform);
    CGGradientDrawingOptions options = kCGGradientDrawsBeforeStartLocation | kCGGradientDrawsAfterEndLocation;
    if (_kind == ORBPaintKindAxial) {
        CGContextDrawLinearGradient(context, gradient, _start, _end, options);
    } else {
        CGContextDrawRadialGradient(context, gradient, _start, _startRadius, _end, _endRadius, options);
    }
    CGGradientRelease(gradient);
    CGColorSpaceRelease(colorSpace);
}

@end

@implementation ORBFill {
    _ORBPaint *_paint;
}

- (_ORBPaint *)_orb_paint {
    return _paint;
}

- (void)setColor:(ORBColor)color {
    _ORBPaint *paint = [[_ORBPaint alloc] init];
    paint->_color = color;
    _paint = paint;
}

- (void)concat:(CGAffineTransform)transform {
    _ORBPaint *paint = [_paint copyPaint];
    paint->_transform = CGAffineTransformConcat(transform, paint->_transform);
    _paint = paint;
}

// Returns a gradient paint without geometry, or nil if there is no stop.
static _ORBPaint *gradientPaint(ORBPaintKind kind, NSInteger count, const ORBColor *colors, const CGFloat *locations, ORBGradientFlags flags) {
    if (count <= 0) {
        return nil;
    }
    // With ORBGradientFlagsInterpolations each stop has four more values: its timing curve.
    size_t stride = (flags & ORBGradientFlagsInterpolations) ? 5 : 1;
    NSMutableData *stops = [NSMutableData dataWithLength:(NSUInteger)count * sizeof(CGFloat)];
    CGFloat *values = stops.mutableBytes;
    for (NSInteger i = 0; i < count; ++i) {
        values[i] = locations ? locations[(size_t)i * stride] : (count == 1 ? 0 : (CGFloat)i / (count - 1));
    }
    if (flags & (ORBGradientFlagsRepeat | ORBGradientFlagsMirror)) {
        ORBRasterUnimplemented("repeated or mirrored gradient");
    }
    if (flags & (ORBGradientFlagsInterpolationMask)) {
        ORBRasterUnimplemented("gradient midpoints, timing curves or smoothing");
    }
    _ORBPaint *paint = [[_ORBPaint alloc] init];
    paint->_kind = kind;
    paint->_colors = [NSData dataWithBytes:colors length:(NSUInteger)count * sizeof(ORBColor)];
    paint->_locations = stops;
    paint->_flags = flags;
    return paint;
}

- (void)setAxialGradientStartPoint:(CGPoint)start endPoint:(CGPoint)end stopCount:(NSInteger)count colors:(const ORBColor *)colors locations:(const CGFloat *_Nullable)locations flags:(ORBGradientFlags)flags {
    _ORBPaint *paint = gradientPaint(ORBPaintKindAxial, count, colors, locations, flags);
    if (paint) {
        paint->_start = start;
        paint->_end = end;
    }
    _paint = paint;
}

- (void)setRadialGradientCenter:(CGPoint)center startRadius:(CGFloat)start endRadius:(CGFloat)end stopCount:(NSInteger)count colors:(const ORBColor *)colors locations:(const CGFloat *_Nullable)locations flags:(ORBGradientFlags)flags {
    [self setRadialGradientStartCenter:center startRadius:start endCenter:center endRadius:end stopCount:count colors:colors locations:locations flags:flags];
}

- (void)setRadialGradientStartCenter:(CGPoint)start startRadius:(CGFloat)startRadius endCenter:(CGPoint)end endRadius:(CGFloat)endRadius stopCount:(NSInteger)count colors:(const ORBColor *)colors locations:(const CGFloat *_Nullable)locations flags:(ORBGradientFlags)flags {
    _ORBPaint *paint = gradientPaint(ORBPaintKindRadial, count, colors, locations, flags);
    if (paint) {
        paint->_start = start;
        paint->_end = end;
        paint->_startRadius = startRadius;
        paint->_endRadius = endRadius;
    }
    _paint = paint;
}

#define NOT_IMPLEMENTED do { ORBRasterUnimplemented(sel_getName(_cmd)); _paint = nil; } while (0)

- (void)setMeshGradientType:(uint32_t)type positions:(const float *)positions colors:(const ORBColor *)colors count:(NSUInteger)count width:(NSUInteger)width background:(ORBColor)background colorSpace:(ORBColorSpace)space flags:(uint32_t)flags {
    NOT_IMPLEMENTED;
}

- (void)setShader:(ORBShader *)shader bounds:(const CGRect *_Nullable)bounds flags:(uint32_t)flags {
    NOT_IMPLEMENTED;
}

// flags bit 0: a template image, painted in the tint colour.
- (void)setORBImage:(ORBImage)image transform:(CGAffineTransform)transform interpolation:(ORBInterpolationMode)interpolation tintColor:(ORBColor)tint flags:(uint32_t)flags {
    CGImageRef cgImage = ORBImageCopyCGImage(image);
    if (!cgImage) {
        ORBRasterUnimplemented("image that is not a CGImage or an IOSurface");
        _paint = nil;
        return;
    }
    _ORBPaint *paint = [[_ORBPaint alloc] init];
    paint->_kind = ORBPaintKindImage;
    paint->_image = CFBridgingRelease(cgImage);
    paint->_transform = transform;
    paint->_color = tint;
    paint->_tinted = (flags & 1) != 0;
    paint->_quality = interpolation == ORBInterpolationModeNone ? kCGInterpolationNone : kCGInterpolationHigh;
    _paint = paint;
}

- (void)set9PartORBImage:(ORBImage)image transform:(CGAffineTransform)transform destinationRect:(CGRect)rect capInsets:(ORBImageCapInsets)insets repeat:(bool)repeats interpolation:(ORBInterpolationMode)interpolation tintColor:(ORBColor)tint flags:(uint32_t)flags {
    NOT_IMPLEMENTED;
}

- (void)setTiledORBImage:(ORBImage)image transform:(CGAffineTransform)transform sourceRect:(CGRect)source interpolation:(ORBInterpolationMode)interpolation tintColor:(ORBColor)tint flags:(uint32_t)flags {
    NOT_IMPLEMENTED;
}

- (void)setConicGradientCenter:(CGPoint)center angle:(CGFloat)angle stopCount:(NSInteger)count colors:(const ORBColor *)colors locations:(const CGFloat *_Nullable)locations flags:(ORBGradientFlags)flags {
    NOT_IMPLEMENTED;
}

- (void)setAngularGradientCenter:(CGPoint)center startAngle:(CGFloat)start endAngle:(CGFloat)end stopCount:(NSInteger)count colors:(const ORBColor *)colors colorSpace:(ORBColorSpace)space locations:(const CGFloat *_Nullable)locations flags:(ORBGradientFlags)flags {
    NOT_IMPLEMENTED;
}

@end

#endif /* ORB_OBJC_FOUNDATION */
