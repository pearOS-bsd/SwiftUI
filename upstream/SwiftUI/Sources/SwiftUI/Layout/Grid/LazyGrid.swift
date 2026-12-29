//
//  LazyGrid.swift
//  SwiftUI
//
//  pearOS (BSD-2-Clause). LazyVGrid and LazyHGrid; the layout is in LazyGridLayout.swift.
//  Declarations follow Apple's public interface.
//
//  Gaps: every item is created at once (no lazy creation), and pinnedViews is
//  accepted but headers and footers do not stick while scrolling.

public import Foundation
public import SwiftUICore

extension LazyGridLayout {
    static func isSupplementary(_ subview: LayoutSubview) -> Bool {
        subview._trait(key: IsSectionHeaderTraitKey.self) || subview._trait(key: IsSectionFooterTraitKey.self)
    }
}

extension LazyGridLayout: _VariadicView.UnaryViewRoot {
    nonisolated static func _makeView(
        root: _GraphValue<LazyGridLayout>,
        inputs: _ViewInputs,
        body: (_Graph, _ViewInputs) -> _ViewListOutputs
    ) -> _ViewOutputs {
        var inputs = inputs
        inputs.isInLazyContainer = true
        return _makeLayoutView(root: root, inputs: inputs, body: body)
    }

    typealias Body = Never
}

// MARK: - LazyVGrid

@available(SwiftUI_v2_0, *)
public struct LazyVGrid<Content>: View, PrimitiveView, UnaryView where Content: View {
    var tree: _VariadicView.Tree<LazyGridLayout, Content>

    public init(
        columns: [GridItem],
        alignment: HorizontalAlignment = .center,
        spacing: CGFloat? = nil,
        pinnedViews: PinnedScrollableViews = .init(),
        @ViewBuilder content: () -> Content
    ) {
        let root = LazyGridLayout(
            axis: .vertical,
            items: columns,
            horizontalAlignment: alignment,
            verticalAlignment: .center,
            spacing: spacing
        )
        tree = .init(root) { content() }
    }

    nonisolated public static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        _VariadicView.Tree.makeDebuggableView(view: view[\.tree], inputs: inputs)
    }

    public typealias Body = Never
}

@available(*, unavailable)
extension LazyVGrid: Sendable {}

// MARK: - LazyHGrid

@available(SwiftUI_v2_0, *)
public struct LazyHGrid<Content>: View, PrimitiveView, UnaryView where Content: View {
    var tree: _VariadicView.Tree<LazyGridLayout, Content>

    public init(
        rows: [GridItem],
        alignment: VerticalAlignment = .center,
        spacing: CGFloat? = nil,
        pinnedViews: PinnedScrollableViews = .init(),
        @ViewBuilder content: () -> Content
    ) {
        let root = LazyGridLayout(
            axis: .horizontal,
            items: rows,
            horizontalAlignment: .center,
            verticalAlignment: alignment,
            spacing: spacing
        )
        tree = .init(root) { content() }
    }

    nonisolated public static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        _VariadicView.Tree.makeDebuggableView(view: view[\.tree], inputs: inputs)
    }

    public typealias Body = Never
}

@available(*, unavailable)
extension LazyHGrid: Sendable {}
