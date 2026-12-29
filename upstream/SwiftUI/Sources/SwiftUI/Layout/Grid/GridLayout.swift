//
//  GridLayout.swift
//  SwiftUI
//
//  pearOS (BSD-2-Clause). The layout algorithm of Grid.
//  It uses only public SwiftUI API, so tests/grid can compile it against
//  Apple's SwiftUI and compare the frames with Apple's Grid.

public import Foundation
public import SwiftUICore

// MARK: - Cell values

/// Marks the cells of one GridRow.
struct GridRowValue {
    var id: Namespace.ID
    var alignment: VerticalAlignment?
}

struct GridRowKey: LayoutValueKey {
    static var defaultValue: GridRowValue? { nil }
}

struct GridCellColumnsKey: LayoutValueKey {
    static var defaultValue: Int { 1 }
}

struct GridCellAnchorKey: LayoutValueKey {
    static var defaultValue: UnitPoint? { nil }
}

struct GridColumnAlignmentKey: LayoutValueKey {
    static var defaultValue: HorizontalAlignment? { nil }
}

struct GridCellUnsizedAxesKey: LayoutValueKey {
    static var defaultValue: Axis.Set { [] }
}

// MARK: - GridLayout

@available(SwiftUI_v4_0, *)
@frozen
public struct GridLayout {
    public var alignment: Alignment
    public var horizontalSpacing: CGFloat?
    public var verticalSpacing: CGFloat?

    @inlinable
    public init(alignment: Alignment = .center, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil) {
        self.alignment = alignment
        self.horizontalSpacing = horizontalSpacing
        self.verticalSpacing = verticalSpacing
    }
}

@available(SwiftUI_v4_0, *)
extension GridLayout: Layout {
    public struct Cache {
        struct Cell {
            var index: Int
            var row: Int
            var column: Int
            var span: Int
            /// A view that is not in a GridRow takes a whole row.
            var isFullRow: Bool
            var unsized: Axis.Set
        }

        var cells: [Cell] = []
        var rowCount = 0
        var columnCount = 0
        var rowAlignments: [VerticalAlignment?] = []
        var columnAlignments: [HorizontalAlignment?] = []
        var columnSpacing: [CGFloat] = []
        var rowSpacing: [CGFloat] = []
    }

    public func makeCache(subviews: Subviews) -> Cache {
        var cache = Cache()
        var currentRow: Namespace.ID?
        var column = 0
        var fullRows: [Int] = []
        for (index, subview) in subviews.enumerated() {
            let unsized = subview[GridCellUnsizedAxesKey.self]
            if let value = subview[GridRowKey.self] {
                if value.id != currentRow {
                    currentRow = value.id
                    column = 0
                    cache.rowCount += 1
                    cache.rowAlignments.append(value.alignment)
                }
                let span = max(1, subview[GridCellColumnsKey.self])
                cache.cells.append(.init(
                    index: index, row: cache.rowCount - 1, column: column,
                    span: span, isFullRow: false, unsized: unsized
                ))
                column += span
                cache.columnCount = max(cache.columnCount, column)
            } else {
                currentRow = nil
                fullRows.append(cache.cells.count)
                cache.cells.append(.init(
                    index: index, row: cache.rowCount, column: 0,
                    span: 1, isFullRow: true, unsized: unsized
                ))
                cache.rowCount += 1
                cache.rowAlignments.append(nil)
            }
        }
        cache.columnCount = max(cache.columnCount, cache.cells.isEmpty ? 0 : 1)
        for i in fullRows {
            cache.cells[i].span = cache.columnCount
        }

        cache.columnAlignments = Array(repeating: nil, count: cache.columnCount)
        for cell in cache.cells {
            if let guide = subviews[cell.index][GridColumnAlignmentKey.self], cell.column < cache.columnCount {
                cache.columnAlignments[cell.column] = guide
            }
        }

        // The default spacing between two columns (rows) is the largest
        // preferred distance of any two neighbouring cells.
        cache.columnSpacing = Array(repeating: 0, count: max(0, cache.columnCount - 1))
        cache.rowSpacing = Array(repeating: 0, count: max(0, cache.rowCount - 1))
        if let horizontalSpacing {
            cache.columnSpacing = cache.columnSpacing.map { _ in horizontalSpacing }
        } else {
            for (a, b) in zip(cache.cells, cache.cells.dropFirst()) where a.row == b.row && b.column > 0 {
                let distance = subviews[a.index].spacing.distance(to: subviews[b.index].spacing, along: .horizontal)
                cache.columnSpacing[b.column - 1] = max(cache.columnSpacing[b.column - 1], distance)
            }
        }
        if let verticalSpacing {
            cache.rowSpacing = cache.rowSpacing.map { _ in verticalSpacing }
        } else {
            for a in cache.cells {
                for b in cache.cells where b.row == a.row + 1 {
                    guard a.column < b.column + b.span, b.column < a.column + a.span else { continue }
                    let distance = subviews[a.index].spacing.distance(to: subviews[b.index].spacing, along: .vertical)
                    cache.rowSpacing[a.row] = max(cache.rowSpacing[a.row], distance)
                }
            }
        }
        return cache
    }

    public func updateCache(_ cache: inout Cache, subviews: Subviews) {
        cache = makeCache(subviews: subviews)
    }

    public func spacing(subviews: Subviews, cache: inout Cache) -> ViewSpacing {
        var spacing = ViewSpacing()
        for cell in cache.cells {
            var edges: Edge.Set = []
            if cell.row == 0 { edges.formUnion(.top) }
            if cell.row == cache.rowCount - 1 { edges.formUnion(.bottom) }
            if cell.column == 0 { edges.formUnion(.leading) }
            if cell.column + cell.span >= cache.columnCount { edges.formUnion(.trailing) }
            spacing.formUnion(subviews[cell.index].spacing, edges: edges)
        }
        return spacing
    }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        let solution = solve(proposal: proposal, subviews: subviews, cache: cache)
        return CGSize(
            width: solution.columns.reduce(0, +) + cache.columnSpacing.reduce(0, +),
            height: solution.rows.reduce(0) { $0 + $1.height } + cache.rowSpacing.reduce(0, +)
        )
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        let solution = solve(proposal: proposal, subviews: subviews, cache: cache)
        var xs: [CGFloat] = []
        var x = bounds.minX
        for (c, width) in solution.columns.enumerated() {
            xs.append(x)
            x += width + (c < cache.columnSpacing.count ? cache.columnSpacing[c] : 0)
        }
        var ys: [CGFloat] = []
        var y = bounds.minY
        for (r, row) in solution.rows.enumerated() {
            ys.append(y)
            y += row.height + (r < cache.rowSpacing.count ? cache.rowSpacing[r] : 0)
        }

        for cell in cache.cells {
            let subview = subviews[cell.index]
            let width = spannedWidth(cell, solution.columns, cache)
            let row = solution.rows[cell.row]
            let cellProposal = ProposedViewSize(width: width, height: row.height)
            let rect = CGRect(x: xs[cell.column], y: ys[cell.row], width: width, height: row.height)
            if let anchor = subview[GridCellAnchorKey.self] {
                subview.place(
                    at: CGPoint(x: rect.minX + anchor.x * rect.width, y: rect.minY + anchor.y * rect.height),
                    anchor: anchor,
                    proposal: cellProposal
                )
                continue
            }
            let dimensions = subview.dimensions(in: cellProposal)
            let horizontal = (cell.isFullRow ? nil : cache.columnAlignments[cell.column]) ?? alignment.horizontal
            let dx = fraction(of: horizontal) * (rect.width - dimensions.width)
            let dy: CGFloat
            let vertical = cache.rowAlignments[cell.row] ?? alignment.vertical
            if let baseline = row.baseline {
                dy = baseline - dimensions[vertical]
            } else {
                dy = fraction(of: vertical) * (rect.height - dimensions.height)
            }
            subview.place(
                at: CGPoint(x: rect.minX + dx, y: rect.minY + dy),
                anchor: .topLeading,
                proposal: cellProposal
            )
        }
    }

    // MARK: - Sizing

    private struct Row {
        var height: CGFloat = 0
        /// Set for rows aligned on a text baseline.
        var baseline: CGFloat?
    }

    private struct Solution {
        var columns: [CGFloat]
        var rows: [Row]
    }

    private func solve(proposal: ProposedViewSize, subviews: Subviews, cache: Cache) -> Solution {
        let columns = columnWidths(proposal: proposal.width, subviews: subviews, cache: cache)
        let rows = rowHeights(proposal: proposal.height, columns: columns, subviews: subviews, cache: cache)
        return Solution(columns: columns, rows: rows)
    }

    private func spannedWidth(_ cell: Cache.Cell, _ columns: [CGFloat], _ cache: Cache) -> CGFloat {
        let end = min(cell.column + cell.span, columns.count)
        var width = columns[cell.column ..< end].reduce(0, +)
        if end - cell.column > 1 {
            width += cache.columnSpacing[cell.column ..< end - 1].reduce(0, +)
        }
        return width
    }

    private func columnWidths(proposal: CGFloat?, subviews: Subviews, cache: Cache) -> [CGFloat] {
        let count = cache.columnCount
        guard count > 0 else { return [] }
        var members: [[Int]] = Array(repeating: [], count: count)
        for cell in cache.cells where !cell.isFullRow && cell.span == 1 && !cell.unsized.contains(.horizontal) {
            members[cell.column].append(cell.index)
        }
        func width(_ column: Int, _ proposed: CGFloat?) -> CGFloat {
            members[column].reduce(0) {
                max($0, subviews[$1].sizeThatFits(ProposedViewSize(width: proposed, height: nil)).width)
            }
        }

        var widths: [CGFloat]
        if let proposal, proposal != .infinity {
            var available = max(0, proposal - cache.columnSpacing.reduce(0, +))
            let minimum = (0 ..< count).map { width($0, 0) }
            let flexibility = (0 ..< count).map { width($0, .infinity) - minimum[$0] }
            widths = Array(repeating: 0, count: count)
            var remaining = count
            // The least flexible column is sized first (of two equally flexible
            // ones the one with the larger minimum), the rest share what is left.
            for column in (0 ..< count).sorted(by: {
                (flexibility[$0], -minimum[$0], $0) < (flexibility[$1], -minimum[$1], $1)
            }) {
                let share = available / CGFloat(remaining)
                widths[column] = width(column, share)
                available = max(0, available - widths[column])
                remaining -= 1
            }
        } else {
            widths = (0 ..< count).map { width($0, proposal) }
        }

        // Cells over several columns, and whole rows, widen the columns they cover.
        for cell in cache.cells where (cell.isFullRow || cell.span > 1) && !cell.unsized.contains(.horizontal) {
            let current = spannedWidth(cell, widths, cache)
            let proposed: CGFloat?
            if let proposal {
                // What the cell covers already, plus the width still free.
                let total = widths.reduce(0, +) + cache.columnSpacing.reduce(0, +)
                proposed = current + max(0, proposal - total)
            } else {
                proposed = nil
            }
            var needed = subviews[cell.index].sizeThatFits(ProposedViewSize(width: proposed, height: nil)).width
            if cell.isFullRow, proposal == nil {
                // A flexible row (a divider) does not widen an unsized grid.
                needed = min(needed, subviews[cell.index].sizeThatFits(.zero).width > current ? needed : current)
            }
            let span = min(cell.span, count - cell.column)
            if needed > current, needed != .infinity {
                let extra = (needed - current) / CGFloat(span)
                for column in cell.column ..< cell.column + span {
                    widths[column] += extra
                }
            }
        }
        return widths
    }

    private func rowHeights(proposal: CGFloat?, columns: [CGFloat], subviews: Subviews, cache: Cache) -> [Row] {
        let count = cache.rowCount
        guard count > 0 else { return [] }
        var members: [[Cache.Cell]] = Array(repeating: [], count: count)
        for cell in cache.cells {
            members[cell.row].append(cell)
        }
        func measure(_ row: Int, _ proposed: CGFloat?) -> Row {
            let vertical = cache.rowAlignments[row] ?? alignment.vertical
            let usesBaseline = vertical != .top && vertical != .center && vertical != .bottom
            var above: CGFloat = 0
            var below: CGFloat = 0
            var height: CGFloat = 0
            for cell in members[row] where !cell.unsized.contains(.vertical) {
                let cellProposal = ProposedViewSize(width: spannedWidth(cell, columns, cache), height: proposed)
                if usesBaseline {
                    let dimensions = subviews[cell.index].dimensions(in: cellProposal)
                    above = max(above, dimensions[vertical])
                    below = max(below, dimensions.height - dimensions[vertical])
                } else {
                    height = max(height, subviews[cell.index].sizeThatFits(cellProposal).height)
                }
            }
            return usesBaseline ? Row(height: above + below, baseline: above) : Row(height: height)
        }

        guard let proposal, proposal != .infinity else {
            return (0 ..< count).map { measure($0, proposal) }
        }
        var available = max(0, proposal - cache.rowSpacing.reduce(0, +))
        let flexibility = (0 ..< count).map { measure($0, .infinity).height - measure($0, 0).height }
        var rows = Array(repeating: Row(), count: count)
        var remaining = count
        for row in (0 ..< count).sorted(by: { (flexibility[$0], $0) < (flexibility[$1], $1) }) {
            rows[row] = measure(row, available / CGFloat(remaining))
            available = max(0, available - rows[row].height)
            remaining -= 1
        }
        return rows
    }

    private func fraction(of guide: HorizontalAlignment) -> CGFloat {
        guide == .leading ? 0 : guide == .trailing ? 1 : 0.5
    }

    private func fraction(of guide: VerticalAlignment) -> CGFloat {
        guide == .top ? 0 : guide == .bottom ? 1 : 0.5
    }
}

@available(*, unavailable)
extension GridLayout.Cache: Sendable {}
