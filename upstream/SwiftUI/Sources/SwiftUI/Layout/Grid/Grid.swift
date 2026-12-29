//
//  Grid.swift
//  SwiftUI
//
//  pearOS (BSD-2-Clause). Grid, GridRow and the grid cell modifiers.
//  Declarations follow Apple's public interface; the layout is in GridLayout.swift.

public import Foundation
public import SwiftUICore

// MARK: - Grid

@available(SwiftUI_v4_0, *)
@frozen
public struct Grid<Content>: View, PrimitiveView, UnaryView where Content: View {
    @usableFromInline
    internal var _tree: _VariadicView.Tree<GridLayout, Content>

    @inlinable
    public init(
        alignment: Alignment = .center,
        horizontalSpacing: CGFloat? = nil,
        verticalSpacing: CGFloat? = nil,
        @ViewBuilder content: () -> Content
    ) {
        let root = GridLayout(
            alignment: alignment,
            horizontalSpacing: horizontalSpacing,
            verticalSpacing: verticalSpacing
        )
        _tree = .init(root) { content() }
    }

    nonisolated public static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        _VariadicView.Tree.makeDebuggableView(view: view[\._tree], inputs: inputs)
    }

    public typealias Body = Never
}

@available(*, unavailable)
extension Grid: Sendable {}

@available(SwiftUI_v4_0, *)
extension GridLayout: _VariadicView.UnaryViewRoot {
    nonisolated public static func _makeView(
        root: _GraphValue<GridLayout>,
        inputs: _ViewInputs,
        body: (_Graph, _ViewInputs) -> _ViewListOutputs
    ) -> _ViewOutputs {
        _makeLayoutView(root: root, inputs: inputs, body: body)
    }

    public typealias Body = Never
}

// MARK: - GridRow

@available(SwiftUI_v4_0, *)
@frozen
public struct GridRow<Content>: View, PrimitiveView where Content: View {
    @usableFromInline
    internal var alignment: VerticalAlignment?

    @usableFromInline
    internal var content: Content

    @inlinable
    public init(alignment: VerticalAlignment? = nil, @ViewBuilder content: () -> Content) {
        self.alignment = alignment
        self.content = content()
    }

    private var cells: GridRowCells<Content> {
        GridRowCells(alignment: alignment, content: content)
    }

    nonisolated public static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        GridRowCells<Content>._makeView(view: view[\.cells], inputs: inputs)
    }

    nonisolated public static func _makeViewList(view: _GraphValue<Self>, inputs: _ViewListInputs) -> _ViewListOutputs {
        GridRowCells<Content>._makeViewList(view: view[\.cells], inputs: inputs)
    }

    nonisolated public static func _viewListCount(inputs: _ViewListCountInputs) -> Int? {
        nil
    }

    public typealias Body = Never
}

@available(*, unavailable)
extension GridRow: Sendable {}

/// The cells of one row, marked with the identity of the row.
@available(SwiftUI_v4_0, *)
struct GridRowCells<Content>: View where Content: View {
    var alignment: VerticalAlignment?
    var content: Content
    @Namespace private var id

    var body: some View {
        content.layoutValue(key: GridRowKey.self, value: GridRowValue(id: id, alignment: alignment))
    }
}

// MARK: - Cell modifiers

@available(SwiftUI_v4_0, *)
extension View {
    @inlinable
    nonisolated public func gridCellColumns(_ count: Int) -> some View {
        modifier(_GridCellSizeModifier(count: count, axis: .horizontal))
    }

    @inlinable
    nonisolated public func gridCellAnchor(_ anchor: UnitPoint) -> some View {
        modifier(_GridAnchorModifier(anchor: anchor))
    }

    @inlinable
    nonisolated public func gridColumnAlignment(_ guide: HorizontalAlignment) -> some View {
        modifier(_GridAlignmentModifier(alignment: guide.key))
    }

    @inlinable
    nonisolated public func gridCellUnsizedAxes(_ axes: Axis.Set) -> some View {
        modifier(_GridUnsizedAxesModifier(axes: axes))
    }
}

@available(SwiftUI_v4_0, *)
@frozen
public struct _GridCellSizeModifier: PrimitiveViewModifier {
    @usableFromInline
    internal var count: Int

    @usableFromInline
    internal var axis: Axis

    @inlinable
    internal init(count: Int, axis: Axis) {
        self.count = count
        self.axis = axis
    }

    private var trait: _TraitWritingModifier<_LayoutTrait<GridCellColumnsKey>> {
        .init(value: axis == .horizontal ? count : 1)
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        body(_Graph(), inputs)
    }

    nonisolated public static func _makeViewList(
        modifier: _GraphValue<Self>,
        inputs: _ViewListInputs,
        body: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs
    ) -> _ViewListOutputs {
        _TraitWritingModifier._makeViewList(modifier: modifier[\.trait], inputs: inputs, body: body)
    }

    public typealias Body = Never
}

@available(SwiftUI_v4_0, *)
@frozen
public struct _GridAnchorModifier: PrimitiveViewModifier {
    @usableFromInline
    internal var anchor: UnitPoint

    @inlinable
    internal init(anchor: UnitPoint) {
        self.anchor = anchor
    }

    private var trait: _TraitWritingModifier<_LayoutTrait<GridCellAnchorKey>> {
        .init(value: anchor)
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        body(_Graph(), inputs)
    }

    nonisolated public static func _makeViewList(
        modifier: _GraphValue<Self>,
        inputs: _ViewListInputs,
        body: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs
    ) -> _ViewListOutputs {
        _TraitWritingModifier._makeViewList(modifier: modifier[\.trait], inputs: inputs, body: body)
    }

    public typealias Body = Never
}

@available(SwiftUI_v4_0, *)
@frozen
public struct _GridAlignmentModifier: PrimitiveViewModifier {
    @usableFromInline
    internal var alignment: AlignmentKey

    @inlinable
    internal init(alignment: AlignmentKey) {
        self.alignment = alignment
    }

    private var trait: _TraitWritingModifier<_LayoutTrait<GridColumnAlignmentKey>> {
        .init(value: HorizontalAlignment(alignment.id))
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        body(_Graph(), inputs)
    }

    nonisolated public static func _makeViewList(
        modifier: _GraphValue<Self>,
        inputs: _ViewListInputs,
        body: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs
    ) -> _ViewListOutputs {
        _TraitWritingModifier._makeViewList(modifier: modifier[\.trait], inputs: inputs, body: body)
    }

    public typealias Body = Never
}

@available(SwiftUI_v4_0, *)
@frozen
public struct _GridUnsizedAxesModifier: PrimitiveViewModifier {
    @usableFromInline
    internal var axes: Axis.Set

    @inlinable
    internal init(axes: Axis.Set) {
        self.axes = axes
    }

    private var trait: _TraitWritingModifier<_LayoutTrait<GridCellUnsizedAxesKey>> {
        .init(value: axes)
    }

    nonisolated public static func _makeView(
        modifier: _GraphValue<Self>,
        inputs: _ViewInputs,
        body: @escaping (_Graph, _ViewInputs) -> _ViewOutputs
    ) -> _ViewOutputs {
        body(_Graph(), inputs)
    }

    nonisolated public static func _makeViewList(
        modifier: _GraphValue<Self>,
        inputs: _ViewListInputs,
        body: @escaping (_Graph, _ViewListInputs) -> _ViewListOutputs
    ) -> _ViewListOutputs {
        _TraitWritingModifier._makeViewList(modifier: modifier[\.trait], inputs: inputs, body: body)
    }

    public typealias Body = Never
}
