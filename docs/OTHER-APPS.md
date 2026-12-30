# Names that the other macOS programs import

`tools/swiftui-app-symbols.py` compares the SwiftUI names that the Mac's programs import with what ours exports.
Mac Catalyst programs load the iOS SwiftUI, which ours does not replace.

Added for them: `Alert` and the alert modifiers for items and errors, `alternatingRowBackgrounds`, `CommandMenu`,
`DisclosureGroup`, `OutlineGroup`, `List` of a tree, `HelpLink`, `onDeleteCommand`, `contentMargins`,
`scrollClipDisabled`, `scrollEdgeEffectDisabled`, `safeAreaBar`, the glass button style, the `Settings` scene, window
groups that present a value, window and window toolbar styles, window levels and `commandsRemoved`.
`tests/rest` compares the behaviour with Apple's.

## Where ours differs

- `scrollEdgeEffectStyle` and `scrollEdgeEffectDisabled` are stored; no edge effect is drawn.
- The rows of an outline are not separate list rows; sizes of disclosure groups were not compared.
- The metrics of the glass button style were not compared.
- The default length of a `nil` content margin was not measured.
- The settings window has no tab toolbar handling.
- Apple honours one legacy `alert(item:)` / `alert(isPresented:content:)` among a view and its ancestors (the outermost);
  ours presents each of them.
- Apple's windows have a full size content view; ours do not.
- A value changed through the binding of a presented window is not remembered for `openWindow(value:)`.
