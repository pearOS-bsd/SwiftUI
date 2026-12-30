//
//  _ORBRaster.h
//  OpenRenderBox
//
//  Added for pearOS (BSD-2-Clause).
//
//  A display list records drawing items; two renderers replay them, as RenderBox has two:
//  Metal for a device (ImageRenderer, ORBDevice), CoreGraphics for renderInContext: and the null device.

#pragma once

#include <OpenRenderBox/ORBBase.h>

#if ORB_OBJC_FOUNDATION

#include <OpenRenderBox/ORBDisplayList.h>
#include <OpenRenderBox/ORBShape.h>
#include <OpenRenderBox/ORBFill.h>
#include <OpenRenderBox/ORBDisplayListTransform.h>
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN
ORB_EXTERN_C_BEGIN

@class _ORBItem;

/// Says once per name, on stderr, that a drawing operation is not implemented.  What it would have drawn
/// is missing from the output: never silently.
void ORBRasterUnimplemented(const char *name);

CGColorSpaceRef _Nullable ORBRasterCopyColorSpace(ORBColorSpace space) CF_RETURNS_RETAINED;
// The space of flat colours and gradient stops: RenderBox gives CoreGraphics extended-range sRGB.
CGColorSpaceRef _Nullable ORBRasterCopyPaintColorSpace(ORBColorSpace space) CF_RETURNS_RETAINED;

/// Shapes RenderBox draws from their formula instead of from a path (RB::Coverage::Primitive).
typedef NS_ENUM(uint32_t, ORBPrimitive) {
    ORBPrimitiveNone,
    ORBPrimitiveRect,
    ORBPrimitiveRoundedCircular,
    ORBPrimitiveRoundedContinuous,
    ORBPrimitiveCircle,
};

/// The geometry of a shape at the time of a draw call.  The Swift side reuses one ORBShape object.
@interface _ORBGeometry : NSObject {
@public
    CGPathRef _path;    // NULL: nothing (empty) or everything (infinite)
    BOOL _infinite;
    BOOL _eoFill;
    BOOL _antialiased;
    ORBPrimitive _primitive;    // if set, _path is this shape of _rect
    CGRect _rect;
    CGFloat _radius;            // corner radius as SwiftUI passes it
    CGPathRef _centerline;      // strokes: _path is the outline of this line, stroked with the four values below
    CGFloat _lineWidth;
    CGLineCap _lineCap;
    CGLineJoin _lineJoin;
    CGFloat _miterLimit;
    BOOL _smoothStroke;         // the outline is the set of points within _lineWidth / 2 of the line
}
- (instancetype)initWithPath:(nullable CGPathRef)path;
@end

@interface ORBShape (ORBRaster)
- (_ORBGeometry *)_orb_geometry;
@end

typedef NS_ENUM(NSInteger, ORBPaintKind) {
    ORBPaintKindColor,
    ORBPaintKindAxial,
    ORBPaintKindRadial,
    ORBPaintKindImage,               // 3, as the texture kind of the Metal shader
};

/// The space gradient stops are interpolated in, from the flags and the working space of the list.
typedef NS_ENUM(uint32_t, ORBInterpolationSpace) {
    ORBInterpolationSpaceWorking,
    ORBInterpolationSpaceLinear,
    ORBInterpolationSpaceOklab,      // ORBGradientFlagsPerceptualColor
};

/// What a fill paints, at the time of a draw call.
@interface _ORBPaint : NSObject {
@public
    ORBPaintKind _kind;
    ORBColor _color;
    NSData *_colors;       // ORBColor[count]
    NSData *_locations;    // CGFloat[count]
    ORBGradientFlags _flags;
    CGPoint _start, _end;
    CGFloat _startRadius, _endRadius;
    CGAffineTransform _transform;    // gradient space to user space; images: the unit square (y down) to user space
    id _image;             // CGImageRef
    BOOL _tinted;          // template image: the colour where the image has alpha
    CGInterpolationQuality _quality;
}
/// Paints the whole current clip.
- (void)drawInContext:(CGContextRef)context colorSpace:(ORBColorSpace)space;
@end

@interface ORBFill (ORBRaster)
- (nullable _ORBPaint *)_orb_paint;
@end

/// One clip: a path, or (for inverse, partial alpha and layer clips) a mask drawn by operations.
@interface _ORBClip : NSObject {
@public
    CGPathRef _path;    // already in list coordinates
    BOOL _eoFill;
    BOOL _antialiased;
    NSArray<_ORBItem *> *_mask;
    CGFloat _alpha;
    BOOL _inverse;
}
@end

/// One drawing operation: a shape filled with a paint, or a group of items composited together.
@interface _ORBItem : NSObject {
@public
    _ORBGeometry *_geometry;                 // shape items
    _ORBPaint *_paint;
    ORBColorSpace _space;
    NSArray<_ORBItem *> *_items;             // group items
    BOOL _layer;                             // the group composites as one (else it only adds clips)
    CGAffineTransform _ctm;                  // shape: user to list; group: applies to its items
    NSArray<_ORBClip *> *_clips;             // in list coordinates
    CGFloat _alpha;
    CGBlendMode _blend;
}
@end

@interface ORBDisplayListTransform (ORBRaster)
- (nullable NSData *)_orb_replacements;
@end

@interface _ORBState : NSObject {
@public
    __weak ORBDisplayList *_list;
    NSMutableArray<_ORBItem *> *_ops;     // shared by a state and its copies; a layer has its own
    CGAffineTransform _ctm;
    NSArray<_ORBClip *> *_clips;
    BOOL _groupOnly;                      // ORBLayerFlagsOnlyMetadata layer
    NSMutableArray *_recordings;          // bitmaps handed out by beginCGContext, innermost last
    NSData *_replacements;                // colours to replace in drawing done in this state
}
@end

@interface ORBDisplayList (ORBRaster)
- (_ORBState *)_orb_state;
/// Replays the recorded operations; the context's current transform is the list's base transform.
- (void)_orb_replayInContext:(CGContextRef)context;
- (void)_orb_extendBounds:(CGRect)rect;
@end

ORBInterpolationSpace ORBRasterInterpolationSpace(ORBGradientFlags flags, ORBColorSpace space);
/// A stop colour taken from the working space into the interpolation space.
ORBColor ORBRasterStopColor(ORBColor color, ORBInterpolationSpace interpolation, ORBColorSpace space);

ORBColor ORBRasterColorFromOklab(ORBColor lab, ORBColorSpace space);

/// CoreGraphics renderer.
void ORBRasterReplay(NSArray<_ORBItem *> *items, CGContextRef context);

/// An image as RenderBox returns it: RGBA8, premultiplied, rows packed, in the working colour space.
CGImageRef _Nullable ORBRasterCreateImage(NSData *pixels, size_t width, size_t height, ORBColorSpace space) CF_RETURNS_RETAINED;

/// A display list set up for ORBImageRenderer options, or nil if they give no pixels.
ORBDisplayList *_Nullable ORBRasterListForImage(CGRect rect, NSDictionary<NSString *, id> *_Nullable options, size_t *width, size_t *height);

ORB_EXTERN_C_END
NS_ASSUME_NONNULL_END

#endif /* ORB_OBJC_FOUNDATION */
