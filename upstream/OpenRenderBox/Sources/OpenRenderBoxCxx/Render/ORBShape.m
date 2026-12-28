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
    ORBPrimitive _primitive;
    CGRect _rect;
    CGFloat _radius;
    CGPathRef _centerline;
    CGFloat _lineWidth;
    CGLineCap _lineCap;
    CGLineJoin _lineJoin;
    CGFloat _miterLimit;
    BOOL _smoothStroke;
}

- (void)dealloc {
    CGPathRelease(_path);
    CGPathRelease(_centerline);
}

// Takes ownership of path.  A new geometry starts with the non-zero rule.
- (void)_orb_take:(CGPathRef)path {
    CGPathRelease(_path);
    _path = path;
    _infinite = NO;
    _EOFill = NO;
    _primitive = ORBPrimitiveNone;
    CGPathRelease(_centerline);
    _centerline = NULL;
    _smoothStroke = NO;
}

- (void)_orb_setPrimitive:(ORBPrimitive)primitive rect:(CGRect)rect radius:(CGFloat)radius {
    _primitive = primitive;
    _rect = CGRectStandardize(rect);
    _radius = radius;
}

- (_ORBGeometry *)_orb_geometry {
    _ORBGeometry *geometry = [[_ORBGeometry alloc] initWithPath:_path];
    geometry->_infinite = _infinite;
    geometry->_eoFill = _EOFill;
    geometry->_antialiased = self.isAntialiased;
    geometry->_primitive = _primitive;
    geometry->_rect = _rect;
    geometry->_radius = _radius;
    geometry->_centerline = CGPathRetain(_centerline);
    geometry->_lineWidth = _lineWidth;
    geometry->_lineCap = _lineCap;
    geometry->_lineJoin = _lineJoin;
    geometry->_miterLimit = _miterLimit;
    geometry->_smoothStroke = _smoothStroke;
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
    [self _orb_setPrimitive:ORBPrimitiveRect rect:rect radius:0];
}

- (void)setEllipseInRect:(CGRect)rect {
    [self _orb_take:CGPathCreateWithEllipseInRect(rect, NULL)];
    if (rect.size.width == rect.size.height) {
        [self _orb_setPrimitive:ORBPrimitiveCircle rect:rect radius:fabs(rect.size.width) / 2];
    }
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
    // Elliptical corners stay a path.
    if (cornerSize.width == cornerSize.height) {
        ORBPrimitive primitive = cornerSize.width <= 0 ? ORBPrimitiveRect
            : cornerStyle == ORBPathRoundedCornerStyleContinuous ? ORBPrimitiveRoundedContinuous
            : ORBPrimitiveRoundedCircular;
        [self _orb_setPrimitive:primitive rect:rect radius:MAX(0, cornerSize.width)];
    }
}

- (void)setPath:(CGPathRef)path {
    [self _orb_take:path ? CGPathCreateCopy(path) : NULL];
}

// A path that is one stroked element, as Path.stroke and strokeBorder make it: RenderBox strokes the line
// itself (RB::Coverage::StrokeablePath), it does not fill the outline.
static void findStroke(void *info, ORBPathShapeType type, const ORBPathShape *shape) {
    if (type == ORBPathShapeTypeStroked) {
        *(ORBPathStrokedShape *)info = shape->stroked;
        ORBPathRetain(shape->stroked.path);
    }
}

- (void)setORBPath:(ORBPath)path transform:(CGAffineTransform)transform {
    ORBPathStrokedShape stroke = {};
    // Only under a translation: any other transform of a stroked outline also transforms the line width.
    if (transform.a == 1 && transform.b == 0 && transform.c == 0 && transform.d == 1) {
        ORBPathApplyShape(path, true, &stroke, findStroke);
    }
    if (stroke.path.callbacks) {
        [self setStrokedORBPath:stroke.path transform:transform lineWidth:stroke.style.lineWidth
                        lineCap:stroke.style.lineCap lineJoin:stroke.style.lineJoin miterLimit:stroke.style.miterLimit
                      dashPhase:stroke.style.dashPhase dashPattern:stroke.style.dash
                      dashCount:(NSInteger)stroke.style.dashCount];
        ORBPathRelease(stroke.path);
        return;
    }
    CGPathRef source = ORBPathCopyCGPath(path);
    [self _orb_take:CGPathCreateCopyByTransformingPath(source, &transform)];
    CGPathRelease(source);
}

// Whether a stroked line has no corner: then its outline is the set of points within half the width of it, and
// RenderBox's distance coverage applies.  Round joins and caps have that property on any line.
typedef struct {
    CGPoint start, current;
    CGVector first, last;    // unit tangents at the ends of the subpath so far
    BOOL drawn, closed, smooth;
    CGLineCap cap;
    CGLineJoin join;
} ORBSmoothness;

static void addPiece(ORBSmoothness *s, const CGPoint *points, size_t count) {
    CGVector in = { 0, 0 }, out = { 0, 0 };
    CGPoint from = s->current;
    for (size_t i = 0; i < count; ++i) {
        CGFloat x = points[i].x - from.x, y = points[i].y - from.y, length = hypot(x, y);
        if (length > 1e-4) { in = (CGVector){ x / length, y / length }; break; }
    }
    CGPoint to = points[count - 1];
    for (size_t i = count; i-- > 0;) {
        CGPoint p = i ? points[i - 1] : from;
        CGFloat x = to.x - p.x, y = to.y - p.y, length = hypot(x, y);
        if (length > 1e-4) { out = (CGVector){ x / length, y / length }; break; }
    }
    s->current = to;
    if (in.dx == 0 && in.dy == 0) { return; }    // no length
    if (!s->drawn) {
        s->first = in;
        s->drawn = YES;
    } else if (s->join != kCGLineJoinRound && s->last.dx * in.dx + s->last.dy * in.dy < 0.999) {
        s->smooth = NO;
    }
    s->last = out;
}

static void endSubpath(ORBSmoothness *s) {
    if (s->drawn && !s->closed && s->cap != kCGLineCapRound) { s->smooth = NO; }
    if (s->drawn && s->closed && s->join != kCGLineJoinRound
        && s->last.dx * s->first.dx + s->last.dy * s->first.dy < 0.999) { s->smooth = NO; }
    s->drawn = NO;
    s->closed = NO;
}

static void smoothElement(void *info, const CGPathElement *element) {
    ORBSmoothness *s = info;
    switch (element->type) {
    case kCGPathElementMoveToPoint:
        endSubpath(s);
        s->start = s->current = element->points[0];
        break;
    case kCGPathElementAddLineToPoint:
        addPiece(s, element->points, 1);
        break;
    case kCGPathElementAddQuadCurveToPoint:
        addPiece(s, element->points, 2);
        break;
    case kCGPathElementAddCurveToPoint:
        addPiece(s, element->points, 3);
        break;
    case kCGPathElementCloseSubpath:
        addPiece(s, &s->start, 1);
        s->closed = YES;
        break;
    }
}

// Takes ownership of source.
- (void)_orb_stroke:(CGPathRef)source lineWidth:(CGFloat)lineWidth lineCap:(CGLineCap)lineCap lineJoin:(CGLineJoin)lineJoin miterLimit:(CGFloat)miterLimit {
    [self _orb_take:CGPathCreateCopyByStrokingPath(source, NULL, lineWidth, lineCap, lineJoin, miterLimit)];
    _centerline = source;
    _lineWidth = lineWidth;
    _lineCap = lineCap;
    _lineJoin = lineJoin;
    _miterLimit = miterLimit;
    ORBSmoothness s = { .smooth = YES, .cap = lineCap, .join = lineJoin };
    CGPathApply(source, &s, smoothElement);
    endSubpath(&s);
    _smoothStroke = s.smooth;
}

- (void)setStrokedRect:(CGRect)rect lineWidth:(CGFloat)lineWidth {
    [self _orb_stroke:CGPathCreateWithRect(rect, NULL) lineWidth:lineWidth lineCap:kCGLineCapButt lineJoin:kCGLineJoinMiter miterLimit:10];
}

- (void)setStrokedCircleAtPoint:(CGPoint)point radius:(CGFloat)radius lineWidth:(CGFloat)lineWidth {
    CGRect rect = CGRectMake(point.x - radius, point.y - radius, radius * 2, radius * 2);
    [self _orb_stroke:CGPathCreateWithEllipseInRect(rect, NULL) lineWidth:lineWidth lineCap:kCGLineCapButt lineJoin:kCGLineJoinMiter miterLimit:10];
}

- (void)setStrokedRoundedRect:(CGRect)rect cornerRadius:(CGFloat)cornerRadius cornerStyle:(ORBPathRoundedCornerStyle)cornerStyle lineWidth:(CGFloat)lineWidth {
    [self _orb_stroke:copyRoundedRect(rect, CGSizeMake(cornerRadius, cornerRadius), cornerStyle) lineWidth:lineWidth
             lineCap:kCGLineCapButt lineJoin:kCGLineJoinMiter miterLimit:10];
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
