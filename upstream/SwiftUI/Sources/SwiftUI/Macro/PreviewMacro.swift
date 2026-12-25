//
//  PreviewMacro.swift
//  SwiftUI

#if canImport(DeveloperToolsSupport)
public import DeveloperToolsSupport
import SwiftUICore

/// Creates an Xcode preview from an SwiftUI view.
///
/// The macro registers the view with Xcode Previews.
@available(iOS 13.0, macOS 10.15, tvOS 13.0, watchOS 6.0, *)
@freestanding(declaration)
public macro Preview(
    _ name: String? = nil,
    @SwiftUICore.ViewBuilder body: @escaping @MainActor () -> any SwiftUICore.View
) = #externalMacro(
    module: "SwiftUIMacros",
    type: "PreviewMacro"
)

/// Creates an Xcode preview with traits from an SwiftUI view.
///
/// The macro registers the view and its traits with Xcode Previews.
@available(iOS 17.0, macOS 14.0, tvOS 17.0, watchOS 10.0, *)
@freestanding(declaration)
public macro Preview(
    _ name: String? = nil,
    traits: DeveloperToolsSupport.PreviewTrait<DeveloperToolsSupport.Preview.ViewTraits>,
    _ additionalTraits: DeveloperToolsSupport.PreviewTrait<DeveloperToolsSupport.Preview.ViewTraits>...,
    @SwiftUICore.ViewBuilder body: @escaping @MainActor () -> any SwiftUICore.View
) = #externalMacro(
    module: "SwiftUIMacros",
    type: "PreviewMacro"
)
#endif
