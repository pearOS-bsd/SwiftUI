//
//  AXSettings_Private.h
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: WIP

#ifndef AXSettings_Private_h
#define AXSettings_Private_h

#include "SwiftUIBase.h"
#include "AXAutomationType.h"

#if defined(__OBJC__) && SWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXTERN_C_BEGIN

SWIFTUI_EXPORT
Boolean _AXSPhotosensitiveMitigationEnabled(void);

SWIFTUI_EXPORT
NSNotificationName _Nullable const kAXSPhotosensitiveMitigationEnabledNotification;

#if __has_include(<UIKit/UIKit.h>)

SWIFTUI_EXPORT
Boolean _AXSAccessibilityEnabled(void);

SWIFTUI_EXPORT
Boolean _AXSFullKeyboardAccessEnabled(void);

SWIFTUI_EXPORT
NSNotificationName _Nullable const kAXSIncreaseButtonLegibilityNotification;

SWIFTUI_EXPORT
NSNotificationName _Nullable const kAXSFullKeyboardAccessEnabledNotification;

SWIFTUI_EXPORT
NSNotificationName _Nullable const kAXSCommandAndControlEnabledNotification;

SWIFTUI_EXPORT
NSNotificationName _Nullable const kAXSHoverTextEnabledNotification;

#endif /* __has_include(<UIKit/UIKit.h>) */

SWIFTUI_EXTERN_C_END

#if __has_include(<UIKit/UIKit.h>)

@interface NSObject (SwiftUIAccessibilityAutomation)
- (AXAutomationType)_accessibilityAutomationType;
@end

#endif /* __has_include(<UIKit/UIKit.h>) */

SWIFTUI_ASSUME_NONNULL_END

#endif /* defined(__OBJC__) && SWIFTUI_TARGET_OS_DARWIN */

#endif /* AXSettings_Private_h */
