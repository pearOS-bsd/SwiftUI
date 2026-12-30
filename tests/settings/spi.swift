// Declarations of the private names System Settings imports, appended to a copy of the SDK's interface of SwiftUI so
// that a program can be built against Apple's binary (run.sh).  Signatures from Apple's symbols.
@available(macOS 14.0, *)
extension SwiftUICore.View {
  nonisolated public func fixedSidebar(_ fixed: Swift.Bool) -> some SwiftUICore.View

  nonisolated public func onReselect(isEnabled: Swift.Bool, perform action: (() -> Swift.Void)?) -> some SwiftUICore.View

  nonisolated public func alert<A, B, C>(_ title: SwiftUICore.Text, isPresented: SwiftUICore.Binding<Swift.Bool>, @SwiftUICore.ViewBuilder actions: () -> A, @SwiftUICore.ViewBuilder message: () -> B, @SwiftUICore.ViewBuilder auxiliaryContent: () -> C) -> some SwiftUICore.View where A : SwiftUICore.View, B : SwiftUICore.View, C : SwiftUICore.View
}
@available(macOS 14.0, *)
extension SwiftUI.Scene {
  nonisolated public func defaultVisibility(_ visibility: SwiftUICore.Visibility) -> some SwiftUI.Scene
}
@available(macOS 14.0, *)
public struct WithCurrentWindowAction {
  public func callAsFunction(_ body: (AppKit.NSWindow?) -> Swift.Void)
}
@available(macOS 14.0, *)
extension SwiftUICore.EnvironmentValues {
  public var withCurrentWindow: SwiftUI.WithCurrentWindowAction {
    get
  }
}
