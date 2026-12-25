//
//  CoreGlue.h
//  SwiftUI_SPI
//
//  Audited for 3.5.2
//  Status: Complete

#ifndef CoreGlue_h
#define CoreGlue_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

id _initializeCoreGlue();
id _initializeCoreGlue2();

#endif

#endif /* CoreGlue_h */
