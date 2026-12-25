//
//  AXSwiftUITraits.c
//  SwiftUI_SPI
//
//  Audited for 6.5.4
//  Status: Complete

#include "AXSwiftUITraits.h"

const AXSwiftUITraits AXSwiftUITraitsNone = 0;
const AXSwiftUITraits AXSwiftUITraitsButton = UINT64_C(1) << 0;
const AXSwiftUITraits AXSwiftUITraitsLink = UINT64_C(1) << 1;
const AXSwiftUITraits AXSwiftUITraitsImage = UINT64_C(1) << 2;
const AXSwiftUITraits AXSwiftUITraitsSelected = UINT64_C(1) << 3;
const AXSwiftUITraits AXSwiftUITraitsPlaysSound = UINT64_C(1) << 4;
const AXSwiftUITraits AXSwiftUITraitsKeyboardKey = UINT64_C(1) << 5;
const AXSwiftUITraits AXSwiftUITraitsStaticText = UINT64_C(1) << 6;
const AXSwiftUITraits AXSwiftUITraitsSummaryElement = UINT64_C(1) << 7;
const AXSwiftUITraits AXSwiftUITraitsNotEnabled = UINT64_C(1) << 8;
const AXSwiftUITraits AXSwiftUITraitsUpdatesFrequently = UINT64_C(1) << 9;
const AXSwiftUITraits AXSwiftUITraitsSearchField = UINT64_C(1) << 10;
const AXSwiftUITraits AXSwiftUITraitsStartsMediaSession = UINT64_C(1) << 11;
const AXSwiftUITraits AXSwiftUITraitsAdjustable = UINT64_C(1) << 12;
const AXSwiftUITraits AXSwiftUITraitsAllowsDirectInteraction = UINT64_C(1) << 13;
const AXSwiftUITraits AXSwiftUITraitsCausesPageTurn = UINT64_C(1) << 14;
const AXSwiftUITraits AXSwiftUITraitsTabBar = UINT64_C(1) << 15;
const AXSwiftUITraits AXSwiftUITraitsHeader = UINT64_C(1) << 16;
const AXSwiftUITraits AXSwiftUITraitsWebContent = UINT64_C(1) << 17;
const AXSwiftUITraits AXSwiftUITraitsTextEntry = UINT64_C(1) << 18;
const AXSwiftUITraits AXSwiftUITraitsPickerElement = UINT64_C(1) << 19;
const AXSwiftUITraits AXSwiftUITraitsRadioButton = UINT64_C(1) << 20;
const AXSwiftUITraits AXSwiftUITraitsIsEditing = UINT64_C(1) << 21;
const AXSwiftUITraits AXSwiftUITraitsLaunchIcon = UINT64_C(1) << 22;
const AXSwiftUITraits AXSwiftUITraitsStatusBarElement = UINT64_C(1) << 23;
const AXSwiftUITraits AXSwiftUITraitsSecureTextField = UINT64_C(1) << 24;
const AXSwiftUITraits AXSwiftUITraitsInactive = UINT64_C(1) << 25;
const AXSwiftUITraits AXSwiftUITraitsFooter = UINT64_C(1) << 26;
const AXSwiftUITraits AXSwiftUITraitsBackButton = UINT64_C(1) << 27;
const AXSwiftUITraits AXSwiftUITraitsTabButton = UINT64_C(1) << 28;
const AXSwiftUITraits AXSwiftUITraitsAutoCorrectCandidate = UINT64_C(1) << 29;
const AXSwiftUITraits AXSwiftUITraitsDeleteKey = UINT64_C(1) << 30;
const AXSwiftUITraits AXSwiftUITraitsSelectionDismissesItem = UINT64_C(1) << 31;
const AXSwiftUITraits AXSwiftUITraitsVisited = UINT64_C(1) << 32;
const AXSwiftUITraits AXSwiftUITraitsScrollable = UINT64_C(1) << 33;
const AXSwiftUITraits AXSwiftUITraitsSpacer = UINT64_C(1) << 34;
const AXSwiftUITraits AXSwiftUITraitsTableIndex = UINT64_C(1) << 35;
const AXSwiftUITraits AXSwiftUITraitsMap = UINT64_C(1) << 36;
const AXSwiftUITraits AXSwiftUITraitsTextOperationsAvailable = UINT64_C(1) << 37;
const AXSwiftUITraits AXSwiftUITraitsDraggable = UINT64_C(1) << 38;
const AXSwiftUITraits AXSwiftUITraitsGesturePracticeRegion = UINT64_C(1) << 39;
const AXSwiftUITraits AXSwiftUITraitsPopupButton = UINT64_C(1) << 40;
const AXSwiftUITraits AXSwiftUITraitsAllowsNativeSliding = UINT64_C(1) << 41;
const AXSwiftUITraits AXSwiftUITraitsMathEquation = UINT64_C(1) << 42;
const AXSwiftUITraits AXSwiftUITraitsContainedByTable = UINT64_C(1) << 43;
const AXSwiftUITraits AXSwiftUITraitsContainedByList = UINT64_C(1) << 44;
const AXSwiftUITraits AXSwiftUITraitsTouchContainer = UINT64_C(1) << 45;
const AXSwiftUITraits AXSwiftUITraitsSupportsZoom = UINT64_C(1) << 46;
const AXSwiftUITraits AXSwiftUITraitsTextArea = UINT64_C(1) << 47;
const AXSwiftUITraits AXSwiftUITraitsBookContent = UINT64_C(1) << 48;
const AXSwiftUITraits AXSwiftUITraitsContainedByLandmark = UINT64_C(1) << 49;
const AXSwiftUITraits AXSwiftUITraitsFolderIcon = UINT64_C(1) << 50;
const AXSwiftUITraits AXSwiftUITraitsReadOnly = UINT64_C(1) << 51;
const AXSwiftUITraits AXSwiftUITraitsMenuItem = UINT64_C(1) << 52;
const AXSwiftUITraits AXSwiftUITraitsToggle = UINT64_C(1) << 53;
const AXSwiftUITraits AXSwiftUITraitsIgnoreItemChooser = UINT64_C(1) << 54;
const AXSwiftUITraits AXSwiftUITraitsSupportsTrackingDetail = UINT64_C(1) << 55;
const AXSwiftUITraits AXSwiftUITraitsAlert = UINT64_C(1) << 56;
const AXSwiftUITraits AXSwiftUITraitsContainedByFieldset = UINT64_C(1) << 57;
const AXSwiftUITraits AXSwiftUITraitsAllowsLayoutChangeInStatusBar = UINT64_C(1) << 58;
const AXSwiftUITraits AXSwiftUITraitsWebInteractiveVideo = UINT64_C(1) << 59;
const AXSwiftUITraits AXSwiftUITraitsProminentIcon = UINT64_C(1) << 60;
const AXSwiftUITraits AXSwiftUITraitsGestureHandlerRegion = UINT64_C(1) << 61;
const AXSwiftUITraits AXSwiftUITraitsRemoveTraitsSentinel = UINT64_C(1) << 63;
