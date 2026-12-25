//
//  SwiftUICoreViewFunctions.h
//  SwiftUI_SPI
//
//  Status: Complete
//  Audited for 6.5.4

#ifndef SwiftUICoreViewFunctions_h
#define SwiftUICoreViewFunctions_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#include "SwiftUIViewSystem.h"
#include <QuartzCore/QuartzCore.h>
#include <Foundation/Foundation.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

#if SWIFTUI_SWIFTUI_RENDERER
@interface NSObject (SwiftUICore_Additions)
- (void)swiftui_insertRenderedSubview:(id)subview atIndex:(NSInteger)index;
- (void)swiftui_addRenderedSubview:(id)subview positioned:(NSInteger)place relativeTo:(nullable id)otherView;
@end
#endif
@interface NSObject (SwiftUICore_Additions)
- (void)swiftui_insertRenderedSubview:(id)subview atIndex:(NSInteger)index;
- (void)swiftui_addRenderedSubview:(id)subview positioned:(NSInteger)place relativeTo:(nullable id)otherView;
@end

// MARK: - System Resolution

SwiftUIViewSystem SwiftUICoreViewResolvedSystem(SwiftUIViewSystem system, id view) SWIFTUI_SWIFT_NAME(CoreViewResolvedSystem(system:view:));

// MARK: - Layer Access

CALayer * SwiftUICoreViewLayer(SwiftUIViewSystem system, id view) SWIFTUI_SWIFT_NAME(CoreViewLayer(system:view:));

CALayer * _Nullable SwiftUICoreViewSpeculativeLayer(id view) SWIFTUI_SWIFT_NAME(CoreViewSpeculativeLayer(view:));

// MARK: - Subview Management

void SwiftUICoreViewAddSubview(SwiftUIViewSystem system, id parent, id child, NSUInteger index) SWIFTUI_SWIFT_NAME(CoreViewAddSubview(system:parent:child:index:));

void SwiftUICoreViewRemoveFromSuperview(SwiftUIViewSystem system, id view) SWIFTUI_SWIFT_NAME(CoreViewRemoveFromSuperview(system:view:));

NSArray * SwiftUICoreViewSubviews(SwiftUIViewSystem system, id view) SWIFTUI_SWIFT_NAME(CoreViewSubviews(system:view:));

id _Nullable SwiftUICoreViewMaskView(SwiftUIViewSystem system, id view) SWIFTUI_SWIFT_NAME(CoreViewMaskView(system:view:));

// MARK: - Display

void SwiftUICoreViewSetNeedsDisplay(SwiftUIViewSystem system, id view) SWIFTUI_SWIFT_NAME(CoreViewSetNeedsDisplay(system:view:));

void SwiftUICoreViewDisplayIgnoringOpacity(SwiftUIViewSystem system, id view, CGContextRef context) SWIFTUI_SWIFT_NAME(CoreViewDisplayIgnoringOpacity(system:view:context:));

// MARK: - Appearance

void SwiftUICoreViewSetOpacity(SwiftUIViewSystem system, id view, CGFloat opacity) SWIFTUI_SWIFT_NAME(CoreViewSetOpacity(system:view:opacity:));

void SwiftUICoreViewSetClipsToBounds(SwiftUIViewSystem system, id view, BOOL clips, BOOL onLayer) SWIFTUI_SWIFT_NAME(CoreViewSetClipsToBounds(system:view:clips:onLayer:));

void SwiftUICoreViewSetTransform(SwiftUIViewSystem system, id view, CGAffineTransform transform) SWIFTUI_SWIFT_NAME(CoreViewSetTransform(system:view:transform:));

// MARK: - Geometry

void SwiftUICoreViewSetSize(SwiftUIViewSystem system, id view, CGSize size) SWIFTUI_SWIFT_NAME(CoreViewSetSize(system:view:size:));

CGRect SwiftUICoreViewGetFrame(SwiftUIViewSystem system, id view) SWIFTUI_SWIFT_NAME(CoreViewGetFrame(system:view:));

void SwiftUICoreViewSetFrame(SwiftUIViewSystem system, id view, CGRect frame) SWIFTUI_SWIFT_NAME(CoreViewSetFrame(system:view:frame:));

void SwiftUICoreViewSetGeometry(
    SwiftUIViewSystem system, id view,
    BOOL useViewAPIs, BOOL positionChanged,
    BOOL boundsOriginChanged, BOOL boundsSizeChanged,
    CGPoint position, CGRect bounds
) SWIFTUI_SWIFT_NAME(CoreViewSetGeometry(system:view:useViewAPIs:positionChanged:boundsOriginChanged:boundsSizeChanged:position:bounds:));

void SwiftUICoreViewSetMaskGeometry(
    SwiftUIViewSystem system, id view,
    CGRect bounds
) SWIFTUI_SWIFT_NAME(CoreViewSetMaskGeometry(system:view:bounds:));

// MARK: - Filters and Shadow

void SwiftUICoreViewSetCompositingFilter(SwiftUIViewSystem system, id view, id _Nullable filter) SWIFTUI_SWIFT_NAME(CoreViewSetCompositingFilter(system:view:filter:));

void SwiftUICoreViewSetFilters(SwiftUIViewSystem system, id view, NSArray * _Nullable filters) SWIFTUI_SWIFT_NAME(CoreViewSetFilters(system:view:filters:));

void SwiftUICoreViewSetShadow(
    SwiftUIViewSystem system, id view,
    CGColorRef _Nullable color, CGFloat radius,
    CGSize offset
) SWIFTUI_SWIFT_NAME(CoreViewSetShadow(system:view:color:radius:offset:));

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION

// MARK: - Intelligence Light Source

id _Nullable SwiftUICoreViewMakeIntelligenceLightSourceView(BOOL reactive) SWIFTUI_SWIFT_NAME(CoreViewMakeIntelligenceLightSourceView(reactive:));

void SwiftUICoreViewUpdateIntelligenceLightSourceView(id view, BOOL reactive) SWIFTUI_SWIFT_NAME(CoreViewUpdateIntelligenceLightSourceView(view:reactive:));

#endif /* SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION */

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* SwiftUICoreViewFunctions_h */
