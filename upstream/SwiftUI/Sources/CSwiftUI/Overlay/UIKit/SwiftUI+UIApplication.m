//
//  SwiftUI+UIApplication.m
//  CSwiftUI
//
//  Audited for 6.0.87
//  Status: Complete

#include "SwiftUI+UIApplication.h"
#include "Shims/SwiftUIShims.h"

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
#include <objc/runtime.h>

UIContentSizeCategory _UIApplicationDefaultContentSizeCategory() {
    Class self = UIApplication.class;
    SWIFTUI_SAFE_WRAPPER_IMP(UIContentSizeCategory, @"_defaultContentSizeCategory", UIContentSizeCategoryLarge);
    return func(self, selector);
}

#endif /* SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION */
