//
//  MaterialBackdropProxy.swift
//  SwiftUICore
//
//  What a material knows of the backdrop behind it. AppKit fills it from the
//  view's backdrop context and puts it in the environment.

@available(SwiftUI_v6_0, *)
public struct MaterialBackdropProxy: Equatable {
    /// The mean luminance of the backdrop, `nil` while it is not measured.
    public var luminance: Float?

    public init() {}
}

private struct MaterialBackdropProxyKey: EnvironmentKey {
    static var defaultValue: MaterialBackdropProxy? { nil }
}

@available(SwiftUI_v6_0, *)
extension EnvironmentValues {
    // Apple declares this in an extension: tools/pack-framework.sh exports its
    // names marked so.
    public var materialBackdropProxy: MaterialBackdropProxy? {
        get { self[MaterialBackdropProxyKey.self] }
        set { self[MaterialBackdropProxyKey.self] = newValue }
    }
}
