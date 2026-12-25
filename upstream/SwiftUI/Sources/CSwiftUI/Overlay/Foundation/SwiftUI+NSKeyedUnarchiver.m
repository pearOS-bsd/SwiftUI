//
//  SwiftUI+NSKeyedUnarchiver.m
//  CSwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

#import "SwiftUI+NSKeyedUnarchiver.h"

#if SWIFTUI_TARGET_OS_DARWIN

@implementation NSKeyedUnarchiver (SwiftUI)
+ (NSObject * _Nullable)swiftui_unarchiveTopLevelLNActionWithData:(NSData *)data
                                                             error:(NSError * _Nullable * _Nullable)error {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    return [self unarchiveTopLevelObjectWithData:data error:error];
#pragma clang diagnostic pop
}
@end

#endif /* SWIFTUI_TARGET_OS_DARWIN */
