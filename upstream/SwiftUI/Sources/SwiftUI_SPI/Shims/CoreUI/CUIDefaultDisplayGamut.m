//
//  _CUIDefaultDisplayGamut.m
//  SwiftUI_SPI
//
//  Audited for 6.0.87
//  Status: Complete

#include "CUIDefaultDisplayGamut.h"

#if SWIFTUI_TARGET_OS_DARWIN && SWIFTUI_LINK_COREUI

@import MobileGestaltPrivate;

CUIDisplayGamut _CUIDefaultDisplayGamut() {
    static CUIDisplayGamut defaultGamut;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSString *answer = CFBridgingRelease(MGCopyAnswer((__bridge CFStringRef)@"ArtworkTraitDisplayGamut", nil));
        if ([answer isEqualToString:@"P3"]) {
            defaultGamut = CUIDisplayGamutP3;
        } else {
            defaultGamut = CUIDisplayGamutSRGB;
        }
    });
    return defaultGamut;
}

#endif /* SWIFTUI_TARGET_OS_DARWIN && SWIFTUI_LINK_COREUI */
