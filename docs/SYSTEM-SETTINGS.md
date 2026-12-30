# Names that System Settings imports

Before this work ours had 534 of the 595 SwiftUI names that System Settings (macOS 26.7.2) imports. The 61 others are:
`Window`, `openWindow`, `windowResizability`, `ControlGroup` and its styles, `SceneBuilder.buildBlock`, search
suggestions and focus, `badge`, an accessibility role, disabled picker content, and private API.

## Evidence for the private and undocumented parts

Apple's SwiftUI 26.7.2 (dyld cache of the Mac VM, decompiled with Zword) and programs run on the Mac VM.

| name | what Apple does | evidence |
|---|---|---|
| `EnvironmentValues.withCurrentWindow` | the action keeps a window number (or nothing) and calls the closure with `NSApp.window(withWindowNumber:)` | `WithCurrentWindowAction.callAsFunction` |
| `View.onReselect(isEnabled:perform:)` | writes the view trait `ReselectionTraitState.Key`; the sidebar's outline view reads it in `outlineView:shouldReselectItem:` / `didReselectItem:` | cross references of the trait; tests/settings on Apple: a click on the selected row runs it |
| `View.fixedSidebar(_:)` | writes a `SidebarState` | `fixedSidebar` (the meaning "cannot be hidden" is read from the name: not observed) |
| `Scene.defaultVisibility(.hidden)` | the scene's window is not put on screen at launch.  With no visible scene, the first one still gets its window, so its content runs, and `openWindow(id:)` shows that window | tests/settings/hidden.swift |
| `Window` + `openWindow(id:)` | one window, brought to the front when open; a window group gets a new window each time | tests/settings on Apple |
| `windowResizability(.contentSize)` | the window cannot be resized | tests/settings on Apple |
| `ControlGroup` | an `NSSegmentedControl`, a segment for each button | tests/settings on Apple |
| `alert(…auxiliaryContent:)` | the view is inside the alert's sheet | tests/settings on Apple |
| `PPTTestCase`, `onTest` | test cases of Apple's performance harness; `performScrollTest` flushes Core Animation and scrolls; the harness enters through `runTest(_:options:)` of the hosting view | `performScrollTest`, `OnTestViewModifier`, `PPTTestHost` |

## Ours, and where it differs

- The Window menu entry of a `Window` is not written.
- `NavigationControlGroupStyle` looks like the automatic one.
- `fixedSidebar` keeps the sidebar whatever the column visibility says; our split view has no divider to drag there.
- Search suggestions are shown in a panel under the field, only for the menu placement; a click on a suggestion with `searchCompletion` puts its text in the field.
- `onReselect` works on rows of a `List`, not on tabs.
- `PPTTestCase` writes its start and end to the log; Apple reports them to its harness.
- A window of ours has its content below the title bar, Apple's reaches under it: a new window group window is 900x482
  here and 900x450 there. `GeometryReader` global frames differ with it (seen in tests/settings).
- `PathToken` is encoded as Swift encodes an enum; Apple's stored form was not compared.
- `List` has no table: a click in a list only ends text editing, it does not make the list the first responder.

## Checked

- Imports: 595 of 595 names System Settings imports are defined (`tools/swiftui-app-symbols.py`).
- `tests/settings` (built against Apple's SwiftUI, run unchanged on ours) prints the same lines on the Mac VM. It
  clicks and types in real windows, so on a loaded machine a step can come late, with Apple's copy too: `run.sh` tries
  up to three times.
- On pearOS (dv26, virtio-gl) with `SETTINGS_SLOW=3` it prints the same lines as Apple's SwiftUI on the same machine.
  `SETTINGS_SLOW` makes every step wait longer; without it the alert was checked before it was up.
