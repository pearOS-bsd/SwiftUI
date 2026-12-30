//
//  GlassButtonStyle.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): the glass button style of macOS 26, on the glass of `glassEffect`.  The
//  metrics are not yet compared with Apple's.

#if os(macOS)
public import SwiftUICore

@available(SwiftUI_v7_0, *)
public struct GlassButtonStyle: PrimitiveButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role) {
            configuration.trigger()
        } label: {
            configuration.label
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .glassEffect(.regular.interactive())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

@available(*, unavailable)
extension GlassButtonStyle: Sendable {}

@available(SwiftUI_v7_0, *)
extension PrimitiveButtonStyle where Self == GlassButtonStyle {
    @MainActor
    @preconcurrency
    public static var glass: GlassButtonStyle { GlassButtonStyle() }
}
#endif
