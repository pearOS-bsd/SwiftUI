//
//  UITraitCollection+Private.m
//  CSwiftUI
//
//  Status: Complete

#import "UITraitCollection+Private.h"
#import "Shims/SwiftUIShims.h"

#if __has_include(<UIKit/UIKit.h>)
#import <objc/runtime.h>

@implementation UITraitCollection (SwiftUI_Private)

- (UITraitCollection *)_traitCollectionByRemovingEnvironmentWrapper_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(UITraitCollection *, @"_traitCollectionByRemovingEnvironmentWrapper", self);
    return func(self, selector);
}

- (_UIBacklightLuminance)_backlightLuminance_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(_UIBacklightLuminance, @"_backlightLuminance", _UIBacklightLuminanceNormal);
    return func(self, selector);
}

- (NSInteger)_userInterfaceRenderingMode_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(NSInteger, @"_userInterfaceRenderingMode", 0);
    return func(self, selector);
}

- (SwiftUIHDRHeadroomUsage)_headroomUsage_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(SwiftUIHDRHeadroomUsage, @"_headroomUsage", SwiftUIHDRHeadroomUsageUnspecified);
    return func(self, selector);
}

- (CGFloat)displayCornerRadius_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(CGFloat, @"displayCornerRadius", 0.0);
    return func(self, selector);
}

- (_UIUserInterfaceVibrancy)_vibrancy_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(_UIUserInterfaceVibrancy, @"_vibrancy", _UIUserInterfaceVibrancyUnspecified);
    return func(self, selector);
}

#if SWIFTUI_TARGET_OS_VISION
- (RSSPlacementTarget *)mrui_placementTarget_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(RSSPlacementTarget *, @"mrui_placementTarget", nil);
    return func(self, selector);
}

- (CGFloat)_pointsPerMeter_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(CGFloat, @"_pointsPerMeter", 0);
    return func(self, selector);
}

- (NSInteger)_platterGroundingShadowVisibility_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(NSInteger, @"_platterGroundingShadowVisibility", 0);
    return func(self, selector);
}

- (BOOL)mrui_ornamentStatus_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(BOOL, @"mrui_ornamentStatus", NO);
    return func(self, selector);
}

- (NSInteger)_containerVibrancy_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(NSInteger, @"_containerVibrancy", -1);
    return func(self, selector);
}

- (NSInteger)_platterStatus_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(NSInteger, @"_platterStatus", 0);
    return func(self, selector);
}
#endif

#if SWIFTUI_LINK_BACKLIGHTSERVICES
- (BLSUpdateFidelity)_updateFidelity_swiftui_safe_wrapper {
    SWIFTUI_SAFE_WRAPPER_IMP(BLSUpdateFidelity, @"_updateFidelity", BLSUpdateFidelityUnspecified);
    return func(self, selector);
}
#endif

@end

#endif /* __has_include(<UIKit/UIKit.h>) */
