//
//  SwiftUITesting_Swizzles.m
//  CSwiftUI
//
//  Audited for 6.0.87
//  Status: Complete

#include "SwiftUITesting_Swizzles.h"

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
#include <objc/runtime.h>
#include "SwiftUITesting_Swizzles+UIKit.h"

void _PerformTestingSwizzles() {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        [UIScreen _performSwiftUITestingOverrides];
        [UICollectionView _performSwiftUITestingOverrides];
    });
}

void _SwizzleMethods(Class class, SEL originalSelector, SEL swizzledSelector) {
    Method originalMethod = class_getInstanceMethod(class, originalSelector);
    Method swizzledMethod = class_getInstanceMethod(class, swizzledSelector);
    IMP swizzledImp = method_getImplementation(swizzledMethod);
    const char *swizzledTypeEncoding = method_getTypeEncoding(swizzledMethod);
    BOOL success = class_addMethod(class, originalSelector, swizzledImp, swizzledTypeEncoding);
    if (success) {
        IMP originalImp = method_getImplementation(originalMethod);
        const char *originalTypeEncoding = method_getTypeEncoding(originalMethod);
        class_replaceMethod(class, swizzledSelector, originalImp, originalTypeEncoding);
    } else {
        method_exchangeImplementations(originalMethod, swizzledMethod);
    }
}

#endif /* SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION */
