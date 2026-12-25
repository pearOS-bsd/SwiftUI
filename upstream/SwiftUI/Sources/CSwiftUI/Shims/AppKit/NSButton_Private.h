//
//  NSButton_Private.h
//  SwiftUI_SPI
//
//  Audited for macOS 15.5

#ifndef NSButton_Private_h
#define NSButton_Private_h

#include "SwiftUIBase.h"

#if __has_include(<AppKit/AppKit.h>)
#include <AppKit/AppKit.h>

SWIFTUI_ASSUME_NONNULL_BEGIN

@interface NSControl (SwiftUI_SPI)
- (void)addTarget:(id)target action:(SEL)action forControlEvents:(unsigned long long)events;
- (void)removeTarget:(id)target action:(SEL)action forControlEvents:(unsigned long long)events;
- (BOOL)_shouldShowFirstResponderForCell:(NSCell *)cell;
@end

@interface NSButton (SwiftUI_SPI)
@property (nullable, strong) NSView *contentView;
@property NSInteger toolbarAppearance;
- (int)effectiveVibrancyBlendModeForAppearance:(NSAppearance *)appearance;
- (void)_setUsesCautionaryAppearanceWhenActionIsDestructive:(BOOL)destructive;
- (BOOL)_getIntrinsicArtworkSize:(CGSize *)size
            alignmentRectInsets:(NSEdgeInsets *)alignmentInsets
             idealContentInsets:(NSEdgeInsets *)contentInsets
               maxContentInsets:(nullable NSEdgeInsets *)maxContentInsets;
@end

typedef SWIFTUI_ENUM(NSInteger, NSPopUpButtonSizingBehavior) {
    NSPopUpButtonSizingBehaviorAutomatic = 0,
    NSPopUpButtonSizingBehaviorFitToSelectedItem = 1,
    NSPopUpButtonSizingBehaviorFitToLargestItem = 2,
};

@protocol NSPopUpButtonCellDelegate <NSObject>
@optional
- (void)popUpButtonCell:(nullable NSPopUpButtonCell *)cell willShowMenu:(nullable NSMenu *)menu SWIFTUI_SWIFT_NAME(popUpButtonCell(_:willShow:));
@end

@interface NSPopUpButton (SwiftUI_SPI)
@property NSPopUpButtonSizingBehavior sizingBehavior;
@end

@interface NSPopUpButtonCell (SwiftUI_SPI)
@property (nullable, weak) id<NSPopUpButtonCellDelegate> delegate;
@property BOOL matchMenuItemImageSizeToPopUp;
@property (nullable, copy) BOOL (^accessibilitySwiftUIDefaultActionStoredBlock)(void);
@end

SWIFTUI_ASSUME_NONNULL_END
#endif

#endif /* NSButton_Private_h */
