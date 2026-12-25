//
//  SwiftUIShims.m
//  SwiftUI_SPI
//

#import "SwiftUIShims.h"

#if SWIFTUI_TARGET_OS_DARWIN

os_log_t swiftUIShimsLog(void) {
    static dispatch_once_t onceToken;
    static os_log_t log = NULL;
    dispatch_once(&onceToken, ^{
        log = os_log_create("org.pearos.SwiftUI", "Shims");
    });
    return log;
}

#endif /* SWIFTUI_TARGET_OS_DARWIN */
