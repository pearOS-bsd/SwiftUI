//
//  SwiftUI+UIView.h
//  CSwiftUI

#ifndef SwiftUI_UIView_h
#define SwiftUI_UIView_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION

#import <UIKit/UIKit.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

UIView * _UIKitCreateCustomView(Class class, CALayer *layer);

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION */

#endif /* SwiftUI_UIView_h */

