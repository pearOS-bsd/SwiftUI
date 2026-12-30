//
//  ORBRaster.m
//  OpenRenderBox
//
//  Added for pearOS (BSD-2-Clause).

#include <Render/Private/_ORBRaster.h>

#if ORB_OBJC_FOUNDATION

#include <stdio.h>
#include <string.h>

void ORBRasterUnimplemented(const char *name) {
    static NSMutableSet<NSString *> *seen;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        seen = [[NSMutableSet alloc] init];
    });
    @synchronized(seen) {
        NSString *key = @(name);
        if (![seen containsObject:key]) {
            [seen addObject:key];
            fprintf(stderr, "OpenRenderBox: not implemented: %s\n", name);
        }
    }
}

CGColorSpaceRef ORBRasterCopyColorSpace(ORBColorSpace space) {
    CFStringRef name;
    switch (space) {
    case ORBColorSpaceLinearSRGB: name = kCGColorSpaceExtendedLinearSRGB; break;
    case ORBColorSpaceDisplayP3: name = kCGColorSpaceDisplayP3; break;
    case ORBColorSpaceLinearDisplayP3: name = kCGColorSpaceExtendedLinearDisplayP3; break;
    default: name = kCGColorSpaceSRGB; break;
    }
    return CGColorSpaceCreateWithName(name);
}

CGColorSpaceRef ORBRasterCopyPaintColorSpace(ORBColorSpace space) {
    return space == ORBColorSpaceSRGB ? CGColorSpaceCreateWithName(kCGColorSpaceExtendedSRGB) : ORBRasterCopyColorSpace(space);
}

ORBInterpolationSpace ORBRasterInterpolationSpace(ORBGradientFlags flags, ORBColorSpace space) {
    BOOL linearSpace = space == ORBColorSpaceLinearSRGB || space == ORBColorSpaceLinearDisplayP3;
    switch (flags & ORBGradientFlagsPerceptualColor) {
    case ORBGradientFlagsPerceptualColor: return ORBInterpolationSpaceOklab;
    case ORBGradientFlagsLinearColor: return linearSpace ? ORBInterpolationSpaceWorking : ORBInterpolationSpaceLinear;
    default: return ORBInterpolationSpaceWorking;
    }
}

// Oklab: the public definition by Bjorn Ottosson, from linear sRGB.
ORBColor ORBRasterStopColor(ORBColor color, ORBInterpolationSpace interpolation, ORBColorSpace space) {
    if (interpolation == ORBInterpolationSpaceWorking) {
        return color;
    }
    if (space != ORBColorSpaceLinearSRGB && space != ORBColorSpaceLinearDisplayP3) {
        color = ORBColorToLinear(color);
    }
    if (interpolation == ORBInterpolationSpaceLinear) {
        return color;
    }
    float l = cbrtf(0.4122214708f * color.red + 0.5363325363f * color.green + 0.0514459929f * color.blue);
    float m = cbrtf(0.2119034982f * color.red + 0.6806995451f * color.green + 0.1073969566f * color.blue);
    float s = cbrtf(0.0883024619f * color.red + 0.2817188376f * color.green + 0.6299787005f * color.blue);
    return (ORBColor){
        0.2104542553f * l + 0.7936177850f * m - 0.0040720468f * s,
        1.9779984951f * l - 2.4285922050f * m + 0.4505937099f * s,
        0.0259040371f * l + 0.7827717662f * m - 0.8086757660f * s,
        color.alpha,
    };
}

ORBColor ORBRasterColorFromOklab(ORBColor lab, ORBColorSpace space) {
    float l = lab.red + 0.3963377774f * lab.green + 0.2158037573f * lab.blue;
    float m = lab.red - 0.1055613458f * lab.green - 0.0638541728f * lab.blue;
    float s = lab.red - 0.0894841775f * lab.green - 1.2914855480f * lab.blue;
    l = l * l * l;
    m = m * m * m;
    s = s * s * s;
    ORBColor linear = {
        4.0767416621f * l - 3.3077115913f * m + 0.2309699292f * s,
        -1.2684380046f * l + 2.6097574011f * m - 0.3413193965f * s,
        -0.0041960863f * l - 0.7034186147f * m + 1.7076147010f * s,
        lab.alpha,
    };
    BOOL linearSpace = space == ORBColorSpaceLinearSRGB || space == ORBColorSpaceLinearDisplayP3;
    return linearSpace ? linear : ORBColorFromLinear(linear);
}

@implementation _ORBGeometry
- (instancetype)initWithPath:(CGPathRef)path {
    self = [super init];
    if (self) {
        _path = path ? CGPathCreateCopy(path) : NULL;
        _antialiased = YES;
    }
    return self;
}
- (void)dealloc {
    CGPathRelease(_path);
    CGPathRelease(_centerline);
}
@end

@implementation _ORBClip
- (void)dealloc {
    CGPathRelease(_path);
}
@end

@implementation _ORBState
@end

@implementation _ORBItem
@end

static void releaseData(void *info, const void *data, size_t size) {
    CFRelease(info);
}

CGImageRef ORBRasterCreateImage(NSData *pixels, size_t width, size_t height, ORBColorSpace space) {
    CGDataProviderRef provider = CGDataProviderCreateWithData((void *)CFBridgingRetain(pixels), pixels.bytes, pixels.length, releaseData);
    CGColorSpaceRef colorSpace = ORBRasterCopyColorSpace(space);
    CGImageRef image = CGImageCreate(width, height, 8, 32, width * 4, colorSpace,
        (CGBitmapInfo)kCGImageAlphaPremultipliedLast, provider, NULL, false, kCGRenderingIntentDefault);
    CGColorSpaceRelease(colorSpace);
    CGDataProviderRelease(provider);
    return image;
}

// An alpha mask of the current clip bounds, in device pixels, from the operations of a mask clip.
static void clipToMask(CGContextRef context, _ORBClip *clip) {
    CGAffineTransform toDevice = CGContextGetUserSpaceToDeviceSpaceTransform(context);
    CGRect device = CGRectIntegral(CGRectApplyAffineTransform(CGContextGetClipBoundingBox(context), toDevice));
    size_t width = (size_t)device.size.width, height = (size_t)device.size.height;
    if (CGRectIsInfinite(device) || width == 0 || height == 0 || width > 16384 || height > 16384) {
        CGContextClipToRect(context, CGRectZero);
        return;
    }
    size_t row = (width + 15) & ~(size_t)15;
    CGContextRef mask = CGBitmapContextCreate(NULL, width, height, 8, row, NULL, (CGBitmapInfo)kCGImageAlphaOnly);
    if (!mask) {
        CGContextClipToRect(context, CGRectZero);
        return;
    }
    CGContextTranslateCTM(mask, -device.origin.x, -device.origin.y);
    CGContextConcatCTM(mask, toDevice);
    ORBRasterReplay(clip->_mask, mask);

    // CGContextClipToMask takes the multiplier from the gray level of an image without alpha.
    uint8_t *bytes = CGBitmapContextGetData(mask);
    for (size_t i = 0; i < row * height; ++i) {
        CGFloat value = bytes[i] * clip->_alpha;
        uint8_t v = (uint8_t)lround(MIN(255.0, MAX(0.0, value)));
        bytes[i] = clip->_inverse ? 255 - v : v;
    }
    CFDataRef data = CFDataCreate(NULL, bytes, (CFIndex)(row * height));
    CGDataProviderRef provider = CGDataProviderCreateWithCFData(data);
    CGColorSpaceRef gray = CGColorSpaceCreateDeviceGray();
    CGImageRef image = CGImageCreate(width, height, 8, 8, row, gray, (CGBitmapInfo)kCGImageAlphaNone,
                                     provider, NULL, false, kCGRenderingIntentDefault);
    CGAffineTransform fromDevice = CGAffineTransformInvert(toDevice);
    CGContextConcatCTM(context, fromDevice);
    CGContextClipToMask(context, device, image);
    CGContextConcatCTM(context, toDevice);
    CGImageRelease(image);
    CGColorSpaceRelease(gray);
    CGDataProviderRelease(provider);
    CFRelease(data);
    CGContextRelease(mask);
}

static void applyClips(CGContextRef context, NSArray<_ORBClip *> *clips) {
    for (_ORBClip *clip in clips) {
        if (clip->_mask) {
            clipToMask(context, clip);
            continue;
        }
        CGContextSetShouldAntialias(context, clip->_antialiased);
        if (CGPathIsEmpty(clip->_path)) {
            CGContextClipToRect(context, CGRectZero);
            continue;
        }
        CGContextAddPath(context, clip->_path);
        if (clip->_eoFill) {
            CGContextEOClip(context);
        } else {
            CGContextClip(context);
        }
    }
    CGContextSetShouldAntialias(context, true);
}

// A flat colour is drawn as RenderBox draws it on a CGContext: CoreGraphics fills or strokes the shape
// itself (RB::Coverage::Primitive::fill: CGContextFillRect, an added ellipse or path; a stroke: the centre
// line with its width).
static void fillShape(_ORBItem *item, CGContextRef context) {
    _ORBGeometry *geometry = item->_geometry;
    CGColorSpaceRef colorSpace = ORBRasterCopyPaintColorSpace(item->_space);
    ORBColor c = item->_paint->_color;
    CGFloat components[4] = { c.red, c.green, c.blue, c.alpha };
    CGColorRef color = CGColorCreate(colorSpace, components);
    CGColorSpaceRelease(colorSpace);
    if (geometry->_centerline) {
        CGContextSetStrokeColorWithColor(context, color);
        CGContextSetLineWidth(context, geometry->_lineWidth);
        CGContextSetLineCap(context, geometry->_lineCap);
        CGContextSetLineJoin(context, geometry->_lineJoin);
        CGContextSetMiterLimit(context, geometry->_miterLimit);
        CGContextAddPath(context, geometry->_centerline);
        CGContextStrokePath(context);
    } else {
        CGContextSetFillColorWithColor(context, color);
        if (geometry->_primitive == ORBPrimitiveRect) {
            CGContextFillRect(context, geometry->_rect);
        } else {
            if (geometry->_primitive == ORBPrimitiveCircle) {
                CGContextAddEllipseInRect(context, geometry->_rect);
            } else {
                CGContextAddPath(context, geometry->_path);
            }
            CGContextDrawPath(context, geometry->_eoFill ? kCGPathEOFill : kCGPathFill);
        }
    }
    CGColorRelease(color);
}

static void replayShape(_ORBItem *item, CGContextRef context) {
    applyClips(context, item->_clips);
    CGContextConcatCTM(context, item->_ctm);
    CGContextSetAlpha(context, item->_alpha);
    CGContextSetBlendMode(context, item->_blend);
    _ORBGeometry *geometry = item->_geometry;
    CGContextSetShouldAntialias(context, geometry->_antialiased);
    if (!geometry->_infinite && item->_paint->_kind == ORBPaintKindColor) {
        fillShape(item, context);
        return;
    }
    if (!geometry->_infinite) {
        CGContextAddPath(context, geometry->_path);
        if (geometry->_eoFill) {
            CGContextEOClip(context);
        } else {
            CGContextClip(context);
        }
    }
    [item->_paint drawInContext:context colorSpace:item->_space];
}

void ORBRasterReplay(NSArray<_ORBItem *> *items, CGContextRef context) {
    for (_ORBItem *item in items) {
        CGContextSaveGState(context);
        if (item->_geometry) {
            replayShape(item, context);
        } else {
            applyClips(context, item->_clips);
            if (item->_layer) {
                CGContextSetAlpha(context, item->_alpha);
                CGContextSetBlendMode(context, item->_blend);
                CGContextBeginTransparencyLayer(context, NULL);
            }
            CGContextConcatCTM(context, item->_ctm);
            ORBRasterReplay(item->_items, context);
            if (item->_layer) {
                CGContextEndTransparencyLayer(context);
            }
        }
        CGContextRestoreGState(context);
    }
}

// ORBBlendMode and CGBlendMode number the modes 0...27 alike.
static CGBlendMode cgBlendMode(ORBBlendMode mode) {
    if (mode >= ORBBlendModeNormal && mode <= ORBBlendModePlusLighter) {
        return (CGBlendMode)mode;
    }
    ORBRasterUnimplemented("blend mode outside CGBlendMode");
    return kCGBlendModeNormal;
}

#pragma mark - States

static _ORBState *stateOf(ORBDrawingState state) {
    return (__bridge _ORBState *)(void *)state;
}

static _ORBState *copyState(_ORBState *source) {
    _ORBState *copy = [[_ORBState alloc] init];
    copy->_list = source->_list;
    copy->_ops = source->_ops;
    copy->_ctm = source->_ctm;
    copy->_clips = source->_clips;
    copy->_groupOnly = source->_groupOnly;
    copy->_replacements = source->_replacements;
    return copy;
}

ORBDrawingState ORBDrawingStateInit(ORBDrawingState source) {
    return (ORBDrawingState)CFBridgingRetain(copyState(stateOf(source)));
}

void ORBDrawingStateDestroy(ORBDrawingState state) {
    CFRelease(state);
}

ORBDisplayList *ORBDrawingStateGetDisplayList(ORBDrawingState state) {
    return stateOf(state)->_list;
}

ORBColorSpace ORBDrawingStateGetDefaultColorSpace(ORBDrawingState state) {
    return stateOf(state)->_list.defaultColorSpace;
}

CGAffineTransform ORBDrawingStateGetCTM(ORBDrawingState state) {
    return stateOf(state)->_ctm;
}

void ORBDrawingStateSetCTM(ORBDrawingState state, CGAffineTransform transform) {
    stateOf(state)->_ctm = transform;
}

void ORBDrawingStateConcatCTM(ORBDrawingState state, CGAffineTransform transform) {
    stateOf(state)->_ctm = CGAffineTransformConcat(transform, stateOf(state)->_ctm);
}

void ORBDrawingStateTranslateCTM(ORBDrawingState state, CGFloat x, CGFloat y) {
    stateOf(state)->_ctm = CGAffineTransformTranslate(stateOf(state)->_ctm, x, y);
}

void ORBDrawingStateScaleCTM(ORBDrawingState state, CGFloat x, CGFloat y) {
    stateOf(state)->_ctm = CGAffineTransformScale(stateOf(state)->_ctm, x, y);
}

void ORBDrawingStateRotateCTM(ORBDrawingState state, CGFloat radians) {
    stateOf(state)->_ctm = CGAffineTransformRotate(stateOf(state)->_ctm, radians);
}

CGRect ORBDrawingStateGetClipBoundingBox(ORBDrawingState state) {
    _ORBState *s = stateOf(state);
    CGRect box = s->_list.contentRect;
    if (CGRectIsEmpty(box)) {
        box = CGRectInfinite;
    }
    for (_ORBClip *clip in s->_clips) {
        if (clip->_path) {
            box = CGRectIntersection(box, CGPathGetBoundingBox(clip->_path));
        }
    }
    if (CGRectIsInfinite(box) || CGRectIsNull(box)) {
        return box;
    }
    return CGRectApplyAffineTransform(box, CGAffineTransformInvert(s->_ctm));
}

#pragma mark - Clips

static void addClip(_ORBState *state, _ORBClip *clip) {
    state->_clips = state->_clips ? [state->_clips arrayByAddingObject:clip] : @[clip];
}

void ORBDrawingStateClipShape(ORBDrawingState state, ORBShape *shape, uint32_t mode) {
    ORBDrawingStateClipShape2(state, shape, 1.0f, mode);
}

void ORBDrawingStateClipShape2(ORBDrawingState state, ORBShape *shape, float alpha, uint32_t mode) {
    _ORBState *s = stateOf(state);
    _ORBGeometry *geometry = [shape _orb_geometry];
    BOOL inverse = mode == 1;
    if (geometry->_infinite && !inverse && alpha == 1) {
        return;
    }
    CGPathRef path = geometry->_path
        ? CGPathCreateCopyByTransformingPath(geometry->_path, &s->_ctm)
        : CGPathCreateMutable();
    _ORBClip *clip = [[_ORBClip alloc] init];
    if (!inverse && alpha == 1) {
        clip->_path = path;
        clip->_eoFill = geometry->_eoFill;
        clip->_antialiased = geometry->_antialiased;
    } else {
        _ORBItem *item = [[_ORBItem alloc] init];
        item->_geometry = [[_ORBGeometry alloc] initWithPath:path];
        item->_geometry->_eoFill = geometry->_eoFill;
        item->_geometry->_antialiased = geometry->_antialiased;
        item->_geometry->_infinite = geometry->_infinite;
        CGPathRelease(path);
        _ORBPaint *white = [[_ORBPaint alloc] init];
        white->_color = ORBColorWhite;
        item->_paint = white;
        item->_ctm = CGAffineTransformIdentity;
        item->_alpha = 1;
        item->_blend = kCGBlendModeNormal;
        clip->_alpha = alpha;
        clip->_inverse = inverse;
        clip->_mask = @[item];
    }
    addClip(s, clip);
}

#pragma mark - Drawing

void ORBDrawingStateDrawShape(ORBDrawingState state, ORBShape *shape, ORBFill *fill, float alpha, ORBBlendMode mode) {
    _ORBState *s = stateOf(state);
    _ORBGeometry *geometry = [shape _orb_geometry];
    _ORBPaint *paint = [fill _orb_paint];
    if (!paint || (!geometry->_infinite && (!geometry->_path || CGPathIsEmpty(geometry->_path)))) {
        return;
    }
    _ORBItem *item = [[_ORBItem alloc] init];
    item->_geometry = geometry;
    item->_paint = paint;
    item->_space = s->_list.defaultColorSpace;
    item->_ctm = s->_ctm;
    item->_clips = s->_clips;
    item->_alpha = alpha;
    item->_blend = cgBlendMode(mode);
    [s->_ops addObject:item];
    CGAffineTransform ctm = s->_ctm;
    CGRect bounds = geometry->_infinite ? CGRectInfinite : CGRectApplyAffineTransform(CGPathGetPathBoundingBox(geometry->_path), ctm);
    [s->_list _orb_extendBounds:bounds];
}

// A group of items: clips, and for a layer alpha and blend mode, apply to the group as a whole.
static void appendGroup(_ORBState *s, NSArray<_ORBItem *> *items, BOOL layer, CGAffineTransform concat, CGFloat alpha, CGBlendMode blend) {
    _ORBItem *item = [[_ORBItem alloc] init];
    item->_items = items;
    item->_layer = layer;
    item->_ctm = concat;
    item->_clips = s->_clips;
    item->_alpha = alpha;
    item->_blend = blend;
    [s->_ops addObject:item];
}

void ORBDrawingStateDrawDisplayList(ORBDrawingState state, id<ORBDisplayListContents> contents) {
    ORBDrawingStateDrawDisplayList2(state, contents, 1.0f);
}

void ORBDrawingStateDrawDisplayList2(ORBDrawingState state, id<ORBDisplayListContents> contents, float alpha) {
    if (![(id)contents isKindOfClass:[ORBDisplayList class]]) {
        ORBRasterUnimplemented("drawDisplayList of foreign contents");
        return;
    }
    _ORBState *s = stateOf(state);
    ORBDisplayList *list = (ORBDisplayList *)contents;
    NSArray<_ORBItem *> *ops = [[list _orb_state]->_ops copy];
    if (ops.count == 0) {
        return;
    }
    appendGroup(s, ops, YES, s->_ctm, alpha, kCGBlendModeNormal);
    [s->_list _orb_extendBounds:CGRectApplyAffineTransform(list.boundingRect, s->_ctm)];
}

ORBDrawingState ORBDrawingStateBeginLayer(ORBDrawingState state, ORBLayerFlags flags) {
    _ORBState *s = stateOf(state);
    if (flags & ORBLayerFlagsNeedsBackground) {
        ORBRasterUnimplemented("layer with backdrop");
    }
    _ORBState *layer = [[_ORBState alloc] init];
    layer->_list = s->_list;
    layer->_ops = [[NSMutableArray alloc] init];
    layer->_ctm = s->_ctm;
    layer->_groupOnly = (flags & ORBLayerFlagsOnlyMetadata) != 0;
    return (ORBDrawingState)CFBridgingRetain(layer);
}

// Drawing or clipping with a layer consumes it: the Swift side does not destroy layer states.
void ORBDrawingStateDrawLayer(ORBDrawingState state, ORBDrawingState layer, float alpha, ORBBlendMode mode) {
    _ORBState *s = stateOf(state);
    _ORBState *l = CFBridgingRelease(layer);
    NSArray<_ORBItem *> *ops = [l->_ops copy];
    if (ops.count == 0) {
        return;
    }
    BOOL composite = !(l->_groupOnly && alpha == 1 && mode == ORBBlendModeNormal);
    appendGroup(s, ops, composite, CGAffineTransformIdentity, alpha, cgBlendMode(mode));
}

void ORBDrawingStateClipLayer(ORBDrawingState state, ORBDrawingState layer, float alpha, uint32_t mode) {
    _ORBState *l = CFBridgingRelease(layer);
    _ORBClip *clip = [[_ORBClip alloc] init];
    clip->_mask = [l->_ops copy];
    clip->_alpha = alpha;
    clip->_inverse = mode == 1;
    addClip(stateOf(state), clip);
}

#pragma mark - Not implemented

#define NOT_IMPLEMENTED ORBRasterUnimplemented(__func__)

uint32_t ORBDrawingStateGetIdentifier(ORBDrawingState state) {
    return 0;
}

// Identifiers, transitions, attributes and animation styles only matter to RenderBox's interpolator and
// archives; they do not change a single frame.
void ORBDrawingStateSetIdentifier(ORBDrawingState state, uint32_t identifier, NSUUID *ns) {}

ORBUUID ORBDrawingStateGetIdentifierNamespace2(ORBDrawingState state) {
    ORBUUID uuid;
    memset(&uuid, 0, sizeof(uuid));
    return uuid;
}

void ORBDrawingStateSetIdentifier2(ORBDrawingState state, uint32_t identifier, ORBUUID ns) {}
void ORBDrawingStateSetTransition(ORBDrawingState state, ORBTransition *transition) {}
void ORBDrawingStateSetAttribute(ORBDrawingState state, id value, uint32_t attribute) {}
void ORBDrawingStateAddAnimationStyle(ORBDrawingState state, ORBAnimation *animation, ORBUUID id) {}

ORBDrawingState _Nullable ORBDrawingStateFromCGContext(CGContextRef context, float *alpha, ORBBlendMode *blendMode) {
    // The bitmaps of beginCGContext are plain CoreGraphics contexts: no display list state behind them.
    return NULL;
}

#pragma mark - CoreGraphics contexts

// Drawing with CoreGraphics (text) is kept as an image of the list's pixels: a bitmap at the device scale,
// added to the list as an image item when the context ends.  RenderBox records the drawing itself, so ours
// is exact at the list's own scale and is resampled at any other.
@interface _ORBRecording : NSObject {
@public
    CGContextRef _context;
    CGRect _box;        // user space
    float _alpha;
    NSData *_replacements;
}
@end

@implementation _ORBRecording
- (void)dealloc {
    CGContextRelease(_context);
}
@end

CGContextRef ORBDrawingStateBeginCGContext(ORBDrawingState state, float alpha, uint32_t flags) {
    _ORBState *s = stateOf(state);
    CGRect box = ORBDrawingStateGetClipBoundingBox(state);
    if (CGRectIsNull(box) || CGRectIsInfinite(box)) {
        box = CGRectMake(-512, -512, 2048, 2048);
    }
    CGFloat scale = s->_list.deviceScale > 0 ? s->_list.deviceScale : 1;
    CGFloat sx = scale * hypot(s->_ctm.a, s->_ctm.b), sy = scale * hypot(s->_ctm.c, s->_ctm.d);
    if (!(sx > 0) || !(sy > 0)) {
        sx = sy = scale;
    }
    // Whole pixels, so that the image is drawn back without resampling.
    CGFloat x0 = floor(CGRectGetMinX(box) * sx), y0 = floor(CGRectGetMinY(box) * sy);
    CGFloat w = MIN(MAX(ceil(CGRectGetMaxX(box) * sx) - x0, 1), 8192);
    CGFloat h = MIN(MAX(ceil(CGRectGetMaxY(box) * sy) - y0, 1), 8192);
    // With colours to replace, the key colour must keep its negative components: an extended-range float bitmap.
    BOOL replacing = s->_replacements != nil;
    CGColorSpaceRef space = replacing ? CGColorSpaceCreateWithName(kCGColorSpaceExtendedSRGB)
                                      : ORBRasterCopyColorSpace(s->_list.defaultColorSpace);
    CGBitmapInfo info = (CGBitmapInfo)kCGImageAlphaPremultipliedLast;
    if (replacing) {
        info |= kCGBitmapFloatComponents | kCGBitmapByteOrder32Little;
    }
    CGContextRef context = CGBitmapContextCreate(NULL, (size_t)w, (size_t)h, replacing ? 32 : 8, 0, space, info);
    CGColorSpaceRelease(space);
    if (!context) {
        abort();
    }
    // The caller draws with y down, as into any SwiftUI context.
    CGContextTranslateCTM(context, 0, h);
    CGContextScaleCTM(context, 1, -1);
    CGContextTranslateCTM(context, -x0, -y0);
    CGContextScaleCTM(context, sx, sy);
    _ORBRecording *recording = [[_ORBRecording alloc] init];
    recording->_context = context;
    recording->_box = CGRectMake(x0 / sx, y0 / sy, w / sx, h / sy);
    recording->_alpha = alpha;
    recording->_replacements = s->_replacements;
    if (!s->_recordings) {
        s->_recordings = [[NSMutableArray alloc] init];
    }
    [s->_recordings addObject:recording];
    return context;
}

// The float bitmap of a recording with replacements as an 8-bit one, the key colour replaced.
static CGContextRef copyReplaced(_ORBRecording *recording, ORBColorSpace colorSpace) CF_RETURNS_RETAINED {
    CGContextRef source = recording->_context;
    size_t width = CGBitmapContextGetWidth(source), height = CGBitmapContextGetHeight(source);
    CGColorSpaceRef space = ORBRasterCopyColorSpace(colorSpace);
    CGContextRef result = CGBitmapContextCreate(NULL, width, height, 8, 0, space,
                                                (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(space);
    const uint8_t *from = CGBitmapContextGetData(source);
    uint8_t *to = CGBitmapContextGetData(result);
    const ORBColor *pairs = recording->_replacements.bytes;
    size_t count = recording->_replacements.length / (2 * sizeof(ORBColor));
    for (size_t y = 0; y < height; y++) {
        const float *in = (const float *)(from + y * CGBitmapContextGetBytesPerRow(source));
        uint8_t *out = to + y * CGBitmapContextGetBytesPerRow(result);
        for (size_t x = 0; x < width; x++, in += 4, out += 4) {
            float a = MIN(MAX(in[3], 0), 1);
            if (a == 0) {
                continue;
            }
            float rgb[3] = { in[0] / a, in[1] / a, in[2] / a };
            // The key colour has negative red and green; no real colour of text has both below -0.5.
            if (count && rgb[0] < -0.5f && rgb[1] < -0.5f) {
                const ORBColor target = pairs[1];
                rgb[0] = target.red;
                rgb[1] = target.green;
                rgb[2] = target.blue;
                a *= MIN(MAX(target.alpha, 0), 1);
            }
            for (int i = 0; i < 3; i++) {
                out[i] = (uint8_t)lroundf(MIN(MAX(rgb[i], 0), 1) * a * 255);
            }
            out[3] = (uint8_t)lroundf(a * 255);
        }
    }
    return result;
}

// The smallest rectangle of pixels that holds everything with some alpha; empty if nothing was drawn.
static CGRect drawnPixels(CGContextRef context) {
    size_t width = CGBitmapContextGetWidth(context), height = CGBitmapContextGetHeight(context);
    size_t row = CGBitmapContextGetBytesPerRow(context);
    const uint8_t *data = CGBitmapContextGetData(context);
    size_t left = width, right = 0, top = height, bottom = 0;
    for (size_t y = 0; y < height; y++) {
        const uint8_t *line = data + y * row;
        for (size_t x = 0; x < width; x++) {
            if (line[x * 4 + 3]) {
                left = MIN(left, x);
                right = MAX(right, x + 1);
                top = MIN(top, y);
                bottom = y + 1;
            }
        }
    }
    return bottom ? CGRectMake(left, top, right - left, bottom - top) : CGRectZero;
}

void ORBDrawingStateEndCGContext(ORBDrawingState state) {
    _ORBState *s = stateOf(state);
    _ORBRecording *recording = s->_recordings.lastObject;
    if (!recording) {
        return;
    }
    [s->_recordings removeLastObject];
    CGContextRef bitmap = recording->_replacements ? copyReplaced(recording, s->_list.defaultColorSpace)
                                                   : CGContextRetain(recording->_context);
    CGRect pixels = drawnPixels(bitmap);
    if (CGRectIsEmpty(pixels)) {
        CGContextRelease(bitmap);
        return;
    }
    CGImageRef whole = CGBitmapContextCreateImage(bitmap);
    CGContextRelease(bitmap);
    CGImageRef image = CGImageCreateWithImageInRect(whole, pixels);
    CGImageRelease(whole);
    CGFloat ux = recording->_box.size.width / CGBitmapContextGetWidth(recording->_context);
    CGFloat uy = recording->_box.size.height / CGBitmapContextGetHeight(recording->_context);
    CGRect rect = CGRectMake(recording->_box.origin.x + pixels.origin.x * ux,
                             recording->_box.origin.y + pixels.origin.y * uy,
                             pixels.size.width * ux, pixels.size.height * uy);
    CGPathRef path = CGPathCreateWithRect(rect, NULL);
    _ORBGeometry *geometry = [[_ORBGeometry alloc] initWithPath:path];
    CGPathRelease(path);
    geometry->_primitive = ORBPrimitiveRect;
    geometry->_rect = rect;
    geometry->_antialiased = YES;
    _ORBPaint *paint = [[_ORBPaint alloc] init];
    paint->_kind = ORBPaintKindImage;
    paint->_image = CFBridgingRelease(image);
    paint->_quality = kCGInterpolationDefault;
    paint->_color = ORBColorWhite;
    paint->_transform = CGAffineTransformMake(rect.size.width, 0, 0, rect.size.height, rect.origin.x, rect.origin.y);
    _ORBItem *item = [[_ORBItem alloc] init];
    item->_geometry = geometry;
    item->_paint = paint;
    item->_space = s->_list.defaultColorSpace;
    item->_ctm = s->_ctm;
    item->_clips = s->_clips;
    item->_alpha = recording->_alpha;
    item->_blend = kCGBlendModeNormal;
    [s->_ops addObject:item];
    [s->_list _orb_extendBounds:CGRectApplyAffineTransform(rect, s->_ctm)];
}

void ORBDrawingStateAddPredicateStyle(ORBDrawingState state, ORBDisplayListPredicate *predicate) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddTransformStyle(ORBDrawingState state, ORBDisplayListTransform *transform) {
    stateOf(state)->_replacements = [transform _orb_replacements];
}

void ORBDrawingStateAddProjectionStyle(ORBDrawingState state, const float *matrix) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddAffineTransformStyle(ORBDrawingState state, const CGAffineTransform *transform) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddRotationStyle(ORBDrawingState state, CGFloat angle, CGPoint anchor) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddRotation3DStyle(ORBDrawingState state, CGFloat angle, float axisX, float axisY, float axisZ, float anchorX, float anchorY, float anchorZ, CGFloat perspective, CGFloat flipWidth) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddPathProjectionStyle(ORBDrawingState state, CGPoint startPoint, CGPoint endPoint, ORBPath path, const CGAffineTransform *transform, uint32_t flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddBlurFilter(ORBDrawingState state, CGFloat radius, CGRect bounds, ORBBlurFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddVariableBlurFilter(ORBDrawingState state, CGFloat radius, ORBFill *mask, CGRect bounds, ORBBlurFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddVariableBlurLayer(ORBDrawingState state, ORBDrawingState layer, float alpha, CGFloat scale, CGFloat radius, CGRect bounds, ORBBlurFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddColorMatrixFilter(ORBDrawingState state, const float *matrix, ORBColorFilterFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddColorMultiplyFilter(ORBDrawingState state, ORBColor color, ORBColorFilterFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddAlphaMultiplyFilter(ORBDrawingState state, ORBColor color, ORBColorFilterFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddAlphaMultiplyFilter2(ORBDrawingState state, ORBColor color, ORBColorSpace colorSpace, ORBColorFilterFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddHueRotationFilter(ORBDrawingState state, CGFloat radians, ORBColorFilterFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddSaturationFilter(ORBDrawingState state, float amount, ORBColorFilterFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddBrightnessFilter(ORBDrawingState state, float amount, ORBColorFilterFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddContrastFilter(ORBDrawingState state, float amount, ORBColorFilterFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddColorInvertFilter(ORBDrawingState state, float amount, ORBColorFilterFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddGrayscaleFilter(ORBDrawingState state, float amount, ORBColorFilterFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddLuminanceToAlphaFilter(ORBDrawingState state, ORBColorFilterFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddAlphaThresholdFilter(ORBDrawingState state, float minimum, float maximum, ORBColor color) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddAlphaGradientFilter(ORBDrawingState state, NSInteger count, const ORBColor *colors, const CGFloat *locations, ORBGradientFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddShadowStyle(ORBDrawingState state, CGFloat radius, CGSize offset, ORBColor color, ORBBlendMode blend, ORBShadowFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddShadowStyle3(ORBDrawingState state, CGFloat radius, float midpoint, CGSize offset, ORBColor color, ORBColorSpace space, ORBBlendMode blend, ORBShadowFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddShaderFilter(ORBDrawingState state, ORBShader *shader, CGSize maxSampleOffset, const CGRect *_Nullable bounds, ORBShaderFilterFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddColorMonochromeFilter(ORBDrawingState state, float amount, ORBColor color, float bias, ORBColorFilterFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddLuminanceCurveFilter(ORBDrawingState state, const float *curve, ORBColor color, ORBColorFilterFlags flags) {
    NOT_IMPLEMENTED;
}

void ORBDrawingStateAddRGBACurvesFilter(ORBDrawingState state, const float *curves, ORBColorFilterFlags flags) {
    NOT_IMPLEMENTED;
}

#endif /* ORB_OBJC_FOUNDATION */
