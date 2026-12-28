//
//  ORBDisplayList.m
//  OpenRenderBox
//
//  Modified for pearOS: records operations and replays them with CoreGraphics.

#include <OpenRenderBox/ORBDisplayList.h>
#include <Render/Private/_ORBRaster.h>
#include <Render/Private/_ORBDisplayListContents.h>

#if ORB_OBJC_FOUNDATION

ORBDisplayListRenderKey const ORBDisplayListRenderRasterizationScale = @"rasterizationscale";

@interface ORBDisplayList () <_ORBDisplayListContents>
@end

@implementation ORBDisplayList {
    _ORBState *_root;
    NSMutableArray<_ORBState *> *_saved;
    CGRect _bounds;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _root = [[_ORBState alloc] init];
        _root->_list = self;
        _root->_ops = [[NSMutableArray alloc] init];
        _root->_ctm = CGAffineTransformIdentity;
        _bounds = CGRectNull;
    }
    return self;
}

- (_ORBState *)_orb_state {
    return _root;
}

- (void)_orb_extendBounds:(CGRect)rect {
    _bounds = CGRectUnion(_bounds, rect);
}

- (void)_orb_replayInContext:(CGContextRef)context {
    ORBRasterReplay(_root->_ops, context);
}

- (BOOL)isEmpty {
    return _root->_ops.count == 0;
}

- (BOOL)empty {
    return [self isEmpty];
}

- (CGRect)boundingRect {
    return _bounds;
}

- (NSString *)xmlDescription {
    ORBRasterUnimplemented("xmlDescription");
    return @"";
}

- (CGAffineTransform)CTM {
    return _root->_ctm;
}

- (void)setCTM:(CGAffineTransform)transform {
    _root->_ctm = transform;
}

- (CGRect)clipBoundingBox {
    return ORBDrawingStateGetClipBoundingBox(ORBDisplayListGetState(self));
}

- (void)concat:(CGAffineTransform)transform {
    ORBDrawingStateConcatCTM(ORBDisplayListGetState(self), transform);
}

- (void)translateByX:(double)x Y:(double)y {
    ORBDrawingStateTranslateCTM(ORBDisplayListGetState(self), x, y);
}

- (void)scaleByX:(double)x Y:(double)y {
    ORBDrawingStateScaleCTM(ORBDisplayListGetState(self), x, y);
}

- (void)rotateBy:(double)angle {
    ORBDrawingStateRotateCTM(ORBDisplayListGetState(self), angle);
}

- (void)save {
    _ORBState *state = [[_ORBState alloc] init];
    state->_ctm = _root->_ctm;
    state->_clips = _root->_clips;
    if (!_saved) {
        _saved = [[NSMutableArray alloc] init];
    }
    [_saved addObject:state];
}

- (void)restore {
    _ORBState *state = _saved.lastObject;
    if (state) {
        _root->_ctm = state->_ctm;
        _root->_clips = state->_clips;
        [_saved removeLastObject];
    }
}

- (void)clear {
    [_root->_ops removeAllObjects];
    _root->_clips = nil;
    _bounds = CGRectNull;
}

- (void)clearCaches {}

- (void)clipShape:(id)shape mode:(int)mode {
    ORBDrawingStateClipShape(ORBDisplayListGetState(self), shape, (uint32_t)mode);
}

- (void)clipShape:(id)shape alpha:(float)alpha mode:(int)mode {
    ORBDrawingStateClipShape2(ORBDisplayListGetState(self), shape, alpha, (uint32_t)mode);
}

- (void)drawShape:(id)shape fill:(id)fill alpha:(float)alpha blendMode:(int)mode {
    ORBDrawingStateDrawShape(ORBDisplayListGetState(self), shape, fill, alpha, (ORBBlendMode)mode);
}

- (void)drawDisplayList:(id<ORBDisplayListContents>)list {
    ORBDrawingStateDrawDisplayList(ORBDisplayListGetState(self), list);
}

- (void)drawDisplayList:(id<ORBDisplayListContents>)list alpha:(float)alpha {
    ORBDrawingStateDrawDisplayList2(ORBDisplayListGetState(self), list, alpha);
}

- (void)drawInState:(struct _ORBDrawingState *)state {
    ORBDrawingStateDrawDisplayList(state, self);
}

// The context's transform and clip are those of the list's coordinate space.
- (void)renderInContext:(CGContextRef)context options:(id)options {
    [self _orb_replayInContext:context];
}

- (id<ORBDisplayListContents>)moveContents {
    ORBDisplayList *contents = [[ORBDisplayList alloc] init];
    contents.defaultColorSpace = self.defaultColorSpace;
    contents.deviceScale = self.deviceScale;
    contents.contentRect = self.contentRect;
    [contents->_root->_ops addObjectsFromArray:_root->_ops];
    contents->_bounds = _bounds;
    [_root->_ops removeAllObjects];
    _bounds = CGRectNull;
    return contents;
}

- (CGContextRef)beginCGContextWithAlpha:(float)alpha {
    return [self beginCGContextWithAlpha:alpha flags:0];
}

- (CGContextRef)beginCGContextWithAlpha:(float)alpha flags:(unsigned int)flags {
    return ORBDrawingStateBeginCGContext(ORBDisplayListGetState(self), alpha, flags);
}

- (void)endCGContext {
    ORBDrawingStateEndCGContext(ORBDisplayListGetState(self));
}

@end

ORBDrawingState ORBDisplayListGetState(ORBDisplayList *list) {
    // Not retained: the list owns its state.
    return (ORBDrawingState)(__bridge void *)[list _orb_state];
}

#endif /* ORB_OBJC_FOUNDATION */
