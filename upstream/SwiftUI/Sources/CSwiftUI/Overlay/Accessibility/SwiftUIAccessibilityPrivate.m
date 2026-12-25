//
//  SwiftUIAccessibilityPrivate.m
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#import "SwiftUIAccessibilityPrivate.h"
#import "../Foundation/SwiftUI+NSObject.h"

#if SWIFTUI_TARGET_OS_DARWIN

#import <objc/runtime.h>

@implementation NSObject (SwiftUIAccessibilityPrivate)
- (BOOL (^)(void))accessibilitySwiftUIDefaultActionStoredBlock {
    return objc_getAssociatedObject(self, @selector(accessibilitySwiftUIDefaultActionStoredBlock));
}

- (void)setAccessibilitySwiftUIDefaultActionStoredBlock:(BOOL (^)(void))block {
    objc_setAssociatedObject(self, @selector(accessibilitySwiftUIDefaultActionStoredBlock), block, OBJC_ASSOCIATION_COPY);
}

- (id)accessibilitySwiftUIStoredLinkRotor {
    return objc_getAssociatedObject(self, @selector(accessibilitySwiftUIStoredLinkRotor));
}

- (void)setAccessibilitySwiftUIStoredLinkRotor:(id)rotor {
    objc_setAssociatedObject(self, @selector(accessibilitySwiftUIStoredLinkRotor), rotor, OBJC_ASSOCIATION_RETAIN);
}

#if SWIFTUI_TARGET_OS_OSX
- (AXAttributeLockSource)accessibilityLockSourceForAttribute:(NSAccessibilityAttributeName)attribute {
    NSDictionary<NSAccessibilityAttributeName, NSNumber *> *sources = objc_getAssociatedObject(self, @selector(accessibilityLockSourceForAttribute:));
    return [sources[attribute] integerValue];
}

- (void)setAccessibilityLockSource:(AXAttributeLockSource)source forAttribute:(NSAccessibilityAttributeName)attribute {
    NSMutableDictionary<NSAccessibilityAttributeName, NSNumber *> *sources = objc_getAssociatedObject(self, @selector(accessibilityLockSourceForAttribute:));
    if (sources == nil) {
        sources = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(self, @selector(accessibilityLockSourceForAttribute:), sources, OBJC_ASSOCIATION_RETAIN);
    }
    sources[attribute] = @(source);
}

- (BOOL)_accessibilityAllowsAutomationElements {
    NSNumber *value = objc_getAssociatedObject(self, @selector(_accessibilityAllowsAutomationElements));
    return value.boolValue;
}

- (void)set_accessibilityAllowsAutomationElements:(BOOL)value {
    objc_setAssociatedObject(self, @selector(_accessibilityAllowsAutomationElements), @(value), OBJC_ASSOCIATION_RETAIN);
}
#endif
@end

#endif /* SWIFTUI_TARGET_OS_DARWIN */
