//
//  ScrollEdgeEffect.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): safe area bars and the style of the scroll edge effect of macOS 26.
//  Gap: no scroll edge effect is drawn yet, so the chosen style has no visible result; it is kept in the
//  environment for the scroll view that will draw it.

public import Foundation
public import SwiftUICore

@available(SwiftUI_v7_0, *)
public struct ScrollEdgeEffectStyle: Hashable, Sendable {
    private var value: Int8

    public static var automatic: ScrollEdgeEffectStyle { ScrollEdgeEffectStyle(value: 0) }
    public static var hard: ScrollEdgeEffectStyle { ScrollEdgeEffectStyle(value: 1) }
    public static var soft: ScrollEdgeEffectStyle { ScrollEdgeEffectStyle(value: 2) }
}

private struct ScrollEdgeEffectStylesKey: EnvironmentKey {
    static var defaultValue: [Edge: ScrollEdgeEffectStyle] { [:] }
}

extension EnvironmentValues {
    var scrollEdgeEffectStyles: [Edge: ScrollEdgeEffectStyle] {
        get { self[ScrollEdgeEffectStylesKey.self] }
        set { self[ScrollEdgeEffectStylesKey.self] = newValue }
    }
}

@available(SwiftUI_v7_0, *)
extension View {
    nonisolated public func scrollEdgeEffectStyle(_ style: ScrollEdgeEffectStyle?, for edges: Edge.Set) -> some View {
        transformEnvironment(\.scrollEdgeEffectStyles) { styles in
            for edge in Edge.allCases where edges.contains(Edge.Set(edge)) {
                styles[edge] = style
            }
        }
    }

    /// A bar beside the view, which the view's safe area leaves room for.
    nonisolated public func safeAreaBar(
        edge: VerticalEdge,
        alignment: HorizontalAlignment = .center,
        spacing: CGFloat? = nil,
        @ViewBuilder content: () -> some View
    ) -> some View {
        safeAreaInset(edge: edge, alignment: alignment, spacing: spacing, content: content)
    }

    nonisolated public func safeAreaBar(
        edge: HorizontalEdge,
        alignment: VerticalAlignment = .center,
        spacing: CGFloat? = nil,
        @ViewBuilder content: () -> some View
    ) -> some View {
        safeAreaInset(edge: edge, alignment: alignment, spacing: spacing, content: content)
    }
}

private struct ScrollEdgeEffectDisabledKey: EnvironmentKey {
    static var defaultValue: Edge.Set { [] }
}

extension EnvironmentValues {
    var scrollEdgeEffectDisabledEdges: Edge.Set {
        get { self[ScrollEdgeEffectDisabledKey.self] }
        set { self[ScrollEdgeEffectDisabledKey.self] = newValue }
    }
}

@available(SwiftUI_v7_0, *)
extension View {
    nonisolated public func scrollEdgeEffectDisabled(_ disabled: Bool, for edges: Edge.Set) -> some View {
        transformEnvironment(\.scrollEdgeEffectDisabledEdges) { value in
            if disabled {
                value.formUnion(edges)
            } else {
                value.subtract(edges)
            }
        }
    }

    nonisolated public func scrollEdgeEffectDisabled(_ disabled: Bool) -> some View {
        scrollEdgeEffectDisabled(disabled, for: .all)
    }
}
