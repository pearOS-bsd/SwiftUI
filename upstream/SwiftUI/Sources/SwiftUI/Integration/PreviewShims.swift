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

