//
//  ContainerRelativeFrame.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): frames relative to the nearest container.  Inside a scroll view that
//  is its visible size; elsewhere the size that is proposed to the view is taken.

public import Foundation
public import SwiftUICore

private struct ContainerMetricsKey: EnvironmentKey {
    static var defaultValue: ScrollMetrics? { nil }
}

extension EnvironmentValues {
    var containerMetrics: ScrollMetrics? {
        get { self[ContainerMetricsKey.self] }
        set { self[ContainerMetricsKey.self] = newValue }
    }
}

private struct ContainerFrameLayout: Layout {
    var axes: Axis.Set
    var alignment: Alignment
    var metrics: ScrollMetrics?
    var length: (CGFloat, Axis) -> CGFloat

    private func inner(_ proposal: ProposedViewSize) -> ProposedViewSize {
        var result = proposal
        if axes.contains(.horizontal), let width = metrics?.container.width ?? proposal.width {
            result.width = length(width, .horizontal)
        }
        if axes.contains(.vertical), let height = metrics?.container.height ?? proposal.height {
            result.height = length(height, .vertical)
        }
        return result
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let proposed = inner(proposal)
        var size = subviews.first?.sizeThatFits(proposed) ?? .zero
        if axes.contains(.horizontal), let width = proposed.width { size.width = width }
        if axes.contains(.vertical), let height = proposed.height { size.height = height }
        return size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let first = subviews.first else { return }
        let proposed = ProposedViewSize(bounds.size)
        let size = first.sizeThatFits(proposed)
        let x: CGFloat = alignment.horizontal == .leading ? 0 : alignment.horizontal == .trailing ? 1 : 0.5
        let y: CGFloat = alignment.vertical == .top ? 0 : alignment.vertical == .bottom ? 1 : 0.5
        first.place(
            at: CGPoint(x: bounds.minX + (bounds.width - size.width) * x, y: bounds.minY + (bounds.height - size.height) * y),
            anchor: .topLeading,
            proposal: proposed
        )
    }
}

private struct ContainerFrameModifier: ViewModifier {
    var axes: Axis.Set
    var alignment: Alignment
    var length: (CGFloat, Axis) -> CGFloat
    @Environment(\.containerMetrics) private var metrics

    func body(content: Content) -> some View {
        ContainerFrameLayout(axes: axes, alignment: alignment, metrics: metrics, length: length) { content }
    }
}

@available(SwiftUI_v5_0, *)
extension View {
    nonisolated public func containerRelativeFrame(_ axes: Axis.Set, alignment: Alignment = .center) -> some View {
        modifier(ContainerFrameModifier(axes: axes, alignment: alignment) { length, _ in length })
    }

    nonisolated public func containerRelativeFrame(_ axes: Axis.Set, count: Int, span: Int = 1, spacing: CGFloat, alignment: Alignment = .center) -> some View {
        modifier(ContainerFrameModifier(axes: axes, alignment: alignment) { length, _ in
            let one = (length - spacing * CGFloat(count - 1)) / CGFloat(max(count, 1))
            return max(0, one * CGFloat(span) + spacing * CGFloat(span - 1))
        })
    }

    nonisolated public func containerRelativeFrame(_ axes: Axis.Set, alignment: Alignment = .center, _ length: @escaping (CGFloat, Axis) -> CGFloat) -> some View {
        modifier(ContainerFrameModifier(axes: axes, alignment: alignment, length: length))
    }
}
