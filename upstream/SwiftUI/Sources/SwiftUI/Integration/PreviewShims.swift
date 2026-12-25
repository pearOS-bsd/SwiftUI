//
//  PreviewShims.swift
//  SwiftUI
//
//  Bridging helpers for Xcode Preview support.
//  Presents SwiftUI views as SwiftUI previews for the #Preview macro.

import SwiftUICore

#if canImport(AppKit) && !targetEnvironment(macCatalyst)
extension SwiftUI.View {
    @available(*, deprecated, message: "Use the SwiftUI #Preview macro or PreviewProvider instead.")
    public func _previewVC() -> NSViewController {
        SwiftUI.NSHostingController(rootView: self)
    }
}
#elseif canImport(UIKit)
extension SwiftUI.View {
    @available(*, deprecated, message: "Use the SwiftUI #Preview macro or PreviewProvider instead.")
    public func _previewVC() -> UIViewController {
        SwiftUI.UIHostingController(rootView: self)
    }
}
#endif

#if canImport(DeveloperToolsSupport)
public import DeveloperToolsSupport

@available(iOS 17.0, macOS 14.0, visionOS 1.0, *)
extension DeveloperToolsSupport.Preview {
    /// Creates a preview of an SwiftUI view.
    ///
    /// - Parameters:
    ///   - name: An optional display name for the preview.
    ///   - traits: An optional list of traits that customize the preview.
    ///   - body: A closure that produces the SwiftUI view to preview.
    @MainActor
    public init(
        _ name: String? = nil,
        traits: PreviewTrait<Preview.ViewTraits>...,
        body: @escaping @MainActor () -> any SwiftUI.View
    ) {
        // Swift cannot forward a variadic list, so combine the traits first.
        let trait = traits.reduce(PreviewTrait()) { PreviewTrait($0, $1) }
        self.init(name, traits: trait) {
            NativePreviewView(content: SwiftUI.AnyView(body()))
        }
    }
}
#endif
