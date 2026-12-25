//
//  SwiftUIAccessibilityPrivate.h
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef SwiftUIAccessibilityPrivate_h
#define SwiftUIAccessibilityPrivate_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import <Foundation/Foundation.h>
#if SWIFTUI_TARGET_OS_OSX
#import <AppKit/AppKit.h>
#endif

SWIFTUI_ASSUME_NONNULL_BEGIN

#if SWIFTUI_TARGET_OS_OSX
typedef SWIFTUI_ENUM(NSInteger, AXAttributeLockSource) {
    AXAttributeLockSourceNone = 0,
    AXAttributeLockSourceSwiftUI = 1,
};
#endif

@interface NSObject (SwiftUIAccessibilityPrivate)
+ (BOOL)_isFromSwiftUI;
- (void)_performSelector:(SEL)selector withObject:(nullable id)object;

@property (nonatomic, nullable, copy) BOOL (^accessibilitySwiftUIDefaultActionStoredBlock)(void);
@property (nonatomic, nullable, strong) id accessibilitySwiftUIStoredLinkRotor;
@property (nonatomic, nullable, strong) id accessibilityNodeForPlatformElement;

#if SWIFTUI_TARGET_OS_OSX
@property (nonatomic) BOOL _accessibilityAllowsAutomationElements;
- (AXAttributeLockSource)accessibilityLockSourceForAttribute:(NSAccessibilityAttributeName)attribute SWIFTUI_SWIFT_NAME(accessibilityLockSource(for:));
- (void)setAccessibilityLockSource:(AXAttributeLockSource)source forAttribute:(NSAccessibilityAttributeName)attribute SWIFTUI_SWIFT_NAME(setAccessibilityLockSource(_:for:));
#endif
@end

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* SwiftUIAccessibilityPrivate_h */
