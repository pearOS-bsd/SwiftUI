//
//  SwiftUITesting_Swizzles+UIKit.h
//  CSwiftUI
//
//  Audited for 6.0.87
//  Status: Complete

#ifndef SwiftUITesting_Swizzles_UIKit_h
#define SwiftUITesting_Swizzles_UIKit_h

#include "SwiftUIBase.h"

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION
#include <UIKit/UIKit.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

@interface UIScreen (SwiftUITesting_Swizzles)
+ (void)_performSwiftUITestingOverrides;
- (CGFloat)_SwiftUITesting_currentScreenScale;
- (BOOL)_SwiftUITesting_wantsWideContentMargins;
@end

@interface UICollectionView (SwiftUITesting_Swizzles)
+ (void)_performSwiftUITestingOverrides;
- (id)_SwiftUITesting__viewAnimationsForCurrentUpdateWithCollectionViewAnimator:(id)arg1;
@end

SWIFTUI_ASSUME_NONNULL_END

#endif /* SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION */

#endif /* SwiftUITesting_Swizzles_UIKit_h */
