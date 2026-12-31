//
//  SwiftUICoreViewFunctions.m
//  SwiftUI_SPI
//
//  Status: Complete
//  Audited for 6.5.4

#include "SwiftUICoreViewFunctions.h"
#include "SwiftUIUIKitSubviews.h"
#include "SwiftUIAppKitSubviews.h"

#if SWIFTUI_TARGET_OS_DARWIN

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
#include <UIKit/UIKit.h>
#endif

#if SWIFTUI_TARGET_OS_OSX
#include <AppKit/AppKit.h>
#endif

#if SWIFTUI_TARGET_OS_OSX
// AppKit's _NSCoreHostingView answers NO to -_shouldArrangeSublayers: AppKit leaves the sublayers of
// that view alone and SwiftUICore has to put the layers of what it renders there itself.
static BOOL hostArrangesNoSublayers(NSView *view) {
    SEL arranges = NSSelectorFromString(@"_shouldArrangeSublayers");
    for (; view != nil; view = [view superview]) {
        if ([view respondsToSelector:arranges] && !((BOOL (*)(id, SEL))[view methodForSelector:arranges])(view, arranges)) {
            return YES;
        }
    }
    return NO;
}
#endif

// MARK: - NSObject (SwiftUICore_Additions)

// NOTE:
// All API should be implemented by the selector and properly include and cast.
// But some API will conflict, we currently will use platform macro check to guard the API,
// but in the future we may want to consider using a different approach to avoid potential
// issues with API availability and maintainability.
// The remaining API is now declared below so that we can call it directly on id.
@interface NSObject ()
// AppKit
- (id)maskView; // NSView
+ (id)graphicsContextWithCGContext:(CGContextRef)graphicsPort flipped:(BOOL)initialFlippedState; // NSGraphicsContext
- (void)displayRectIgnoringOpacity:(CGRect)rect inContext:(id)context; // NSView
- (void)setFrameTransform:(CGAffineTransform)transform;
@end

@implementation NSObject (SwiftUICore_Additions)
- (void)swiftui_insertRenderedSubview:(id)subview atIndex:(NSInteger)index {
    #if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
    [(UIView *)self insertSubview:subview atIndex:index];
    #endif
}
- (void)swiftui_addRenderedSubview:(id)subview positioned:(NSInteger)place relativeTo:(id _Nullable)otherView {
    #if SWIFTUI_TARGET_OS_OSX
    [(NSView *)self addSubview:subview positioned:place relativeTo:otherView];
    if (hostArrangesNoSublayers((NSView *)self)) {
        unsigned index = 0;
        for (NSView *child in [(NSView *)self subviews]) {
            CALayer *layer = [child layer];
            if (layer != nil) {
                [[(NSView *)self layer] insertSublayer:layer atIndex:index++];
            }
        }
    }
    #endif
}
@end

// MARK: - System Resolution

SwiftUIViewSystem SwiftUICoreViewResolvedSystem(SwiftUIViewSystem system, id view) {
    // [Q]: Unused side effect call. Also check whether caller argument should be CoreSystem or ViewSystem.
    if (system == SwiftUIViewSystemNSView) {
        Class nsViewClass = NSClassFromString(@"NSView");
        if (nsViewClass != nil) {
            [view isKindOfClass:nsViewClass];
        }
    }
    return system;
}

// MARK: - Layer Access

CALayer * SwiftUICoreViewLayer(SwiftUIViewSystem system, id view) {
    if (system == SwiftUIViewSystemCALayer) {
        return view;
    } else {
        return [view layer];
    }
}

CALayer * _Nullable SwiftUICoreViewSpeculativeLayer(id view) {
    if ([view isKindOfClass:[CALayer class]]) {
        return (CALayer *)view;
    }
    Class uiViewClass = NSClassFromString(@"UIView");
    if (uiViewClass != nil && [view isKindOfClass:uiViewClass]) {
        return [view layer];
    }
    Class nsViewClass = NSClassFromString(@"NSView");
    if (nsViewClass != nil && [view isKindOfClass:nsViewClass]) {
        return [view layer];
    }
    return nil;
}

// MARK: - Subview Management

void SwiftUICoreViewAddSubview(SwiftUIViewSystem system, id parent, id child, NSUInteger index) {
    switch (system) {
        case SwiftUIViewSystemUIView:
            _SwiftUIUIKitAddSubview(child, parent, index);
            break;
        case SwiftUIViewSystemNSView:
            _SwiftUIAppKitAddSubview(child, parent, index);
            break;
        case SwiftUIViewSystemCALayer:
            [parent insertSublayer:child atIndex:(unsigned)index];
            break;
    }
}

void SwiftUICoreViewRemoveFromSuperview(SwiftUIViewSystem system, id view) {
    if (system == SwiftUIViewSystemCALayer) {
        [view removeFromSuperlayer];
    } else {
        CALayer *layer = nil;
        #if SWIFTUI_TARGET_OS_OSX
        if (system == SwiftUIViewSystemNSView && hostArrangesNoSublayers([view superview])) {
            layer = [view layer];
        }
        #endif
        [view removeFromSuperview];
        [layer removeFromSuperlayer];
    }
}

NSArray * SwiftUICoreViewSubviews(SwiftUIViewSystem system, id view) {
    if (system == SwiftUIViewSystemCALayer) {
        return [NSArray arrayWithArray:[view sublayers]];
    } else {
        return [view subviews];
    }
}

id _Nullable SwiftUICoreViewMaskView(SwiftUIViewSystem system, id view) {
    switch (system) {
        case SwiftUIViewSystemUIView:
            #if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
            return [(UIView *)view maskView];
            #else
            return nil;
            #endif
        case SwiftUIViewSystemNSView:
            #if SWIFTUI_TARGET_OS_OSX
            return [(NSView *)view maskView];
            #else
            return nil;
            #endif
        case SwiftUIViewSystemCALayer:
            return [view mask];
    }
}

// MARK: - Display

void SwiftUICoreViewSetNeedsDisplay(SwiftUIViewSystem system, id view) {
    switch (system) {
        case SwiftUIViewSystemUIView:
            #if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
            [(UIView *)view setNeedsDisplay];
            #endif
            break;
        case SwiftUIViewSystemNSView:
            #if SWIFTUI_TARGET_OS_OSX
            [view setNeedsDisplay:YES];
            #endif
            break;
        case SwiftUIViewSystemCALayer:
            [view setNeedsDisplay];
            break;
    }
}

void SwiftUICoreViewDisplayIgnoringOpacity(SwiftUIViewSystem system, id view, CGContextRef context) {
    if (system != SwiftUIViewSystemNSView) {
        return;
    }
    Class cls = NSClassFromString(@"NSGraphicsContext");
    if (cls != nil) {
        id gc = [cls graphicsContextWithCGContext:context flipped:YES];
        [view displayRectIgnoringOpacity:[view bounds] inContext:gc];
    }
}

// MARK: - Appearance

void SwiftUICoreViewSetOpacity(SwiftUIViewSystem system, id view, CGFloat opacity) {
    switch (system) {
        case SwiftUIViewSystemUIView:
            #if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
            [(UIView *)view setAlpha:opacity];
            #endif
            break;
        case SwiftUIViewSystemNSView:
            #if SWIFTUI_TARGET_OS_OSX
            [(NSView *)view setAlphaValue:opacity];
            #endif
            break;
        case SwiftUIViewSystemCALayer:
            [(CALayer *)view setOpacity:(float)opacity];
            break;
    }
}

void SwiftUICoreViewSetClipsToBounds(SwiftUIViewSystem system, id view, BOOL clips, BOOL onLayer) {
    if (system != SwiftUIViewSystemCALayer && !onLayer) {
        [view setClipsToBounds:clips];
        return;
    }
    if (system != SwiftUIViewSystemCALayer) {
        view = [view layer];
    }
    [view setMasksToBounds:clips];
}

void SwiftUICoreViewSetTransform(SwiftUIViewSystem system, id view, CGAffineTransform transform) {
    switch (system) {
        case SwiftUIViewSystemUIView:
            #if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
            [(UIView *)view setTransform:transform];
            #endif
            break;
        case SwiftUIViewSystemNSView:
            #if SWIFTUI_TARGET_OS_OSX
            [(NSView *)view setFrameTransform:transform];
            #endif
            break;
        case SwiftUIViewSystemCALayer:
            [(CALayer *)view setAffineTransform:transform];
            break;
    }
}

// MARK: - Geometry

void SwiftUICoreViewSetSize(SwiftUIViewSystem system, id view, CGSize size) {
    switch (system) {
        case SwiftUIViewSystemUIView:
        {
            #if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
            CGRect bounds = [(UIView *)view bounds];
            bounds.size = size;
            [(UIView *)view setBounds:bounds];
            #endif
            break;
        }
        case SwiftUIViewSystemNSView:
            #if SWIFTUI_TARGET_OS_OSX
             [(NSView *)view setFrameSize:size];
            #endif
            break;
        case SwiftUIViewSystemCALayer:
        {
            CGRect bounds = [(CALayer *)view bounds];
            bounds.size = size;
            [(CALayer *)view setBounds:bounds];
            break;
        }
    }
}

CGRect SwiftUICoreViewGetFrame(SwiftUIViewSystem system, id view) {
    return [view frame];
}

void SwiftUICoreViewSetFrame(SwiftUIViewSystem system, id view, CGRect frame) {
    [view setFrame:frame];
}

void SwiftUICoreViewSetGeometry(
    SwiftUIViewSystem system, id view,
    BOOL useViewAPIs, BOOL positionChanged,
    BOOL originChanged, BOOL sizeChanged,
    CGPoint position, CGRect bounds
) {
    switch (system) {
        case SwiftUIViewSystemUIView:
        {
            #if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
            if (useViewAPIs) {
                UIView *uiView = (UIView *)view;
                assert(!originChanged);
                if (positionChanged) {
                    [uiView setCenter:position];
                }
                if (sizeChanged) {
                    bounds.origin = [uiView bounds].origin;
                    [uiView setBounds:bounds];
                }
            } else {
                CALayer *layer = [(UIView *)view layer];
                if (positionChanged) {
                    [layer setPosition:position];
                }
                if (originChanged || sizeChanged) {
                    [layer setBounds:bounds];
                }
            }
            #endif
            break;
        }
        case SwiftUIViewSystemNSView:
        {
            #if SWIFTUI_TARGET_OS_OSX
            NSView *nsView = (NSView *)view;
            if (positionChanged && sizeChanged) {
                [nsView setFrame:CGRectMake(position.x, position.y, bounds.size.width, bounds.size.height)];
            } else {
                if (positionChanged) {
                    [nsView setFrameOrigin:position];
                }
                if (sizeChanged) {
                    [nsView setFrameSize:bounds.size];
                }
            }
            if (originChanged) {
                [nsView setBoundsOrigin:bounds.origin];
            }
            #endif
            break;
        }
        case SwiftUIViewSystemCALayer:
            if (positionChanged) {
                [(CALayer *)view setPosition:position];
            }
            if (originChanged || sizeChanged) {
                [(CALayer *)view setBounds:bounds];
            }
            break;
    }
}

void SwiftUICoreViewSetMaskGeometry(
    SwiftUIViewSystem system, id view,
    CGRect bounds
) {
    id maskView = SwiftUICoreViewMaskView(system, view);
    if (maskView == nil) {
        return;
    }
    switch (system) {
        case SwiftUIViewSystemUIView:
        {
            #if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
            UIView *uiMaskView = (UIView *)maskView;
            [uiMaskView setCenter:bounds.origin];
            [uiMaskView setBounds:bounds];
            #endif
            break;
        }
        case SwiftUIViewSystemNSView:
        {
            #if SWIFTUI_TARGET_OS_OSX
            NSView *nsMaskView = (NSView *)maskView;
            [nsMaskView setFrame:bounds];
            [nsMaskView setBoundsOrigin:bounds.origin];
            #endif
            break;
        }
        case SwiftUIViewSystemCALayer:
        {
            CALayer *maskLayer = (CALayer *)maskView;
            [maskLayer setFrame:[view frame]];
            [maskLayer setBounds:bounds];
            break;
        }
    }
}

// MARK: - Filters and Shadow

void SwiftUICoreViewSetCompositingFilter(SwiftUIViewSystem system, id view, id _Nullable filter) {
    switch (system) {
        case SwiftUIViewSystemUIView:
            #if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
            [[(UIView *)view layer] setCompositingFilter:filter];
            #endif
            break;
        case SwiftUIViewSystemNSView:
            #if SWIFTUI_TARGET_OS_OSX
            [(NSView *)view setCompositingFilter:filter];
            #endif
            break;
        case SwiftUIViewSystemCALayer:
            [(CALayer *)view setCompositingFilter:filter];
            break;
    }
}

void SwiftUICoreViewSetFilters(SwiftUIViewSystem system, id view, NSArray * _Nullable filters) {
    switch (system) {
        case SwiftUIViewSystemUIView:
            #if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
            [[(UIView *)view layer] setFilters:filters];
            #endif
            break;
        case SwiftUIViewSystemNSView:
            #if SWIFTUI_TARGET_OS_OSX
            [(NSView *)view setContentFilters:filters];
            #endif
            break;
        case SwiftUIViewSystemCALayer:
            [(CALayer *)view setFilters:filters];
            break;
    }
}

#if SWIFTUI_TARGET_OS_OSX
static NSShadow * _Nullable makeNSShadow(CGColorRef color, CGFloat radius, CGSize offset) {
    static Class nsShadowClass = nil;
    static Class nsColorClass = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        nsShadowClass = NSClassFromString(@"NSShadow");
        nsColorClass = NSClassFromString(@"NSColor");
    });
    if (nsShadowClass == nil || nsColorClass == nil) {
        return nil;
    }
    NSShadow *shadow = [[nsShadowClass alloc] init];
    [shadow setShadowColor:[nsColorClass colorWithCGColor:color]];
    [shadow setShadowBlurRadius:radius];
    [shadow setShadowOffset:offset];
    return shadow;
}
#endif

void SwiftUICoreViewSetShadow(
    SwiftUIViewSystem system, id view,
    CGColorRef _Nullable color, CGFloat radius,
    CGSize offset
) {
    switch (system) {
        case SwiftUIViewSystemUIView:
        {
            #if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
            CALayer *layer = [(UIView *)view layer];
            if (color != NULL) {
                [layer setShadowOpacity:1.0f];
                [layer setShadowColor:color];
                [layer setShadowRadius:radius];
                [layer setShadowOffset:offset];
            } else {
                [layer setShadowOpacity:0.0f];
            }
            #endif
            break;
        }
        case SwiftUIViewSystemNSView:
        {
            #if SWIFTUI_TARGET_OS_OSX
            if (color != NULL) {
                [(NSView *)view setShadow:makeNSShadow(color, radius, offset)];
            } else {
                [(NSView *)view setShadow:nil];
            }
            #endif
            break;
        }
        case SwiftUIViewSystemCALayer:
        {
            CALayer *layer = (CALayer *)view;
            if (color != NULL) {
                [layer setShadowOpacity:1.0f];
                [layer setShadowColor:color];
                [layer setShadowRadius:radius];
                [layer setShadowOffset:offset];
            } else {
                [layer setShadowOpacity:0.0f];
            }
            break;
        }
    }
}

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION

// MARK: - Private API Forward Declarations

@interface NSObject (SwiftUICoreViewIntelligenceEffect)
+ (id)sharedLight;
+ (id)sharedReactiveLight;
- (instancetype)initWithLightSource:(id)lightSource;
- (void)setBackgroundEffects:(NSArray *)effects;
@end

// MARK: - Intelligence Light Source

id _Nullable SwiftUICoreViewMakeIntelligenceLightSourceView(BOOL reactive) {
    Class cls = NSClassFromString(@"UIVisualEffectView");
    if (cls == nil) {
        return nil;
    }
    id view = [[cls alloc] initWithEffect:nil];
    SwiftUICoreViewUpdateIntelligenceLightSourceView(view, reactive);
    return view;
}

void SwiftUICoreViewUpdateIntelligenceLightSourceView(id view, BOOL reactive) {
    Class descriptorClass = NSClassFromString(@"_UIIntelligenceLightSourceDescriptor");
    Class effectClass = NSClassFromString(@"_UIIntelligenceContentLightEffect");
    if (effectClass == nil) {
        return;
    }
    id lightSource;
    if (reactive) {
        lightSource = [(id)descriptorClass sharedReactiveLight];
    } else {
        lightSource = [(id)descriptorClass sharedLight];
    }
    id effect = [[effectClass alloc] initWithLightSource:lightSource];
    NSArray *effects = @[effect];
    [(id)view setBackgroundEffects:effects];
}
#endif

#endif /* SWIFTUI_TARGET_OS_DARWIN */
