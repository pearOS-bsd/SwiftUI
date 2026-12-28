//
//  ORBMetal.m
//  OpenRenderBox
//
//  Added for pearOS (BSD-2-Clause).
//
//  RenderBox draws an ImageRenderer image on the GPU: an IOSurface backed texture, render passes with
//  indexed quads, and a CGImage over the result.  This renderer does the same with shaders of our own.
//  Coverage is the exact area of the flattened path inside each pixel, computed in the fragment shader.

#include <Render/Private/_ORBMetal.h>

#if ORB_OBJC_FOUNDATION

#import <IOSurface/IOSurface.h>
#include <simd/simd.h>

// Keep in step with the shader source below.
#define ORB_MAX_CLIPS 8

typedef struct {
    uint32_t start, count, rule;    // segments of one outline; rule 0 non-zero, 1 even-odd
    uint32_t aliased;
} ORBMetalOutline;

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
"struct Outline { uint start, count, rule, aliased; };\n"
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
"static float outlineCoverage(constant float4 *segments, Outline o, float2 p) {\n"
"    float sum = 0;\n"
"    for (uint i = o.start; i < o.start + o.count; ++i) sum += area(segments[i], p);\n"
"    float w = abs(sum);\n"
"    float c = o.rule == 1 ? 1 - abs(1 - fmod(w, 2.0)) : min(w, 1.0);\n"
"    return o.aliased ? step(0.5, c) : c;\n"
"}\n"
"static float3 toLinear(float3 c) { return select(pow((c + 0.055) / 1.055, 2.4), c / 12.92, c <= 0.04045); }\n"
"static float3 fromLinear(float3 c) { return select(1.055 * pow(c, 1.0 / 2.4) - 0.055, c * 12.92, c <= 0.0031308); }\n"
"fragment float4 orb_fragment(float4 position [[position]], constant Uniforms &u [[buffer(0)]],\n"
"                             constant float4 *segments [[buffer(1)]], constant Stop *stops [[buffer(2)]],\n"
"                             texture2d<float> source [[texture(0)]], texture2d<float> mask [[texture(1)]]) {\n"
"    float2 pixel = floor(position.xy);\n"
"    float coverage = u.alpha;\n"
"    for (uint i = 0; i < u.outlineCount; ++i) coverage *= outlineCoverage(segments, u.outlines[i], pixel);\n"
"    if (u.hasMask) coverage *= mask.read(uint2(pixel)).a;\n"
"    if (coverage <= 0) return float4(0);\n"
"    if (u.kind == 3) return source.read(uint2(pixel)) * coverage;\n"
"    float4 color = u.color;\n"
"    if (u.kind != 0) {\n"
"        float3 h = float3(position.xy, 1);\n"
"        float2 g = float2(dot(u.toGradientX, h), dot(u.toGradientY, h)) - u.gradientStart;\n"
"        float t = u.kind == 1 ? dot(g, u.gradientDelta) / dot(u.gradientDelta, u.gradientDelta)\n"
"                              : (length(g) - u.startRadius) / (u.endRadius - u.startRadius);\n"
"        color = stops[0].color;\n"
"        for (uint i = 1; i < u.stopCount; ++i) {\n"
"            float from = stops[i - 1].location, to = stops[i].location;\n"
"            if (t >= from) color = mix(stops[i - 1].color, stops[i].color,\n"
"                                       to > from ? clamp((t - from) / (to - from), 0.0, 1.0) : 1.0);\n"
"        }\n"
"        if (u.interpolation == 2) {\n"
"            float3 lms = float3(color.x + 0.3963377774 * color.y + 0.2158037573 * color.z,\n"
"                                color.x - 0.1055613458 * color.y - 0.0638541728 * color.z,\n"
"                                color.x - 0.0894841775 * color.y - 1.2914855480 * color.z);\n"
"            lms = lms * lms * lms;\n"
"            color.rgb = float3(dot(lms, float3(4.0767416621, -3.3077115913, 0.2309699292)),\n"
"                               dot(lms, float3(-1.2684380046, 2.6097574011, -0.3413193965)),\n"
"                               dot(lms, float3(-0.0041960863, -0.7034186147, 1.6956082842)));\n"
"        }\n"
"        if (u.interpolation != 0 && !u.linearOutput) color.rgb = fromLinear(saturate(color.rgb));\n"
"    }\n"
"    float a = color.a * coverage;\n"
"    return float4(color.rgb * a, a);\n"
"}\n";

#pragma mark - Flattening

typedef struct {
    __unsafe_unretained NSMutableData *segments;
    CGAffineTransform transform;
    CGPoint current, first;
    CGRect bounds;
} ORBFlatten;

static void addLine(ORBFlatten *f, CGPoint to) {
    simd_float4 segment = { (float)f->current.x, (float)f->current.y, (float)to.x, (float)to.y };
    if (segment.y != segment.w) {
        [f->segments appendBytes:&segment length:sizeof(segment)];
    }
    f->current = to;
}

static CGPoint mix(CGPoint a, CGPoint b, CGFloat t) {
    return CGPointMake(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t);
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
        addLine(f, f->first);
        f->current = f->first = p[0];
        break;
    case kCGPathElementAddLineToPoint:
        addLine(f, p[0]);
        break;
    case kCGPathElementAddQuadCurveToPoint:
        addCubic(f, f->current, mix(f->current, p[0], 2.0 / 3), mix(p[1], p[0], 2.0 / 3), p[1], 0);
        break;
    case kCGPathElementAddCurveToPoint:
        addCubic(f, f->current, p[0], p[1], p[2], 0);
        break;
    case kCGPathElementCloseSubpath:
        addLine(f, f->first);
        break;
    }
}

// Appends the outline of path, in pixels, and returns its bounds.
static CGRect addOutline(NSMutableData *segments, CGPathRef path, CGAffineTransform transform,
                         BOOL eoFill, BOOL antialiased, ORBMetalOutline *outline) {
    ORBFlatten f = { segments, transform, CGPointZero, CGPointZero, CGRectNull };
    outline->start = (uint32_t)(segments.length / sizeof(simd_float4));
    CGPathApply(path, &f, flattenElement);
    addLine(&f, f.first);
    outline->count = (uint32_t)(segments.length / sizeof(simd_float4)) - outline->start;
    outline->rule = eoFill ? 1 : 0;
    outline->aliased = antialiased ? 0 : 1;
    return f.bounds;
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
        CGRect box = addOutline(segments, geometry->_path, transform, geometry->_eoFill, geometry->_antialiased, &u.outlines[u.outlineCount++]);
        bounds = CGRectIntersection(bounds, box);
    }
    id<MTLTexture> mask = nil;
    if (![self addClips:clips uniforms:&u segments:segments bounds:&bounds mask:&mask masks:masks]) {
        return;
    }
    _ORBPaint *paint = item->_paint;
    u.alpha = (float)item->_alpha;
    u.kind = (uint32_t)paint->_kind;
    u.color = (simd_float4){ paint->_color.red, paint->_color.green, paint->_color.blue, paint->_color.alpha };
    if (paint->_kind != ORBPaintKindColor) {
        ORBInterpolationSpace interpolation = ORBRasterInterpolationSpace(paint->_flags, item->_space);
        const ORBColor *colors = paint->_colors.bytes;
        const CGFloat *locations = paint->_locations.bytes;
        u.stopCount = (uint32_t)(paint->_colors.length / sizeof(ORBColor));
        u.interpolation = interpolation;
        u.linearOutput = item->_space == ORBColorSpaceLinearSRGB || item->_space == ORBColorSpaceLinearDisplayP3;
        for (uint32_t i = 0; i < u.stopCount; ++i) {
            ORBColor c = ORBRasterStopColor(colors[i], interpolation, item->_space);
            ORBMetalStop stop = { { c.red, c.green, c.blue, c.alpha }, (float)locations[i] };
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
    [self draw:&u bounds:bounds segments:segments stops:stops source:nil mask:mask encoder:encoder target:target];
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
