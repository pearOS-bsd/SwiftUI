//
//  SwiftUI+NSObject.m
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#import "SwiftUI+NSObject.h"

#if SWIFTUI_TARGET_OS_DARWIN

@implementation NSObject (SwiftUI)
+ (BOOL)_isFromSwiftUI {
    return NO;
}

- (void)_performSelector:(SEL)selector withObject:(id)object {
    if (object != nil) {
        void (*implementation)(id, SEL) = (void (*)(id, SEL))[object methodForSelector:selector];
        implementation(object, selector);
    }
}
@end

#endif /* SWIFTUI_TARGET_OS_DARWIN */
