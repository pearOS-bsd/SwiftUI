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
- Not compared with Apple's by a test: `Gesture.modifiers`, search completions, sharing service filters and
  `interactiveResizeDisabled` (they need a pointer or a panel).
- Swipe actions: events made by a program do not move Apple's rows, so `tests/effects` cannot compare them.  Apple uses
  the row actions of its table; ours is an overlay, and a swipe across the whole row does not run the first action.
- The pinch gesture: the test's events reach both programs, but Apple's gesture did not answer them in the runs that
  count, so the values of `MagnificationGesture` are not compared.
- Outside a scroll view `containerRelativeFrame` takes the proposed size as the container.
- `_PreviewHost` is only the class that programs name.
- `glassEffectTransition` does not animate.  `GlassEffectContainer` without a spacing uses 8, chosen so that the shapes
  that merge in `tests/effects` are those that merge with Apple's.
- `TextRenderer`: underlines, strikethroughs and attachments of the text are not drawn by `Text.Layout`'s lines and
  runs; `Text.LayoutKey` gives nothing.
- `navigationSplitViewStyle` changes nothing; on macOS 26 Apple's three styles also gave the same columns.  Apple puts a
  sidebar button in the toolbar, ours does not.
- `_controlSizingBehavior` and `symbolVariableValueMode` change nothing.

## Drawing and pointer behaviour (`tests/effects`)

Built against Apple's SwiftUI and run on it and unchanged on ours, on macOS 26.7: `TextRenderer` (lines, runs, custom
attributes, bounds, pixels), glass of a container, search tokens, `draggable` / `dropDestination` / `onDrag`,
`fileExporter` (panel, its button and the written file), `SidebarCommands` and `windowShouldClose`.  The test moves the
real pointer.

On the Mac VM (2026-12-30) all sections printed what Apple's printed, except `split` (the toolbar's sidebar button is
missing and the hidden column leaves the split view).  Events posted by the program do not perform drops reliably
there, so drag and drop is judged on pearOS.

On pearOS (private VM, 2026-12-31; the programs built on the Mac, our SwiftUI as the system one):

- `text`, `glass`, `tokens`, `commands`, `rest`, `rest-scenes` and `rest-apps` print what Apple's printed on the Mac.
  (`text` counts one dark unit less, with Apple's SwiftUI on pearOS too.)
- `drag`, with the pointer moved from outside over VNC (`EFFECTS_HAND=1` prints the points and posts nothing): the drops
  of `draggable` and `onDrag`, on `dropDestination` and on a drop delegate (validate, enter, perform), are those of
  Apple's SwiftUI on the same system.  `onDrag` is asked for its item once and again only after the view was updated,
  as Apple's.
- `export` fails with both SwiftUIs: the open and save panel service crashes (`com.apple.appkit.xpc`), so there is no
  sheet.
- `split` differs as on the Mac.  `pinch` and `swipe` were not run: nothing here can move two fingers.
- `screencapture -l` does not capture one window on pearOS yet; the test cuts the window out of the screen.
- `inspectorColumnWidth` takes effect one frame after the column appears.
- The interface emission step of the CI needs Xcode (module `Testing`); it was not run on the Mac VM.
