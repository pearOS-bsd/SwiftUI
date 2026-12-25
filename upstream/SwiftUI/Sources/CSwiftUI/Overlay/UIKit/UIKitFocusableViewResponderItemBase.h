//
//  UIKitFocusableViewResponderItemBase.h
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#ifndef UIKitFocusableViewResponderItemBase_h
#define UIKitFocusableViewResponderItemBase_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION

#import <UIKit/UIKit.h>

SWIFTUI_SWIFT_NAME(UIKitFocusableViewResponderItemBase)
@interface SwiftUIUIKitFocusableViewResponderItemBase : UIResponder
@property (nonatomic, readonly, nullable) NSString *swiftui_focusGroupIdentifier;
@end

#endif

#endif /* UIKitFocusableViewResponderItemBase_h */
