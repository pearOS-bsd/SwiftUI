//
//  SwiftUIAppKitSubviews.h
//  SwiftUI_SPI
//
//  Status: Complete
//  Audited for 6.5.4

#ifndef SwiftUIAppKitSubviews_h
#define SwiftUIAppKitSubviews_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

SWIFTUI_ASSUME_NONNULL_BEGIN

void _SwiftUIAppKitAddSubview(id child, id parent, NSUInteger index) SWIFTUI_SWIFT_NAME(_AppKitAddSubview(child:parent:index:));

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* SwiftUIAppKitSubviews_h */
