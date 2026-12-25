//
//  CoreUI+UIUserInterfaceIdiom.h
//  SwiftUI_SPI
//
//  Audited for 6.4.41
//  Status: Complete

#ifndef CoreUI_UIUserInterfaceIdiom_h
#define CoreUI_UIUserInterfaceIdiom_h

#include "SwiftUIBase.h"

#if (SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION) && SWIFTUI_LINK_COREUI

#import <UIKit/UIKit.h>
#import <CoreUI/CUITypes.h>

SWIFTUI_EXPORT
CUIDeviceIdiom _CUIIdiomForIdiom(UIUserInterfaceIdiom idiom);

SWIFTUI_EXPORT
CUISubtype _CUISubtypeForIdiom(UIUserInterfaceIdiom idiom);

#endif /* (SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION) && SWIFTUI_LINK_COREUI */

#endif /* CoreUI_UIUserInterfaceIdiom_h */
