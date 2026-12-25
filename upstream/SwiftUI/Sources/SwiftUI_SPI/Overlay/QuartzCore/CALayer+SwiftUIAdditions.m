//
//  CALayer+SwiftUIAdditions.m
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#import "CALayer+SwiftUIAdditions.h"
#import "CANullAction.h"

#if __has_include(<QuartzCore/QuartzCore.h>)

// MARK: - _SwiftUI_NoAnimationDelegate

/// A class whose sole purpose is to act as a CALayer delegate that
/// suppresses all implicit animations by returning kCFNull.
/// Used as a class object (not an instance) — the class method
/// +actionForLayer:forKey: is dispatched via the metaclass.
@interface _SwiftUI_NoAnimationDelegate : NSObject
@end

@implementation _SwiftUI_NoAnimationDelegate

+ (id<CAAction>)actionForLayer:(CALayer *)layer forKey:(NSString *)event {
    return _CANullAction();
}

@end

// MARK: - CALayer (SwiftUIAdditions)

@implementation CALayer (SwiftUIAdditions)

- (uint64_t)swiftUI_viewTestProperties {
    NSNumber *properties = [self valueForKey:@"_swiftUI_viewTestProperties"];
    return properties.integerValue;
}

- (void)setSwiftUI_viewTestProperties:(uint64_t)properties {
    [self setValue:[NSNumber numberWithUnsignedLongLong:properties] forKey:@"_swiftUI_viewTestProperties"];
}

- (int64_t)swiftUI_displayListID {
    NSNumber *value = [self valueForKey:@"_swiftUI_displayListID"];
    if (value == nil) {
        return INT64_MAX;
    }
    return value.integerValue;
}

- (void)setSwiftUI_displayListID:(int64_t)displayListID {
    [self setValue:[NSNumber numberWithInteger:displayListID] forKey:@"_swiftUI_displayListID"];
}

- (void)swiftUI_setNoAnimationDelegate {
    self.delegate = (id)[_SwiftUI_NoAnimationDelegate class];
}

@end

#endif /* __has_include(<QuartzCore/QuartzCore.h>) */
