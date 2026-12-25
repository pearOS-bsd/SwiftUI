//
//  GraphicsServices.h
//  SwiftUI_SPI
//
//  Status: Complete

#ifndef GraphicsServices_h
#define GraphicsServices_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

SWIFTUI_ASSUME_NONNULL_BEGIN

NSString * _SimulatorSystemRootDirectory(void);

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* GraphicsServices_h */
