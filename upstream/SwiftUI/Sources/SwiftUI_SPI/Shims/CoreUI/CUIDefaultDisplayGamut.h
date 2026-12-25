//
//  CUIDefaultDisplayGamut.h
//  SwiftUI_SPI
//
//  Audited for 6.0.87
//  Status: Complete

#ifndef CUIDefaultDisplayGamut_h
#define CUIDefaultDisplayGamut_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN && SWIFTUI_LINK_COREUI

#include <CoreUI/CUIDisplayGamut.h>

SWIFTUI_EXPORT
CUIDisplayGamut _CUIDefaultDisplayGamut();

#endif /* SWIFTUI_TARGET_OS_DARWIN && SWIFTUI_LINK_COREUI */

#endif /* CUIDefaultDisplayGamut_h */
