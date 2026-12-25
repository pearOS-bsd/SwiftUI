//
//  HostingViewInvocationTarget.m
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#import "HostingViewInvocationTarget.h"

#if SWIFTUI_TARGET_OS_OSX

@implementation _SwiftUITSHostingViewInvocationTarget {
    void (^_handler)(SEL);
}

- (instancetype)initWithHandler:(void (^)(SEL))handler {
    _handler = [handler copy];
    return self;
}

- (NSMethodSignature *)methodSignatureForSelector:(SEL)selector {
    return [NSMethodSignature signatureWithObjCTypes:"v@:@"];
}

- (void)forwardInvocation:(NSInvocation *)invocation {
    _handler(invocation.selector);
}

@end

#endif /* SWIFTUI_TARGET_OS_OSX */
