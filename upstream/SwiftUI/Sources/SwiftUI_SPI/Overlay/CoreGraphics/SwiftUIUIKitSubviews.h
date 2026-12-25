//
//  SwiftUIUIKitSubviews.h
//  SwiftUI_SPI
//
//  Status: Complete
//  Audited for 6.5.4

#ifndef SwiftUIUIKitSubviews_h
#define SwiftUIUIKitSubviews_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_DARWIN

SWIFTUI_ASSUME_NONNULL_BEGIN

void _SwiftUIUIKitAddSubview(id child, id parent, NSInteger index) SWIFTUI_SWIFT_NAME(_UIKitAddSubview(child:parent:index:));

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_DARWIN */

#endif /* SwiftUIUIKitSubviews_h */
