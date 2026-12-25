//
//  SwiftUI+UIView.m
//  CSwiftUI

#import "SwiftUI+UIView.h"

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION

#include "Shims/UIKit/UIKit_Private.h"

UIView * _UIKitCreateCustomView(Class class, CALayer *layer) {
    return [[class alloc] _initWithLayer:layer];
}

#endif /* SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION */

