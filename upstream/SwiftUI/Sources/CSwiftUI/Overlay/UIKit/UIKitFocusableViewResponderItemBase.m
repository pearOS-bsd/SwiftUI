//
//  UIKitFocusableViewResponderItemBase.m
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#import "UIKitFocusableViewResponderItemBase.h"

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION

@implementation SwiftUIUIKitFocusableViewResponderItemBase

- (NSString *)swiftui_focusGroupIdentifier {
    return nil;
}

- (NSString *)focusGroupIdentifier {
    return self.swiftui_focusGroupIdentifier;
}

@end

#endif
