// Declarations of names Apple's interface does not list, appended to a copy of the SDK's interface of SwiftUI (run.sh).
@available(macOS 14.0, *)
extension SwiftUI.Scene {
  nonisolated public func windowShouldClose(_ shouldClose: @escaping () -> Swift.Bool) -> some SwiftUI.Scene
}
