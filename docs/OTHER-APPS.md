# Names that the other macOS programs import

`tools/swiftui-app-symbols.py` compares the SwiftUI names that the Mac's programs import with what ours exports.
Mac Catalyst programs load the iOS SwiftUI, which ours does not replace.

Added for them: `Alert` and the alert modifiers for items and errors, `alternatingRowBackgrounds`, `CommandMenu`,
`DisclosureGroup`, `OutlineGroup`, `List` of a tree, `HelpLink`, `onDeleteCommand`, `contentMargins`,
`scrollClipDisabled`, `scrollEdgeEffectDisabled`, `safeAreaBar`, the glass button style, the `Settings` scene, window
groups that present a value, window and window toolbar styles, window levels and `commandsRemoved`, window placement
and restoration, the tab bar only tab view style, `onOpenURL` with options, `searchable(isPresented:)`, search
completions, `containerRelativeFrame`, sharing service filters, `Gesture.modifiers`, `swipeActions`, dragging and
dropping of `Transferable` values, the bottom bar and `interactiveResizeDisabled`.

Calculator and Font Book then added: custom accessibility content and attributes, `Text.accessibilityLabel`,
`ScaledShape`, `listRowSeparator` and its tint, `listItemTint`, `onModifierKeysChanged`, shortcuts of picker options,
`onDrag` and `onDrop(of:delegate:)`, `FileDocument` and `fileExporter`, `MagnificationGesture`, `SidebarCommands`,
`windowShouldClose`, `HelpButton`, `inspectorColumnWidth`, `scrollTo(rect:)` and `PrintingHostingView`.

With this, 3085 of the 3598 names are ours (2693 before), and no name is missing for App Store, Contacts, Freeform,
Games, Mail, Notes, Passwords, Photos, Preview, QuickTime Player, Reminders, Screen Sharing, Calculator, System Information,
System Settings, Tips, iPhone Mirroring and Magnifier.  That a program has all its names does not mean it was run.
`tests/rest` compares the behaviour with Apple's.

Print Center, VoiceOver Utility and Passwords then added: sortable table columns and `sortOrder`, column customization
(`customizationID`, `TableColumnCustomization`, also in `AppStorage`), `tableStyle` with the inset and bordered styles, the
balanced split view style, `EditActions` and `List(_:editActions:rowContent:)`, `accessibilityLabel(content:)`,
`accessibilityRole`, `speechAlwaysIncludesPunctuation` and `windowCascadeBehavior`.  A `Scene` body that reads an
observable object no longer traps.  With this, 3121 of the 3598 names are ours.

## Where ours differs

- A column customization is stored in our own encoding (Apple's was not examined).  `tests/table` checks sorting through
  the table's sort descriptors, not a real click; no test moves or hides a column.
  `accessibilityAutoInteractable` has no effect.
- `scrollEdgeEffectStyle` and `scrollEdgeEffectDisabled` are stored; no edge effect is drawn.
- The rows of an outline are not separate list rows; sizes of disclosure groups were not compared.
- The metrics of the glass button style were not compared.
- The default length of a `nil` content margin was not measured.
- The settings window has no tab toolbar handling.
- Apple honours one legacy `alert(item:)` / `alert(isPresented:content:)` among a view and its ancestors (the outermost);
  ours presents each of them.
- Apple's windows have a full size content view; ours do not.
- A value changed through the binding of a presented window is not remembered for `openWindow(value:)`.
- Not compared with Apple's by a test: swipe actions, drag and drop, `Gesture.modifiers`, search completions, sharing
  service filters and `interactiveResizeDisabled` (they need a pointer or a panel).
- A swipe across the whole row does not run the first swipe action.
- Outside a scroll view `containerRelativeFrame` takes the proposed size as the container.
- `_PreviewHost` is only the class that programs name.
- Present so that a program loads, but without Apple's effect: `GlassEffectContainer` does not merge the glass of its
  views and `glassEffectTransition` does not animate; `TextRenderer` is not called, the text is drawn as usual;
  `navigationSplitViewStyle`, `_controlSizingBehavior` and `symbolVariableValueMode` change nothing; the search field
  does not draw tokens.
- Not compared with Apple's by a test: `onDrag`, `onDrop`, `fileExporter`, the pinch gesture, `SidebarCommands`,
  `windowShouldClose` (they need a pointer, a trackpad or a panel).
- `inspectorColumnWidth` takes effect one frame after the column appears.
- The interface emission step of the CI needs Xcode (module `Testing`); it was not run on the Mac VM.
