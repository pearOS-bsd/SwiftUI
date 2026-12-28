// Public-API stand-ins for the parts of the pearOS grid views that need SwiftUI internals
// (Grid.swift, GridRow.swift, LazyGrid.swift), so that the layouts can run on Apple's SwiftUI.
import SwiftUI

struct XGrid<Content: View>: View {
    var alignment: Alignment = .center
    var horizontalSpacing: CGFloat?
    var verticalSpacing: CGFloat?
    @ViewBuilder var content: Content
    var body: some View {
        XGridLayout(alignment: alignment, horizontalSpacing: horizontalSpacing, verticalSpacing: verticalSpacing) { content }
    }
}

struct XGridRow<Content: View>: View {
    var alignment: VerticalAlignment?
    @ViewBuilder var content: Content
    @Namespace private var id
    var body: some View {
        content.layoutValue(key: XGridRowKey.self, value: XGridRowValue(id: id, alignment: alignment))
    }
}

extension View {
    func xgridCellColumns(_ count: Int) -> some View { layoutValue(key: XGridCellColumnsKey.self, value: count) }
    func xgridCellAnchor(_ anchor: UnitPoint) -> some View { layoutValue(key: XGridCellAnchorKey.self, value: anchor) }
    func xgridColumnAlignment(_ guide: HorizontalAlignment) -> some View { layoutValue(key: XGridColumnAlignmentKey.self, value: guide) }
    func xgridCellUnsizedAxes(_ axes: Axis.Set) -> some View { layoutValue(key: XGridCellUnsizedAxesKey.self, value: axes) }
}

struct XLazyVGrid<Content: View>: View {
    var columns: [XGridItem]
    var alignment: HorizontalAlignment = .center
    var spacing: CGFloat?
    @ViewBuilder var content: Content
    var body: some View {
        XLazyGridLayout(axis: .vertical, items: columns, horizontalAlignment: alignment, verticalAlignment: .center, spacing: spacing) { content }
    }
}

struct XLazyHGrid<Content: View>: View {
    var rows: [XGridItem]
    var alignment: VerticalAlignment = .center
    var spacing: CGFloat?
    @ViewBuilder var content: Content
    var body: some View {
        XLazyGridLayout(axis: .horizontal, items: rows, horizontalAlignment: .center, verticalAlignment: alignment, spacing: spacing) { content }
    }
}

extension XLazyGridLayout {
    static func isSupplementary(_ subview: LayoutSubview) -> Bool { false }
}
