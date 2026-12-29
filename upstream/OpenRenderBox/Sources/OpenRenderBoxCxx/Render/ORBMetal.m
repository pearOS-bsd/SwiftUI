//
//  ORBMetal.m
//  OpenRenderBox
//
//  Added for pearOS (BSD-2-Clause).
//
//  RenderBox draws an ImageRenderer image on the GPU: an IOSurface backed texture, render passes with
//  indexed quads, and a CGImage over the result.  This renderer does the same with shaders of our own.
//  Rectangles, rounded rectangles, circles, smooth strokes and gradients compute what RenderBox's
//  shaders compute (read from its default.metallib, see docs/RENDERBOX.md).  For other paths coverage is
//  the exact area of the flattened path inside each pixel, which is not RenderBox's method.

#include <Render/Private/_ORBMetal.h>

#if ORB_OBJC_FOUNDATION

#import <IOSurface/IOSurface.h>
#include <simd/simd.h>

// Keep in step with the shader source below.
#define ORB_MAX_CLIPS 8

typedef struct {
    uint32_t start, count, rule;    // segments of one outline; rule 0 non-zero, 1 even-odd
    uint32_t aliased;
    uint32_t shape;                 // ORBMetalShape
    float radius, cornerRadius;     // in units of `unit`, like halfSize; radius is in pixels for a stroke
    float unit;
    simd_float2 halfSize, direction, center;
    simd_float3 toLocalX, toLocalY; // pixels to shape coordinates
} ORBMetalOutline;

// The primitive types of RenderBox's shader; 0 and 12 are ours.
typedef NS_ENUM(uint32_t, ORBMetalShape) {
    ORBMetalShapeArea = 0,          // any path
    ORBMetalShapeIntegralRect = 1,
    ORBMetalShapeRect = 2,
    ORBMetalShapeRounded = 3,
    ORBMetalShapeContinuous = 4,
    ORBMetalShapeCircle = 5,
    ORBMetalShapeContinuousCapsule = 10,
    ORBMetalShapeSmallRect = 11,
    ORBMetalShapeStroke = 12,
};

typedef struct {
    simd_float2 viewport;
    simd_float2 quadMin, quadMax;
    simd_float2 gradientStart, gradientDelta;
    simd_float3 toGradientX, toGradientY;
    simd_float4 color;
    float startRadius, endRadius;
    float alpha;
    uint32_t kind;                  // 0 colour, 1 axial, 2 radial, 3 texture
    uint32_t stopCount;
    uint32_t interpolation;         // ORBInterpolationSpace
    uint32_t outlineCount;          // shape (if any) and clips; coverages multiply
    uint32_t hasMask;
    uint32_t linearOutput;
    ORBMetalOutline outlines[ORB_MAX_CLIPS + 1];
} ORBMetalUniforms;

typedef struct {
    simd_float4 color;
    float location;
} ORBMetalStop;

static NSString *const shaderSource = @
"#include <metal_stdlib>\n"
"using namespace metal;\n"
"struct Outline {\n"
"    uint start, count, rule, aliased, shape;\n"
"    float radius, cornerRadius, unit;\n"
"    float2 halfSize, direction, center;\n"
"    float3 toLocalX, toLocalY;\n"
"};\n"
"struct Uniforms {\n"
"    float2 viewport, quadMin, quadMax, gradientStart, gradientDelta;\n"
"    float3 toGradientX, toGradientY;\n"
"    float4 color;\n"
"    float startRadius, endRadius, alpha;\n"
"    uint kind, stopCount, interpolation, outlineCount, hasMask, linearOutput;\n"
"    Outline outlines[9];\n"
"};\n"
"struct Stop { float4 color; float location; };\n"
"vertex float4 orb_vertex(uint id [[vertex_id]], constant Uniforms &u [[buffer(0)]]) {\n"
"    float2 corner = float2(id & 1, id >> 1);\n"
"    float2 p = mix(u.quadMin, u.quadMax, corner);\n"
"    return float4(p.x / u.viewport.x * 2 - 1, 1 - p.y / u.viewport.y * 2, 0, 1);\n"
"}\n"
// antiderivative of clamp(x, 0, 1)
"static float ramp(float x) { return x <= 0 ? 0.0 : (x < 1 ? 0.5 * x * x : x - 0.5); }\n"
// Signed area of the pixel [p, p+1] that lies right of the segment, which is its share of the winding.
"static float area(float4 s, float2 p) {\n"
"    float top = clamp(s.y, p.y, p.y + 1), bottom = clamp(s.w, p.y, p.y + 1);\n"
"    float h = bottom - top;\n"
"    if (h == 0) return 0;\n"
"    float slope = (s.z - s.x) / (s.w - s.y);\n"
"    float a = p.x + 1 - (s.x + slope * (top - s.y));\n"
"    float b = p.x + 1 - (s.x + slope * (bottom - s.y));\n"
"    float mean = abs(b - a) < 1e-4 ? clamp(0.5 * (a + b), 0.0, 1.0) : (ramp(b) - ramp(a)) / (b - a);\n"
"    return h * mean;\n"
"}\n"
// RenderBox's continuous corner: a length that goes from circular on the diagonal to flat at the ends.
"static float cornerLength(float2 v, float r) {\n"
"    float len = length(v);\n"
"    float low = min(abs(v.x), abs(v.y));\n"
"    float high = max(abs(v.x), abs(v.y)) + 0.25 * max(r - len, 0.0);\n"
"    float s = dot(float2(low, high), float2(as_type<float>(0x3eb8d4feu), as_type<float>(0x3f239581u)));\n"
"    float k = s != 0 ? low / s : 0.0;\n"
"    float poly = k * (k * k) * fma(k, fma(k, as_type<float>(0xbf09d53du), as_type<float>(0x3fac4a8cu)), as_type<float>(0xbf65b8bbu));\n"
"    return fma(poly, r, len);\n"
"}\n"
"static float shapeDistance(constant Outline &o, float2 position) {\n"
"    float3 h = float3(position, 1);\n"
"    float2 p = (float2(dot(o.toLocalX, h), dot(o.toLocalY, h)) - o.center) / o.unit;\n"
"    float2 q = abs(p) - o.halfSize;\n"
"    float inside = max(q.x, q.y);\n"
"    if (o.shape == 3) return length(max(q, 0.0)) + min(inside, 0.0) - o.radius;\n"
"    if (o.shape == 4) return cornerLength(max(q, 0.0), o.radius) + min(inside, 0.0) - o.radius;\n"
"    if (o.shape == 5) return length(p) - o.radius;\n"
"    if (o.shape == 10) {\n"
"        float continuous = cornerLength(max(q + o.radius, 0.0), o.radius) - o.radius;\n"
"        float2 c = q + o.cornerRadius;\n"
"        float circular = length(max(c, 0.0)) - o.cornerRadius;\n"
"        float w = saturate(dot(c * rsqrt(dot(c, c)), o.direction));\n"
"        return mix(continuous, circular, w * w);\n"
"    }\n"
"    return inside;\n"
"}\n"
// smoothstep over one filter width, in half precision as RenderBox does it
"static half edgeCoverage(float d, half width) {\n"
"    half h = width * 0.5h;\n"
"    half t = clamp((h - half(d)) / (h + h), 0.0h, 1.0h);\n"
"    return t * t * fma(t, -2.0h, 3.0h);\n"
"}\n"
"static half outlineCoverage(constant float4 *segments, constant Outline &o, float2 position) {\n"
"    float2 p = floor(position);\n"
"    if (o.shape == 0) {\n"
"        float sum = 0;\n"
"        for (uint i = o.start; i < o.start + o.count; ++i) sum += area(segments[i], p);\n"
"        float w = abs(sum);\n"
"        float c = o.rule == 1 ? 1 - abs(1 - fmod(w, 2.0)) : min(w, 1.0);\n"
"        return half(o.aliased ? step(0.5, c) : c);\n"
"    }\n"
"    if (o.shape == 12) {\n"
"        float nearest = INFINITY;\n"
"        for (uint i = o.start; i < o.start + o.count; ++i) {\n"
"            float2 from = segments[i].xy, along = segments[i].zw - from, at = position - from;\n"
"            float length2 = dot(along, along);\n"
"            if (length2 > 0) nearest = min(nearest, distance(at, along * saturate(dot(at, along) / length2)));\n"
"        }\n"
"        float d = nearest - o.radius;\n"
"        return o.aliased ? half(d < 0.5) : edgeCoverage(d, 1.0h);\n"
"    }\n"
"    if (o.shape == 1) {\n"
"        float3 h = float3(position, 1);\n"
"        float2 q = abs(float2(dot(o.toLocalX, h), dot(o.toLocalY, h)) - o.center) / o.unit - o.halfSize;\n"
"        return half(max(q.x, q.y) < 0);\n"
"    }\n"
"    float d = shapeDistance(o, position);\n"
"    if (o.shape == 11) {\n"
"        float3 h = float3(position, 1);\n"
"        float2 at = (float2(dot(o.toLocalX, h), dot(o.toLocalY, h)) - o.center) / o.unit;\n"
"        float2 width = fwidth(at);\n"
"        float2 covered = max(0.0, min(at + 0.5 * width, o.halfSize) - max(at - 0.5 * width, -o.halfSize));\n"
"        return half(saturate(covered.x * covered.y / (width.x * width.y)));\n"
"    }\n"
"    half width = half(fwidth(d));\n"
"    return o.aliased ? half(d < float(width * 0.5h)) : edgeCoverage(d, width);\n"
"}\n"
"static float3 toLinear(float3 c) { return select(pow((c + 0.055) / 1.055, 2.4), c / 12.92, c <= 0.04045); }\n"
// RenderBox's linear to sRGB: a table of 4096 half floats indexed by the top bits of the value.
"static half3 encode(half3 c, constant ushort *table) {\n"
"    ushort3 b = as_type<ushort3>(c);\n"
"    ushort3 i = (b & ushort3(0x7fff)) >> 3;\n"
"    ushort3 v = ushort3(table[i.x], table[i.y], table[i.z]);\n"
"    return as_type<half3>(ushort3((v & ushort3(0x7fff)) | (b & ushort3(0x8000))));\n"
"}\n"
"#define H(x) as_type<half>(ushort(x))\n"
"fragment half4 orb_fragment(float4 position [[position]], constant Uniforms &u [[buffer(0)]],\n"
"                            constant float4 *segments [[buffer(1)]], constant Stop *stops [[buffer(2)]],\n"
"                            constant ushort *table [[buffer(3)]],\n"
"                            texture2d<float> source [[texture(0)]], texture2d<float> mask [[texture(1)]]) {\n"
"    float2 pixel = floor(position.xy);\n"
"    half coverage = 1;\n"
"    for (uint i = 0; i < u.outlineCount; ++i) coverage *= outlineCoverage(segments, u.outlines[i], position.xy);\n"
"    if (u.hasMask) coverage *= half(mask.read(uint2(pixel)).a);\n"
"    if (coverage <= 0) return half4(0);\n"
"    if (u.kind == 3) return half4(source.read(uint2(pixel))) * (coverage * half(u.alpha));\n"
"    half4 color = half4(u.color);\n"
"    if (u.kind != 0) {\n"
"        float3 h = float3(position.xy, 1);\n"
"        float2 g = float2(dot(u.toGradientX, h), dot(u.toGradientY, h)) - u.gradientStart;\n"
"        float position1 = u.kind == 1 ? dot(g, u.gradientDelta) / dot(u.gradientDelta, u.gradientDelta)\n"
"                                      : (length(g) - u.startRadius) / (u.endRadius - u.startRadius);\n"
"        half t = saturate(half(position1));\n"
"        color = half4(stops[0].color);\n"
"        for (uint i = 1; i < u.stopCount; ++i) {\n"
"            half from = half(stops[i - 1].location), to = half(stops[i].location);\n"
"            if (t >= from) color = mix(half4(stops[i - 1].color), half4(stops[i].color),\n"
"                                       to > from ? saturate((t - from) / (to - from)) : 1.0h);\n"
"        }\n"
"        if (u.interpolation != 0) {\n"
"            color = color.a > H(0x1419) ? half4(color.rgb / color.a, color.a) : half4(0);\n"
"            if (u.interpolation == 2) {\n"
// the cube roots of the cone responses (Oklab's l', m', s') back to linear sRGB
"                half3 c = color.rgb * color.rgb;\n"
"                c = color.rgb * c;\n"
"                half3 rgb = fma(half3(c.x), half3(H(0x4414), H(0xBD13), H(0x9C4C)),\n"
"                                half3(c.y) * half3(H(0xC29E), H(0x4138), H(0xB9A1)));\n"
"                color.rgb = fma(half3(c.z), half3(H(0x3364), H(0xB576), H(0x3ED5)), rgb);\n"
"            }\n"
"            if (!u.linearOutput) color.rgb = encode(color.rgb, table);\n"
"            color.rgb *= color.a;\n"
"        }\n"
"    }\n"
"    return color * coverage;\n"
"}\n";

#pragma mark - Flattening

typedef struct {
    __unsafe_unretained NSMutableData *segments;
    CGAffineTransform transform;
    CGPoint current, first;
    CGRect bounds;
    BOOL stroke;
} ORBFlatten;

static void addLine(ORBFlatten *f, CGPoint to) {
    simd_float4 segment = { (float)f->current.x, (float)f->current.y, (float)to.x, (float)to.y };
    // Horizontal lines cover no area; a stroke needs them.
    if (segment.y != segment.w || (f->stroke && segment.x != segment.z)) {
        [f->segments appendBytes:&segment length:sizeof(segment)];
    }
    f->current = to;
}

static CGPoint mix(CGPoint a, CGPoint b, CGFloat t) {
    return CGPointMake(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t);
}

// The centre line of a stroke, flattened as RB::Stroke::Flattener does it: n segments uniform in the curve
// parameter, n = ceil(sqrt(3 * L)), L the larger second difference of the control points in pixels (taken
// component by component).  The chords lie inside the curve, so the count shows in the pixels.
static void addStrokeCubic(ORBFlatten *f, CGPoint a, CGPoint b, CGPoint c, CGPoint d) {
    CGFloat x = MAX(fabs(c.x - 2 * b.x + a.x), fabs(d.x - 2 * c.x + b.x));
    CGFloat y = MAX(fabs(c.y - 2 * b.y + a.y), fabs(d.y - 2 * c.y + b.y));
    float steps = ceilf(sqrtf(3 * (float)hypot(x, y)));
    int n = steps >= 2 ? (int)MIN(steps, 1024.0f) : 1;
    for (int i = 1; i < n; ++i) {
        CGFloat t = (CGFloat)i / n, u = 1 - t;
        addLine(f, CGPointMake(u * u * u * a.x + 3 * u * u * t * b.x + 3 * u * t * t * c.x + t * t * t * d.x,
                               u * u * u * a.y + 3 * u * u * t * b.y + 3 * u * t * t * c.y + t * t * t * d.y));
    }
    addLine(f, d);
}

// De Casteljau subdivision until the control points are within 0.02 px of the chord.
static void addCubic(ORBFlatten *f, CGPoint a, CGPoint b, CGPoint c, CGPoint d, int depth) {
    CGFloat error = MAX(hypot(b.x - (2 * a.x + d.x) / 3, b.y - (2 * a.y + d.y) / 3),
                        hypot(c.x - (a.x + 2 * d.x) / 3, c.y - (a.y + 2 * d.y) / 3));
    if (error <= 0.02 || depth >= 12) {
        addLine(f, d);
        return;
    }
    CGPoint ab = mix(a, b, 0.5), bc = mix(b, c, 0.5), cd = mix(c, d, 0.5);
    CGPoint abc = mix(ab, bc, 0.5), bcd = mix(bc, cd, 0.5), m = mix(abc, bcd, 0.5);
    addCubic(f, a, ab, abc, m, depth + 1);
    addCubic(f, m, bcd, cd, d, depth + 1);
}

static void flattenElement(void *info, const CGPathElement *element) {
    ORBFlatten *f = info;
    CGPoint p[3];
    int count = element->type == kCGPathElementAddCurveToPoint ? 3
        : element->type == kCGPathElementAddQuadCurveToPoint ? 2
        : element->type == kCGPathElementCloseSubpath ? 0 : 1;
    for (int i = 0; i < count; ++i) {
        p[i] = CGPointApplyAffineTransform(element->points[i], f->transform);
        f->bounds = CGRectUnion(f->bounds, (CGRect){ p[i], CGSizeZero });
    }
    switch (element->type) {
    case kCGPathElementMoveToPoint:
        // Filling closes every subpath.
        if (!f->stroke) {
            addLine(f, f->first);
        }
        f->current = f->first = p[0];
        break;
    case kCGPathElementAddLineToPoint:
        addLine(f, p[0]);
        break;
    case kCGPathElementAddQuadCurveToPoint:
        if (f->stroke) {
            addStrokeCubic(f, f->current, mix(f->current, p[0], 2.0 / 3), mix(p[1], p[0], 2.0 / 3), p[1]);
        } else {
            addCubic(f, f->current, mix(f->current, p[0], 2.0 / 3), mix(p[1], p[0], 2.0 / 3), p[1], 0);
        }
        break;
    case kCGPathElementAddCurveToPoint:
        if (f->stroke) {
            addStrokeCubic(f, f->current, p[0], p[1], p[2]);
        } else {
            addCubic(f, f->current, p[0], p[1], p[2], 0);
        }
        break;
    case kCGPathElementCloseSubpath:
        addLine(f, f->first);
        break;
    }
}

// Appends the outline of path, in pixels, and returns its bounds.
static CGRect addOutline(NSMutableData *segments, CGPathRef path, CGAffineTransform transform,
                         BOOL eoFill, BOOL antialiased, ORBMetalOutline *outline) {
    ORBFlatten f = { segments, transform, CGPointZero, CGPointZero, CGRectNull, NO };
    outline->start = (uint32_t)(segments.length / sizeof(simd_float4));
    CGPathApply(path, &f, flattenElement);
    addLine(&f, f.first);
    outline->count = (uint32_t)(segments.length / sizeof(simd_float4)) - outline->start;
    outline->rule = eoFill ? 1 : 0;
    outline->aliased = antialiased ? 0 : 1;
    return f.bounds;
}

// Whether a transform scales equally in every direction, so that a line keeps one width.
static BOOL isSimilarity(CGAffineTransform t) {
    CGFloat scale = hypot(t.a, t.b), tolerance = 1e-6 * MAX(1, scale);
    return fabs(hypot(t.c, t.d) - scale) <= tolerance && fabs(t.a * t.c + t.b * t.d) <= tolerance * scale;
}

// The centre line of a stroke, in pixels; returns the bounds of the stroke and its antialiased edge.
static CGRect addStroke(NSMutableData *segments, _ORBGeometry *geometry, CGAffineTransform transform, ORBMetalOutline *outline) {
    ORBFlatten f = { segments, transform, CGPointZero, CGPointZero, CGRectNull, YES };
    outline->start = (uint32_t)(segments.length / sizeof(simd_float4));
    CGPathApply(geometry->_centerline, &f, flattenElement);
    outline->count = (uint32_t)(segments.length / sizeof(simd_float4)) - outline->start;
    outline->shape = ORBMetalShapeStroke;
    outline->aliased = geometry->_antialiased ? 0 : 1;
    outline->radius = (float)(geometry->_lineWidth / 2 * hypot(transform.a, transform.b));
    return CGRectInset(f.bounds, -outline->radius - 1, -outline->radius - 1);
}

// A shape drawn from its formula, chosen as RB::Coverage::Primitive::set_globals chooses; returns its bounds.
static CGRect addPrimitive(_ORBGeometry *geometry, CGAffineTransform transform, ORBMetalOutline *outline) {
    CGRect rect = geometry->_rect;
    CGFloat w = rect.size.width, h = rect.size.height, radius = geometry->_radius;
    CGRect device = CGRectApplyAffineTransform(rect, transform);
    ORBMetalShape shape = ORBMetalShapeRect;
    if (geometry->_primitive == ORBPrimitiveCircle) {
        shape = ORBMetalShapeCircle;
    } else if (geometry->_primitive != ORBPrimitiveRect && radius >= 0.01) {
        shape = geometry->_primitive == ORBPrimitiveRoundedContinuous ? ORBMetalShapeContinuous : ORBMetalShapeRounded;
    }
    CGFloat halfWidth = w / 2, halfHeight = h / 2, extent = radius;
    CGPoint direction = CGPointZero;
    if (shape == ORBMetalShapeContinuous) {
        // RenderBox keeps the extent of the curve, 1.275 radii.  Where it does not fit beside the
        // straight edges, it blends the curve into a circle.
        extent = radius / 0.78431374;
        CGFloat x = (halfWidth - radius) / (extent * 0.41463917), y = (halfHeight - radius) / (extent * 0.41463917);
        if ((x < 1 && x > -0.0001) || (y < 1 && y > -0.0001)) {
            shape = ORBMetalShapeContinuousCapsule;
            direction = CGPointMake(1 - MIN(1, MAX(0, y)), 1 - MIN(1, MAX(0, x)));
        }
    }
    if (shape == ORBMetalShapeContinuous || shape == ORBMetalShapeRounded) {
        halfWidth -= extent;
        halfHeight -= extent;
    } else if (shape == ORBMetalShapeCircle) {
        halfWidth = halfHeight = 0;
    } else if (shape == ORBMetalShapeRect) {
        BOOL aligned = (transform.b == 0 && transform.c == 0) || (transform.a == 0 && transform.d == 0);
        CGFloat sides[] = { CGRectGetMinX(device), CGRectGetMinY(device), CGRectGetMaxX(device), CGRectGetMaxY(device) };
        for (int i = 0; i < 4; ++i) {
            aligned = aligned && fabs(sides[i] - round(sides[i])) <= 0.005;
        }
        CGFloat x = w * hypot(transform.a, transform.b), y = h * hypot(transform.c, transform.d);
        if (aligned) {
            shape = ORBMetalShapeIntegralRect;
        } else if (MIN(x * x, y * y) < 6.25) {
            shape = ORBMetalShapeSmallRect;
        }
    }
    // One unit is the height of the quad, the rectangle and a pixel on each side.
    CGFloat unit = h + 2 / hypot(transform.c, transform.d);
    CGAffineTransform inverse = CGAffineTransformInvert(transform);
    outline->shape = shape;
    outline->aliased = geometry->_antialiased ? 0 : 1;
    outline->unit = (float)unit;
    outline->halfSize = (simd_float2){ (float)(halfWidth / unit), (float)(halfHeight / unit) };
    outline->radius = (float)(extent / unit);
    outline->cornerRadius = (float)(radius / unit);
    outline->direction = (simd_float2){ (float)direction.x, (float)direction.y };
    outline->center = (simd_float2){ (float)CGRectGetMidX(rect), (float)CGRectGetMidY(rect) };
    outline->toLocalX = (simd_float3){ (float)inverse.a, (float)inverse.c, (float)inverse.tx };
    outline->toLocalY = (simd_float3){ (float)inverse.b, (float)inverse.d, (float)inverse.ty };
    return shape == ORBMetalShapeIntegralRect ? device : CGRectInset(device, -1, -1);
}

static uint16_t halfFromFloat(float value) {
    uint32_t x;
    memcpy(&x, &value, sizeof(x));
    uint32_t sign = (x >> 16) & 0x8000, magnitude = x & 0x7fffffff;
    if (magnitude < 0x38800000) {
        return (uint16_t)(sign | (uint32_t)rintf(fabsf(value) * 16777216.0f));
    }
    magnitude += 0x0fff + ((magnitude >> 13) & 1);
    return (uint16_t)(sign | ((magnitude - 0x38000000) >> 13));
}

// RB::Shader::Tables: entry i is the sRGB encoding of the middle of the eight half floats i covers.
static const uint16_t *srgbTable(void) {
    static uint16_t table[4096];
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        for (uint32_t i = 0; i < 4096; ++i) {
            uint32_t bits = (i << 3) | 4, exponent = bits >> 10, mantissa = bits & 0x3ff;
            float x = exponent ? ldexpf((float)(mantissa | 0x400), (int)exponent - 25) : ldexpf((float)mantissa, -24);
            float y = x <= 0.0031308f ? x * 12.92f : 1.055f * powf(x, 0.41666666f) - 0.055f;
            table[i] = halfFromFloat(y);
        }
        table[0] = 0;
        table[0x3c00 >> 3] = 0x3c00;
    });
    return table;
}

#pragma mark - Renderer

@implementation _ORBMetalRenderer {
    id<MTLDevice> _device;
    id<MTLRenderPipelineState> _pipeline;
    id<MTLTexture> _empty;
}

- (instancetype)initWithDevice:(id<MTLDevice>)device {
    self = [super init];
    if (!self) {
        return nil;
    }
    _device = device;
    _commandQueue = [device newCommandQueue];
    NSError *error = nil;
    id<MTLLibrary> library = [device newLibraryWithSource:shaderSource options:nil error:&error];
    MTLRenderPipelineDescriptor *descriptor = [[MTLRenderPipelineDescriptor alloc] init];
    descriptor.vertexFunction = [library newFunctionWithName:@"orb_vertex"];
    descriptor.fragmentFunction = [library newFunctionWithName:@"orb_fragment"];
    MTLRenderPipelineColorAttachmentDescriptor *color = descriptor.colorAttachments[0];
    color.pixelFormat = MTLPixelFormatRGBA8Unorm;
    // Premultiplied source over.
    color.blendingEnabled = YES;
    color.sourceRGBBlendFactor = color.sourceAlphaBlendFactor = MTLBlendFactorOne;
    color.destinationRGBBlendFactor = color.destinationAlphaBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
    if (library) {
        _pipeline = [device newRenderPipelineStateWithDescriptor:descriptor error:&error];
    }
    if (!_commandQueue || !_pipeline) {
        NSLog(@"OpenRenderBox: no Metal pipeline: %@", error);
        return nil;
    }
    _empty = [device newTextureWithDescriptor:[MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm width:1 height:1 mipmapped:NO]];
    return self;
}

- (id<MTLTexture>)textureWithWidth:(size_t)width height:(size_t)height {
    MTLTextureDescriptor *descriptor = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm width:width height:height mipmapped:NO];
    descriptor.usage = MTLTextureUsageRenderTarget | MTLTextureUsageShaderRead;
    size_t row = IOSurfaceAlignProperty(kIOSurfaceBytesPerRow, width * 4);
    IOSurfaceRef surface = IOSurfaceCreate((__bridge CFDictionaryRef)@{
        (__bridge NSString *)kIOSurfaceWidth: @(width),
        (__bridge NSString *)kIOSurfaceHeight: @(height),
        (__bridge NSString *)kIOSurfaceBytesPerElement: @4,
        (__bridge NSString *)kIOSurfaceBytesPerRow: @(row),
        (__bridge NSString *)kIOSurfacePixelFormat: @((uint32_t)'RGBA'),
    });
    if (!surface) {
        return nil;
    }
    descriptor.storageMode = MTLStorageModeManaged;
#if !TARGET_OS_OSX
    descriptor.storageMode = MTLStorageModeShared;
#endif
    id<MTLTexture> texture = [_device newTextureWithDescriptor:descriptor iosurface:surface plane:0];
    CFRelease(surface);
    return texture;
}

// Outline clips are intersected in the shader; a mask clip is rendered to a texture first.
- (void)encodeItems:(NSArray<_ORBItem *> *)items
          transform:(CGAffineTransform)transform
              clips:(NSArray<_ORBClip *> *)inheritedClips
            encoder:(id<MTLRenderCommandEncoder>)encoder
              masks:(NSMapTable<_ORBClip *, id<MTLTexture>> *)masks
             buffer:(id<MTLCommandBuffer>)buffer
             target:(id<MTLTexture>)target
             layers:(NSMapTable<_ORBItem *, id<MTLTexture>> *)layers {
    for (_ORBItem *item in items) {
        NSArray<_ORBClip *> *clips = inheritedClips;
        for (_ORBClip *clip in item->_clips) {
            // A clip is in the coordinates of its list: carry the transform down to the pixels.
            _ORBClip *placed = clip;
            if (clip->_path && !CGAffineTransformIsIdentity(transform)) {
                placed = [[_ORBClip alloc] init];
                placed->_path = CGPathCreateCopyByTransformingPath(clip->_path, &transform);
                placed->_eoFill = clip->_eoFill;
                placed->_antialiased = clip->_antialiased;
            }
            clips = [clips arrayByAddingObject:placed];
        }
        if (item->_blend != kCGBlendModeNormal) {
            ORBRasterUnimplemented("blend mode in the Metal renderer");
        }
        if (item->_geometry) {
            [self encodeShape:item transform:CGAffineTransformConcat(item->_ctm, transform) clips:clips encoder:encoder masks:masks target:target];
        } else if (item->_layer) {
            id<MTLTexture> layer = [layers objectForKey:item];
            if (layer) {
                [self encodeTexture:layer alpha:item->_alpha clips:clips encoder:encoder masks:masks target:target];
            }
        } else {
            [self encodeItems:item->_items transform:CGAffineTransformConcat(item->_ctm, transform) clips:clips
                      encoder:encoder masks:masks buffer:buffer target:target layers:layers];
        }
    }
}

// Fills in the clips and the mask of a draw; NO if nothing can show.
- (BOOL)addClips:(NSArray<_ORBClip *> *)clips uniforms:(ORBMetalUniforms *)u segments:(NSMutableData *)segments
           bounds:(CGRect *)bounds mask:(id<MTLTexture> *)mask masks:(NSMapTable<_ORBClip *, id<MTLTexture>> *)masks {
    for (_ORBClip *clip in clips) {
        if (clip->_mask) {
            if (*mask) {
                ORBRasterUnimplemented("more than one mask clip in the Metal renderer");
            }
            *mask = [masks objectForKey:clip];
            continue;
        }
        if (u->outlineCount == ORB_MAX_CLIPS + 1) {
            ORBRasterUnimplemented("more than eight clip paths in the Metal renderer");
            break;
        }
        CGRect box = addOutline(segments, clip->_path, CGAffineTransformIdentity, clip->_eoFill, clip->_antialiased, &u->outlines[u->outlineCount++]);
        *bounds = CGRectIntersection(*bounds, box);
    }
    return !CGRectIsNull(*bounds) && !CGRectIsEmpty(*bounds);
}

- (void)draw:(ORBMetalUniforms *)u bounds:(CGRect)bounds segments:(NSData *)segments stops:(NSData *)stops
      source:(id<MTLTexture>)source mask:(id<MTLTexture>)mask encoder:(id<MTLRenderCommandEncoder>)encoder target:(id<MTLTexture>)target {
    u->viewport = (simd_float2){ (float)target.width, (float)target.height };
    CGRect quad = CGRectIntersection(CGRectIntegral(bounds), CGRectMake(0, 0, target.width, target.height));
    if (CGRectIsNull(quad) || CGRectIsEmpty(quad)) {
        return;
    }
    u->quadMin = (simd_float2){ (float)CGRectGetMinX(quad), (float)CGRectGetMinY(quad) };
    u->quadMax = (simd_float2){ (float)CGRectGetMaxX(quad), (float)CGRectGetMaxY(quad) };
    u->hasMask = mask != nil;
    static const uint16_t indices[6] = { 0, 1, 2, 2, 1, 3 };
    id<MTLBuffer> indexBuffer = [_device newBufferWithBytes:indices length:sizeof(indices) options:MTLResourceStorageModeShared];
    simd_float4 none = { 0, 0, 0, 0 };
    ORBMetalStop noStop = { { 0, 0, 0, 0 }, 0 };
    id<MTLBuffer> segmentBuffer = segments.length
        ? [_device newBufferWithBytes:segments.bytes length:segments.length options:MTLResourceStorageModeShared]
        : [_device newBufferWithBytes:&none length:sizeof(none) options:MTLResourceStorageModeShared];
    id<MTLBuffer> stopBuffer = stops.length
        ? [_device newBufferWithBytes:stops.bytes length:stops.length options:MTLResourceStorageModeShared]
        : [_device newBufferWithBytes:&noStop length:sizeof(noStop) options:MTLResourceStorageModeShared];
    [encoder setRenderPipelineState:_pipeline];
    [encoder setVertexBytes:u length:sizeof(*u) atIndex:0];
    [encoder setFragmentBytes:u length:sizeof(*u) atIndex:0];
    [encoder setFragmentBuffer:segmentBuffer offset:0 atIndex:1];
    [encoder setFragmentBuffer:stopBuffer offset:0 atIndex:2];
    [encoder setFragmentBytes:srgbTable() length:4096 * sizeof(uint16_t) atIndex:3];
    [encoder setFragmentTexture:source ?: _empty atIndex:0];
    [encoder setFragmentTexture:mask ?: _empty atIndex:1];
    [encoder drawIndexedPrimitives:MTLPrimitiveTypeTriangle indexCount:6 indexType:MTLIndexTypeUInt16 indexBuffer:indexBuffer indexBufferOffset:0];
}

- (void)encodeShape:(_ORBItem *)item transform:(CGAffineTransform)transform clips:(NSArray<_ORBClip *> *)clips
            encoder:(id<MTLRenderCommandEncoder>)encoder masks:(NSMapTable<_ORBClip *, id<MTLTexture>> *)masks
             target:(id<MTLTexture>)target {
    ORBMetalUniforms u = {0};
    NSMutableData *segments = [NSMutableData data];
    NSMutableData *stops = [NSMutableData data];
    CGRect bounds = CGRectMake(0, 0, target.width, target.height);
    _ORBGeometry *geometry = item->_geometry;
    if (!geometry->_infinite) {
        ORBMetalOutline *outline = &u.outlines[u.outlineCount++];
        CGRect box = geometry->_primitive != ORBPrimitiveNone ? addPrimitive(geometry, transform, outline)
            : geometry->_smoothStroke && isSimilarity(transform) ? addStroke(segments, geometry, transform, outline)
            : addOutline(segments, geometry->_path, transform, geometry->_eoFill, geometry->_antialiased, outline);
        bounds = CGRectIntersection(bounds, box);
    }
    id<MTLTexture> mask = nil;
    if (![self addClips:clips uniforms:&u segments:segments bounds:&bounds mask:&mask masks:masks]) {
        return;
    }
    _ORBPaint *paint = item->_paint;
    u.alpha = (float)item->_alpha;
    u.kind = (uint32_t)paint->_kind;
    float alpha = paint->_color.alpha * u.alpha;
    u.color = (simd_float4){ paint->_color.red * alpha, paint->_color.green * alpha, paint->_color.blue * alpha, alpha };
    id<MTLTexture> source = nil;
    if (paint->_kind == ORBPaintKindImage) {
        source = [self textureWithPaint:paint transform:transform space:item->_space width:target.width height:target.height];
        if (!source) {
            return;
        }
    } else if (paint->_kind != ORBPaintKindColor) {
        ORBInterpolationSpace interpolation = ORBRasterInterpolationSpace(paint->_flags, item->_space);
        const ORBColor *colors = paint->_colors.bytes;
        const CGFloat *locations = paint->_locations.bytes;
        u.stopCount = (uint32_t)(paint->_colors.length / sizeof(ORBColor));
        u.interpolation = interpolation;
        u.linearOutput = item->_space == ORBColorSpaceLinearSRGB || item->_space == ORBColorSpaceLinearDisplayP3;
        for (uint32_t i = 0; i < u.stopCount; ++i) {
            ORBColor c = ORBRasterStopColor(colors[i], interpolation == ORBInterpolationSpaceWorking
                                            ? interpolation : ORBInterpolationSpaceLinear, item->_space);
            if (interpolation == ORBInterpolationSpaceOklab) {
                // RenderBox interpolates the cube roots of the cone responses, which is Oklab through a matrix.
                float l = cbrtf(0.4122214708f * c.red + 0.5363325363f * c.green + 0.0514459929f * c.blue);
                float m = cbrtf(0.2119034982f * c.red + 0.6806995451f * c.green + 0.1073969566f * c.blue);
                float s = cbrtf(0.0883024619f * c.red + 0.2817188376f * c.green + 0.6299787005f * c.blue);
                c = (ORBColor){ l, m, s, c.alpha };
            }
            float a = c.alpha * u.alpha;
            ORBMetalStop stop = { { c.red * a, c.green * a, c.blue * a, a }, (float)locations[i] };
            [stops appendBytes:&stop length:sizeof(stop)];
        }
        CGAffineTransform inverse = CGAffineTransformInvert(CGAffineTransformConcat(paint->_transform, transform));
        u.toGradientX = (simd_float3){ (float)inverse.a, (float)inverse.c, (float)inverse.tx };
        u.toGradientY = (simd_float3){ (float)inverse.b, (float)inverse.d, (float)inverse.ty };
        u.gradientStart = (simd_float2){ (float)paint->_start.x, (float)paint->_start.y };
        u.gradientDelta = (simd_float2){ (float)(paint->_end.x - paint->_start.x), (float)(paint->_end.y - paint->_start.y) };
        u.startRadius = (float)paint->_startRadius;
        u.endRadius = (float)paint->_endRadius;
        if (paint->_kind == ORBPaintKindRadial && !CGPointEqualToPoint(paint->_start, paint->_end)) {
            ORBRasterUnimplemented("radial gradient with two centres in the Metal renderer");
        }
    }
    [self draw:&u bounds:bounds segments:segments stops:stops source:source mask:mask encoder:encoder target:target];
}

// An image paint, drawn by CoreGraphics at the size of the target; the shape's coverage is applied by the shader.
- (id<MTLTexture>)textureWithPaint:(_ORBPaint *)paint transform:(CGAffineTransform)transform space:(ORBColorSpace)space
                             width:(size_t)width height:(size_t)height {
    CGColorSpaceRef colorSpace = ORBRasterCopyColorSpace(space);
    CGContextRef context = CGBitmapContextCreate(NULL, width, height, 8, width * 4, colorSpace, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(colorSpace);
    if (!context) {
        return nil;
    }
    CGContextTranslateCTM(context, 0, height);
    CGContextScaleCTM(context, 1, -1);
    CGContextConcatCTM(context, transform);
    [paint drawInContext:context colorSpace:space];
    MTLTextureDescriptor *descriptor = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm width:width height:height mipmapped:NO];
    id<MTLTexture> texture = [_device newTextureWithDescriptor:descriptor];
    [texture replaceRegion:MTLRegionMake2D(0, 0, width, height) mipmapLevel:0 withBytes:CGBitmapContextGetData(context) bytesPerRow:width * 4];
    CGContextRelease(context);
    return texture;
}

- (void)encodeTexture:(id<MTLTexture>)source alpha:(CGFloat)alpha clips:(NSArray<_ORBClip *> *)clips
              encoder:(id<MTLRenderCommandEncoder>)encoder masks:(NSMapTable<_ORBClip *, id<MTLTexture>> *)masks
               target:(id<MTLTexture>)target {
    ORBMetalUniforms u = {0};
    NSMutableData *segments = [NSMutableData data];
    CGRect bounds = CGRectMake(0, 0, target.width, target.height);
    id<MTLTexture> mask = nil;
    if (![self addClips:clips uniforms:&u segments:segments bounds:&bounds mask:&mask masks:masks]) {
        return;
    }
    u.alpha = (float)alpha;
    u.kind = 3;
    [self draw:&u bounds:bounds segments:segments stops:[NSData data] source:source mask:mask encoder:encoder target:target];
}

// Renders items to a new texture: first the layers and masks they use (one pass each), then themselves.
- (id<MTLTexture>)renderItems:(NSArray<_ORBItem *> *)items transform:(CGAffineTransform)transform
                         width:(size_t)width height:(size_t)height buffer:(id<MTLCommandBuffer>)buffer {
    id<MTLTexture> target = [self textureWithWidth:width height:height];
    if (!target) {
        return nil;
    }
    NSMapTable *masks = [NSMapTable strongToStrongObjectsMapTable];
    NSMapTable *layers = [NSMapTable strongToStrongObjectsMapTable];
    [self prepareItems:items transform:transform width:width height:height buffer:buffer masks:masks layers:layers];
    MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor renderPassDescriptor];
    pass.colorAttachments[0].texture = target;
    pass.colorAttachments[0].loadAction = MTLLoadActionClear;
    pass.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0);
    pass.colorAttachments[0].storeAction = MTLStoreActionStore;
    id<MTLRenderCommandEncoder> encoder = [buffer renderCommandEncoderWithDescriptor:pass];
    [self encodeItems:items transform:transform clips:@[] encoder:encoder masks:masks buffer:buffer target:target layers:layers];
    [encoder endEncoding];
    return target;
}

- (void)prepareItems:(NSArray<_ORBItem *> *)items transform:(CGAffineTransform)transform width:(size_t)width
              height:(size_t)height buffer:(id<MTLCommandBuffer>)buffer masks:(NSMapTable *)masks layers:(NSMapTable *)layers {
    for (_ORBItem *item in items) {
        for (_ORBClip *clip in item->_clips) {
            if (!clip->_mask) {
                continue;
            }
            if (clip->_inverse || clip->_alpha != 1) {
                ORBRasterUnimplemented("inverse or translucent mask clip in the Metal renderer");
            }
            id<MTLTexture> texture = [self renderItems:clip->_mask transform:transform width:width height:height buffer:buffer];
            if (texture) {
                [masks setObject:texture forKey:clip];
            }
        }
        if (item->_geometry) {
            continue;
        }
        CGAffineTransform inner = CGAffineTransformConcat(item->_ctm, transform);
        if (item->_layer) {
            id<MTLTexture> texture = [self renderItems:item->_items transform:inner width:width height:height buffer:buffer];
            if (texture) {
                [layers setObject:texture forKey:item];
            }
        } else {
            [self prepareItems:item->_items transform:inner width:width height:height buffer:buffer masks:masks layers:layers];
        }
    }
}

- (CGImageRef)createImageWithList:(ORBDisplayList *)list width:(size_t)width height:(size_t)height {
    id<MTLCommandBuffer> buffer = [_commandQueue commandBuffer];
    id<MTLTexture> target = [self renderItems:[list _orb_state]->_ops transform:CGAffineTransformIdentity
                                        width:width height:height buffer:buffer];
    if (!target) {
        return NULL;
    }
#if TARGET_OS_OSX
    id<MTLBlitCommandEncoder> blit = [buffer blitCommandEncoder];
    [blit synchronizeResource:target];
    [blit endEncoding];
#endif
    [buffer commit];
    [buffer waitUntilCompleted];
    if (buffer.status != MTLCommandBufferStatusCompleted) {
        NSLog(@"OpenRenderBox: render failed: %@", buffer.error);
        return NULL;
    }
    NSMutableData *pixels = [NSMutableData dataWithLength:width * height * 4];
    [target getBytes:pixels.mutableBytes bytesPerRow:width * 4 fromRegion:MTLRegionMake2D(0, 0, width, height) mipmapLevel:0];
    return ORBRasterCreateImage(pixels, width, height, list.defaultColorSpace);
}

@end

#endif /* ORB_OBJC_FOUNDATION */
