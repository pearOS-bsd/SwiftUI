//
//  ScrollPocket.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): the tag of a scroll pocket (the glass of the edge effect, which is not drawn).

public import SwiftUICore

public struct BarMagicPocketStyle {
    public static var automatic: BarMagicPocketStyle { BarMagicPocketStyle() }
}

@available(*, unavailable)
extension BarMagicPocketStyle: Sendable {}

@available(SwiftUI_v7_0, *)
extension View {
    nonisolated public func scrollPocketTag_v1(style: BarMagicPocketStyle) -> some View {
        modifier(EmptyModifier())
    }
}
