//
//  AppKit_Private.h
//  SwiftUI_SPI
//
//  Status: WIP

#ifndef AppKit_Private_h
#define AppKit_Private_h

#include "SwiftUIBase.h"

#if __has_include(<AppKit/AppKit.h>)

#import <AppKit/AppKit.h>
#import "NSButton_Private.h"
#import "NSTextField_Private.h"

SWIFTUI_ASSUME_NONNULL_BEGIN

SWIFTUI_EXTERN_C_BEGIN

SWIFTUI_EXPORT
Class _Nullable AXNSTableViewCellMockElementClass(void);

SWIFTUI_EXPORT
Class _Nullable AXNSTableRowClass(void);

SWIFTUI_EXPORT
void NSAccessibilityBeginInternalAccessors(void);

SWIFTUI_EXPORT
void NSAccessibilityEndInternalAccessors(void);

SWIFTUI_EXPORT
id _Nullable NSAccessibilityEntryPointValueForAttribute(id element, NSAccessibilityAttributeName attribute);

SWIFTUI_EXPORT
NSArray * _Nullable NSAccessibilityEntryPointActionNames(id element);

SWIFTUI_EXPORT
NSString * _Nullable NSAccessibilityEntryPointActionDescription(id element, NSAccessibilityActionName action);

SWIFTUI_EXPORT
BOOL NSAccessibilityEntryPointPerformAction(id element, NSAccessibilityActionName action);

SWIFTUI_EXPORT
void NSAccessibilitySetOverridesAlwaysTakePrecedence(id element, BOOL flag);

SWIFTUI_EXPORT
BOOL NSAccessibilityReceivedRequests(void);

SWIFTUI_EXPORT
BOOL NSAccessibilityEnhancedUserInterfaceEnabled(void);

SWIFTUI_EXPORT
BOOL NSAccessibilityShouldShowAllObjectsForAccessibility(void);

SWIFTUI_EXPORT
NSArray * _Nullable NSAccessibilityUnignoredChildrenInNavigationOrder(NSArray *originalChildren);

SWIFTUI_EXPORT
BOOL _SwiftUI_AppIsViewBridgeService(void);

SWIFTUI_EXPORT
NSString * const NSAccessibilityFocusedElementKey;

SWIFTUI_EXPORT
NSString * const NSAccessibilityAssistiveTechnologyKey;

SWIFTUI_EXPORT
NSAccessibilityAttributeName const _NSAccessibilityFrameAttribute;

SWIFTUI_EXPORT
NSAccessibilityAttributeName const NSAccessibilityIsAccessibilityElementAttribute;

SWIFTUI_EXPORT
NSAccessibilityAttributeName const NSAccessibilityAttributedUserInputLabelsAttribute;

typedef SWIFTUI_ENUM(NSInteger, NSAccessibilityContainerType) {
    NSAccessibilityContainerTypeNone = 0,
    NSAccessibilityContainerTypeDataTable = 40,
};

SWIFTUI_EXPORT
NSString * const NSServicesMenuName;

SWIFTUI_EXPORT
NSString * const NSRecentDocumentsMenuName;

SWIFTUI_EXPORT
NSString * const NSRevertDocumentMenuName;

SWIFTUI_EXPORT
NSString * const NSShareDocumentMenuName;

SWIFTUI_EXPORT
NSNotificationName const NSWindowDidOrderOnScreenNotification;

SWIFTUI_EXPORT
NSNotificationName const NSWindowDidOrderOffScreenNotification;

SWIFTUI_EXTERN_C_END

@interface NSObject (SwiftUI_SPI)
- (BOOL)_accessibilitySetOverrideValue:(nullable id)value forAttribute:(NSAccessibilityAttributeName)attribute SWIFTUI_SWIFT_NAME(_accessibilitySetOverrideValue(_:for:));
- (BOOL)_accessibilitySetOverrideHandler:(id _Nullable (^ _Nullable)(void))handler forAttribute:(NSAccessibilityAttributeName)attribute SWIFTUI_SWIFT_NAME(_accessibilitySetOverrideHandler(_:for:));
@end

@interface NSApplication (SwiftUI_SPI)

- (BOOL)_shouldLoadMainNibNamed:(nullable NSString *)name;
- (BOOL)_shouldLoadMainStoryboardNamed:(nullable NSString *)name;

- (void)markAppLaunchComplete_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(markAppLaunchComplete());

- (void)startedTest_swiftui_safe_wrapper:(nullable NSString *)name SWIFTUI_SWIFT_NAME(startedTest(_:));
- (void)finishedTest_swiftui_safe_wrapper:(nullable NSString *)name extraResults:(nullable id)extraResults SWIFTUI_SWIFT_NAME(finishedTest(_:extraResults:));
- (void)failedTest_swiftui_safe_wrapper:(nullable NSString *)name withFailure:(nullable NSError*)failure SWIFTUI_SWIFT_NAME(failedTest(_:withFailure:));
@end

typedef SWIFTUI_ENUM(NSInteger, NSViewVibrantBlendingStyle) {
    NSViewVibrantBlendingStyle_0 = 0,
    NSViewVibrantBlendingStyle_1 = 1,
};

typedef SWIFTUI_ENUM(NSInteger, NSViewSemanticContext) {
    NSViewSemanticContextUnspecified = 0,
    NSViewSemanticContextWindow = 1,
    NSViewSemanticContextStatusBar = 2,
    NSViewSemanticContextTitlebar = 3,
    NSViewSemanticContextToolbar = 4,
    NSViewSemanticContextSourceList = 5,
    NSViewSemanticContextMenu = 6,
    NSViewSemanticContextSidebar = 7,
    NSViewSemanticContextForm = 8,
};

@interface NSAppearance (SwiftUI_SPI)
- (nullable NSAppearance *)appearanceByApplyingTintColor:(NSColor *)tintColor;
- (CGSize)_frameSizeForWidget_swiftui_safe_wrapper:(NSDictionary *)options SWIFTUI_SWIFT_NAME(_frameSize(forWidget:));
- (NSEdgeInsets)_alignmentRectInsetsForWidget_swiftui_safe_wrapper:(NSDictionary *)options SWIFTUI_SWIFT_NAME(_alignmentRectInsets(forWidget:));
@end

@interface NSColor (SwiftUI_SPI)
- (nullable NSColor *)_colorForSelectedTextBackground_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(_colorForSelectedTextBackground());
@end

@interface NSProgressIndicator (SwiftUI_SPI)
@property (nullable, strong) NSFont *font;
@end

@interface NSSliderCell (SwiftUI_SPI)
- (NSInteger)closestTickMarkIndexToValue:(double)value;
@end

@interface NSSegmentedControl (SwiftUI_SPI)
- (void)setAccessibilityIdentifier:(nullable NSString *)identifier forSegment:(NSInteger)segment;
@end

@interface NSSegmentedCell (SwiftUI_SPI)
- (double)_menuDelayTimeForSegment:(NSInteger)segment SWIFTUI_SWIFT_NAME(_menuDelayTime(forSegment:));
- (void)_setKeySegment:(NSInteger)segment;
- (CGSize)_cellSizeForBounds:(CGRect)bounds distribution:(NSSegmentDistribution)distribution SWIFTUI_SWIFT_NAME(_cellSize(forBounds:distribution:));
- (void)setAccessibilityLabel:(nullable NSString *)label forSegment:(NSInteger)segment;
@end

@interface NSEvent (SwiftUI_SPI)
- (BOOL)_matchesKeyEquivalent:(NSString *)characters modifierMask:(NSEventModifierFlags)modifierMask;
@end

@interface NSMenu (SwiftUI_SPI)
@property (readonly, getter=isMenuWindowVisible) BOOL menuWindowVisible;
+ (void)_setAlwaysCallDelegateBeforeSidebandUpdaters_swiftui_safe_wrapper:(BOOL)value SWIFTUI_SWIFT_NAME(_setAlwaysCallDelegateBeforeSidebandUpdaters(_:));
+ (void)_setAlwaysInstallWindowTabItems_swiftui_safe_wrapper:(BOOL)value SWIFTUI_SWIFT_NAME(_setAlwaysInstallWindowTabItems(_:));
+ (nullable NSArray *)_menusWithName:(NSString *)name SWIFTUI_SWIFT_NAME(_menus(withName:));
- (void)_setMenuName:(NSString *)name;
- (void)_popUpMenuRelativeToRect:(CGRect)rect
                          inView:(NSView *)view
                           width:(CGFloat)width
                           flags:(NSUInteger)flags
       selectedItemIndexProvider:(NSInteger (^)(void))selectedItemIndexProvider
    SWIFTUI_SWIFT_NAME(_popUpMenu(relativeTo:in:width:flags:selectedItemIndexProvider:));
@end

@interface NSMenuItem (SwiftUI_SPI)
- (void)setSectionHeader:(BOOL)value;
- (void)_setMatchImageToControlSize:(BOOL)value SWIFTUI_SWIFT_NAME(_setMatchImageToControlSize(_:));
- (void)_setIsAlternateDespiteNonmatchingModifiers:(BOOL)value SWIFTUI_SWIFT_NAME(_setIsAlternateDespiteNonmatchingModifiers(_:));
@end

@interface NSDocumentController (SwiftUI_SPI)
+ (void)_setUsingModernDocuments_swiftui_safe_wrapper:(BOOL)value SWIFTUI_SWIFT_NAME(_setUsingModernDocuments(_:));
@end

@interface NSImage (SwiftUI_SPI)
@property (nullable, copy) NSString *_defaultAccessibilityDescription;
- (NSImage *)_imageByApplyingTintColor:(NSColor *)color SWIFTUI_SWIFT_NAME(_image(byApplyingTintColor:));
@end

@interface NSWorkspace (SwiftUI_SPI)
@property (readonly, getter=isAccessibilityFullKeyboardAccessEnabled) BOOL accessibilityFullKeyboardAccessEnabled;
@property (readonly) BOOL accessibilityDisplayShouldShowToolbarButtonShapes_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(accessibilityDisplayShouldShowToolbarButtonShapes);
@property (readonly) BOOL accessibilityDisplayShouldReduceHoverReveal_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(accessibilityDisplayShouldReduceHoverReveal);
@end

@interface NSView (SwiftUI_SPI)
- (nullable id)accessibilityFocusedUIElement;
- (nullable NSView *)designatedFocusRingView SWIFTUI_SWIFT_NAME(designatedFocusRing());
- (void)showActiveFirstResponderIndication;
- (void)hideActiveFirstResponderIndication;
- (void)_primitiveSetNextKeyView:(nullable NSView *)view SWIFTUI_SWIFT_NAME(_primitiveSetNextKeyView(_:));
- (void)_primitiveSetPreviousKeyView:(nullable NSView *)view SWIFTUI_SWIFT_NAME(_primitiveSetPreviousKeyView(_:));
- (void)_setDefaultKeyViewLoop;
- (nullable NSView *)_recursiveSetDefaultKeyViewLoop;
- (void)_recursiveGatherAllKeyViewCandidatesInArray:(NSMutableArray *)array SWIFTUI_SWIFT_NAME(_recursiveGatherAllKeyViewCandidates(in:));
- (void)_windowChangedKeyState;
@property (readonly) NSViewSemanticContext _effectiveSemanticContext_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(_effectiveSemanticContext);
@end

@interface NSResponder (SwiftUI_SPI)
- (nullable NSResponder *)_firstResponderForEvent:(NSEvent *)event SWIFTUI_SWIFT_NAME(_firstResponder(for:));
@end

@interface NSWindow (SwiftUITitlebar)
- (void)setTitlebarHidden_swiftui_safe_wrapper:(BOOL)hidden SWIFTUI_SWIFT_NAME(_setTitlebarHidden(_:));
- (void)setTitlebarAlphaValue_swiftui_safe_wrapper:(double)value animated:(BOOL)animated SWIFTUI_SWIFT_NAME(_setTitlebarAlphaValue(_:animated:));
@end

@interface NSPopover (SwiftUI_SPI)
- (void)setSafeAreaContentSize_swiftui_safe_wrapper:(NSSize)size SWIFTUI_SWIFT_NAME(_setSafeAreaContentSize(_:));
@end

typedef SWIFTUI_OPTIONS(NSUInteger, NSWindowShadowOptions) {
    NSWindowShadowOptionsNone = 0,
    NSWindowShadowOptionsMenu = 1 << 1,
};

@protocol NSWindowSwiftUIDelegate;

@interface NSWindow (SwiftUI_SPI)
@property (nonatomic, readonly) BOOL _keyViewRedirectionDisabled;
@property (nonatomic, readonly) NSWindowShadowOptions shadowOptions;
@property (readonly) BOOL _hasActiveAppearanceIgnoringKeyFocus_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(_hasActiveAppearanceIgnoringKeyFocus);
@property (readonly) BOOL hasMainAppearance_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(hasMainAppearance);
@property (readonly) BOOL hasKeyAppearance_swiftui_safe_wrapper SWIFTUI_SWIFT_NAME(hasKeyAppearance);
+ (void)_postActiveFirstResponderChanged;
- (nullable NSImage *)_cornerMask;
- (void)addChildWindow:(NSWindow *)childWin ordered:(NSWindowOrderingMode)place shareKey:(BOOL)shareKey;
- (void)_setKeyViewLoopNeedsRecalc:(BOOL)value SWIFTUI_SWIFT_NAME(_setKeyViewLoopNeedsRecalc(_:));
- (void)_setKeyViewSelectionDirection:(NSSelectionDirection)direction SWIFTUI_SWIFT_NAME(_setKeyViewSelectionDirection(_:));
- (nullable NSView *)_accessibilityViewCorrectedForFieldEditor:(nullable NSView *)view SWIFTUI_SWIFT_NAME(_accessibilityViewCorrectedForFieldEditor(_:));
- (void)_accessibilitySetSwiftUIDelegate_swiftui_safe_wrapper:(nullable id<NSWindowSwiftUIDelegate>)delegate SWIFTUI_SWIFT_NAME(_accessibilitySetSwiftUIDelegate(_:));
@end

@interface NSAccessibilityRemoteUIElement : NSObject
+ (BOOL)isRemoteUIApp;
@end

@protocol NSWindowSwiftUIDelegate <NSObject>
@optional
- (nullable id)_accessibilityWindow:(NSWindow *)window focusedUIElementOverrideWithCurrentValue:(nullable id)currentValue;
@end

SWIFTUI_ASSUME_NONNULL_END

#endif /* __has_include(<AppKit/AppKit.h>) */

#endif /* AppKit_Private_h */
