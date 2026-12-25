//
//  SwiftUITesting_Swizzles+UIKit.m
//  CSwiftUI
//
//  Audited for 6.0.87
//  Status: Complete

#include "SwiftUITesting_Swizzles+UIKit.h"
#include "SwiftUITesting_Swizzles.h"

#if SWIFTUI_TARGET_OS_IOS || SWIFTUI_TARGET_OS_VISION

@implementation UIScreen (SwiftUITesting_Swizzles)
+ (void)_performSwiftUITestingOverrides {
    _SwizzleMethods(UIScreen.class, @selector(scale), @selector(_SwiftUITesting_currentScreenScale));
    _SwizzleMethods(UIScreen.class, @selector(_wantsWideContentMargins), @selector(_SwiftUITesting_wantsWideContentMargins));
}

- (CGFloat)_SwiftUITesting_currentScreenScale {
    return 2.0;
}

- (BOOL)_SwiftUITesting_wantsWideContentMargins {
    return NO;
}
@end

@implementation UICollectionView (SwiftUITesting_Swizzles)
+ (void)_performSwiftUITestingOverrides {
    #if !SWIFTUI_TARGET_OS_VISION
    _SwizzleMethods(UICollectionView.class, @selector(_viewAnimationsForCurrentUpdateWithCollectionViewAnimator:), @selector(_SwiftUITesting__viewAnimationsForCurrentUpdateWithCollectionViewAnimator:));
    #endif
}

- (id)_SwiftUITesting__viewAnimationsForCurrentUpdateWithCollectionViewAnimator:(id)arg1 {
    return nil;
}
@end
#endif
