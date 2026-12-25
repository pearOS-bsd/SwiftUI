//
//  UITraitCollection+Private.h
//  CSwiftUI
//
//  Status: Complete

#ifndef UITraitCollection_Private_h
#define UITraitCollection_Private_h

#include "SwiftUIBase.h"

#if __has_include(<UIKit/UIKit.h>)

#import <UIKit/UIKit.h>
#include "Shims/UIKit/UIUserInterfaceVibrancy.h"
#include "Shims/UIKit/UIBacklightLuminance.h"
#if SWIFTUI_LINK_BACKLIGHTSERVICES
#import <BacklightServices/BacklightServices.h>
#endif

NS_HEADER_AUDIT_BEGIN(nullability, sendability)

typedef NS_ENUM(NSInteger, SwiftUIHDRHeadroomUsage) {
    SwiftUIHDRHeadroomUsageUnspecified = -1,
    SwiftUIHDRHeadroomUsageDisabled = 0,
    SwiftUIHDRHeadroomUsageEnabled = 1,
};

#if SWIFTUI_TARGET_OS_VISION
@interface RSSPlacementTarget : NSObject
- (NSUInteger)anchoredPlane;
@end
#endif

@interface UITraitCollection (SwiftUI_Private)

@property (nonatomic, readonly) UITraitCollection *_traitCollectionByRemovingEnvironmentWrapper_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(_traitCollectionByRemovingEnvironmentWrapper);
@property (nonatomic, readonly) _UIBacklightLuminance _backlightLuminance_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(_backlightLuminance);
@property (nonatomic, readonly) SwiftUIHDRHeadroomUsage _headroomUsage_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(_headroomUsage);
@property (nonatomic, readonly) NSInteger _userInterfaceRenderingMode_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(_userInterfaceRenderingMode);
@property (nonatomic, readonly) CGFloat displayCornerRadius_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(displayCornerRadius);
@property (nonatomic, readonly) _UIUserInterfaceVibrancy _vibrancy_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(_vibrancy);

#if SWIFTUI_TARGET_OS_VISION
@property (nonatomic, readonly, nullable) RSSPlacementTarget *mrui_placementTarget_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(mrui_placementTarget);
@property (nonatomic, readonly) CGFloat _pointsPerMeter_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(_pointsPerMeter);
@property (nonatomic, readonly) NSInteger _platterGroundingShadowVisibility_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(_platterGroundingShadowVisibility);
@property (nonatomic, readonly) BOOL mrui_ornamentStatus_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(mrui_ornamentStatus);
@property (nonatomic, readonly) NSInteger _containerVibrancy_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(_containerVibrancy);
@property (nonatomic, readonly) NSInteger _platterStatus_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(_platterStatus);
#endif

#if SWIFTUI_LINK_BACKLIGHTSERVICES
@property (nonatomic, readonly) BLSUpdateFidelity _updateFidelity_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(_updateFidelity);
#endif

@end

SWIFTUI_EXPORT
const CGFloat _UITraitCollectionDisplayCornerRadiusUnspecified;

NS_HEADER_AUDIT_END(nullability, sendability)

#endif /* __has_include(<UIKit/UIKit.h>) */

#endif /* UITraitCollection_Private_h */
