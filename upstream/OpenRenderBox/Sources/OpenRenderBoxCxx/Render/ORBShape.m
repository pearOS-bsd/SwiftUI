//
//  ORBShape.m
//  OpenRenderBox
//
//  Modified for pearOS: the setters keep the shape as a CGPath for the CoreGraphics rasterizer.

#include <Render/Private/_ORBRaster.h>

#if ORB_OBJC_FOUNDATION

@implementation ORBShape {
    CGPathRef _path;
    BOOL _infinite;
}

- (void)dealloc {
    CGPathRelease(_path);
}

// Takes ownership of path.  A new geometry starts with the non-zero rule.
- (void)_orb_take:(CGPathRef)path {
    CGPathRelease(_path);
    _path = path;
    _infinite = NO;
    _EOFill = NO;
}

- (_ORBGeometry *)_orb_geometry {
    _ORBGeometry *geometry = [[_ORBGeometry alloc] initWithPath:_path];
    geometry->_infinite = _infinite;
    geometry->_eoFill = _EOFill;
    geometry->_antialiased = self.isAntialiased;
    if (_renderingMode == ORBShapeRenderingModeInnerDistance || _renderingMode == ORBShapeRenderingModeOuterDistance) {
        ORBRasterUnimplemented("distance rendering mode");
    }
    return geometry;
}

- (CGRect)boundingRect {
    if (_infinite) {
        return CGRectInfinite;
    }
    return _path ? CGPathGetPathBoundingBox(_path) : CGRectNull;
}

- (BOOL)isAntialiased {
    return _renderingMode != ORBShapeRenderingModeNoAntialiasing;
}

- (void)setAntialiased:(BOOL)antialiased {
    _renderingMode = antialiased ? ORBShapeRenderingModeAntialiased : ORBShapeRenderingModeNoAntialiasing;
}

- (void)setInfinite {
    [self _orb_take:NULL];
    _infinite = YES;
}

- (void)setEmpty {
    [self _orb_take:NULL];
}

- (void)setRect:(CGRect)rect {
    [self _orb_take:CGPathCreateWithRect(rect, NULL)];
}

- (void)setEllipseInRect:(CGRect)rect {
    [self _orb_take:CGPathCreateWithEllipseInRect(rect, NULL)];
}

// The rounded rectangle of ORBPath, which has the continuous corner curve (CoreGraphics has no public one).
static CGPathRef copyRoundedRect(CGRect rect, CGSize corner, ORBPathRoundedCornerStyle style) {
    ORBPath path = ORBPathMakeRoundedRect(rect, corner.width, corner.height, style, NULL);
    CGPathRef result = ORBPathCopyCGPath(path);
    ORBPathRelease(path);
    return result;
}

- (void)setRoundedRect:(CGRect)rect cornerSize:(CGSize)cornerSize cornerStyle:(ORBPathRoundedCornerStyle)cornerStyle {
    [self _orb_take:copyRoundedRect(rect, cornerSize, cornerStyle)];
}

- (void)setPath:(CGPathRef)path {
    [self _orb_take:path ? CGPathCreateCopy(path) : NULL];
}

- (void)setORBPath:(ORBPath)path transform:(CGAffineTransform)transform {
    CGPathRef source = ORBPathCopyCGPath(path);
    [self _orb_take:CGPathCreateCopyByTransformingPath(source, &transform)];
    CGPathRelease(source);
}

// Takes ownership of source.
- (void)_orb_stroke:(CGPathRef)source lineWidth:(CGFloat)lineWidth lineCap:(CGLineCap)lineCap lineJoin:(CGLineJoin)lineJoin miterLimit:(CGFloat)miterLimit {
    [self _orb_take:CGPathCreateCopyByStrokingPath(source, NULL, lineWidth, lineCap, lineJoin, miterLimit)];
    CGPathRelease(source);
}

- (void)setStrokedRect:(CGRect)rect lineWidth:(CGFloat)lineWidth {
    [self _orb_stroke:CGPathCreateWithRect(rect, NULL) lineWidth:lineWidth lineCap:kCGLineCapButt lineJoin:kCGLineJoinMiter miterLimit:10];
}

- (void)setStrokedCircleAtPoint:(CGPoint)point radius:(CGFloat)radius lineWidth:(CGFloat)lineWidth {
    CGRect rect = CGRectMake(point.x - radius, point.y - radius, radius * 2, radius * 2);
    [self _orb_stroke:CGPathCreateWithEllipseInRect(rect, NULL) lineWidth:lineWidth lineCap:kCGLineCapButt lineJoin:kCGLineJoinMiter miterLimit:10];
}

- (void)setStrokedRoundedRect:(CGRect)rect cornerRadius:(CGFloat)cornerRadius cornerStyle:(ORBPathRoundedCornerStyle)cornerStyle lineWidth:(CGFloat)lineWidth {
    [self _orb_stroke:copyRoundedRect(rect, CGSizeMake(cornerRadius, cornerRadius), cornerStyle) lineWidth:lineWidth lineCap:kCGLineCapButt lineJoin:kCGLineJoinMiter miterLimit:10];
}

- (void)setStrokedORBPath:(ORBPath)path transform:(CGAffineTransform)transform lineWidth:(CGFloat)lineWidth lineCap:(CGLineCap)lineCap lineJoin:(CGLineJoin)lineJoin miterLimit:(CGFloat)miterLimit dashPhase:(CGFloat)dashPhase dashPattern:(const CGFloat *_Nullable)dashPattern dashCount:(NSInteger)dashCount {
    CGPathRef source = ORBPathCopyCGPath(path);
    CGPathRef placed = CGPathCreateCopyByTransformingPath(source, &transform);
    CGPathRelease(source);
    if (dashCount > 0 && dashPattern) {
        CGPathRef dashed = CGPathCreateCopyByDashingPath(placed, NULL, dashPhase, dashPattern, (size_t)dashCount);
        CGPathRelease(placed);
        placed = dashed;
    }
    [self _orb_stroke:placed lineWidth:lineWidth lineCap:lineCap lineJoin:lineJoin miterLimit:miterLimit];
}

@end

#endif /* ORB_OBJC_FOUNDATION */
