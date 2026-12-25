//
//  CATransactionCompletionItem.h
//  CSwiftUI

#ifndef CATransactionCompletionItem_h
#define CATransactionCompletionItem_h

#include "SwiftUIBase.h"

#if __has_include(<QuartzCore/QuartzCore.h>)

#import <QuartzCore/QuartzCore.h>
#import "Shims/QuartzCore/QuartzCore_Private.h"

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXPORT
CATransactionCompletionItem * _Nullable _CATransactionCompletionItem(void);

SWIFTUI_ASSUME_NONNULL_END

#endif /* __has_include(<QuartzCore/QuartzCore.h>) */

#endif /* CATransactionCompletionItem_h */

