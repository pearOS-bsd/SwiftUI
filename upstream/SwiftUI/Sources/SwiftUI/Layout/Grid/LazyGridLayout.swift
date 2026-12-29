//
//  LazyGridLayout.swift
//  SwiftUI
//
//  pearOS (BSD-2-Clause). GridItem and the layout of LazyVGrid / LazyHGrid.
//  Only public SwiftUI API is used, so tests/grid can compare it with Apple's.
//
//  Not lazy yet: every subview is created and placed.

public import Foundation
public import SwiftUICore

// MARK: - GridItem

/// A description of a row or a column in a lazy grid.
@available(SwiftUI_v2_0, *)
public struct GridItem: Sendable {
    public enum Size: Sendable {
        case fixed(CGFloat)
        case flexible(minimum: CGFloat = 10, maximum: CGFloat = .infinity)
        case adaptive(minimum: CGFloat, maximum: CGFloat = .infinity)
    }

    public var size: GridItem.Size
    public var spacing: CGFloat?
    public var alignment: Alignment?

    public init(_ size: GridItem.Size = .flexible(), spacing: CGFloat? = nil, alignment: Alignment? = nil) {
        self.size = size
        self.spacing = spacing
        self.alignment = alignment
    }
}

@available(SwiftUI_v2_0, *)
extension GridItem.Size: Equatable {}

@available(SwiftUI_v2_0, *)
extension GridItem: Equatable {}

// MARK: - LazyGridLayout

/// One algorithm for both directions. A section header or footer
/// (`isSupplementary`, in LazyGrid.swift) takes a whole line.
/// "cross" is the axis the grid items
/// divide (horizontal in LazyVGrid), "main" is the axis the grid grows along.
struct LazyGridLayout: Layout {
    static let defaultSpacing: CGFloat = 8

    var axis: Axis
    var items: [GridItem]
    var horizontalAlignment: HorizontalAlignment
    var verticalAlignment: VerticalAlignment
    var spacing: CGFloat?

    static var layoutProperties: LayoutProperties { LayoutProperties() }

    struct Track {
        var length: CGFloat
        var spacing: CGFloat
        var alignment: Alignment?
    }

    struct Line {
        var indices: [Int] = []
        var length: CGFloat = 0
        var isSupplementary = false
    }

    // MARK: Cross axis

    func tracks(available: CGFloat?) -> [Track] {
        var lengths: [CGFloat] = []
        var tracks: [Track] = []
        let count = items.count
        guard count > 0 else { return [] }

        // Fixed items and the spacing between items are taken first.
        var rest = available ?? 0
        var flexibleCount = 0
        for (i, item) in items.enumerated() {
            if i < count - 1 { rest -= item.spacing ?? Self.defaultSpacing }
            if case let .fixed(length) = item.size {
                rest -= length
            } else {
                flexibleCount += 1
            }
        }

        for item in items {
            let spacing = item.spacing ?? Self.defaultSpacing
            switch item.size {
            case let .fixed(length):
                lengths = [length]
            case let .flexible(minimum, maximum):
                let share = max(0, rest) / CGFloat(max(1, flexibleCount))
                let length = available == nil ? minimum : min(max(share, minimum), maximum)
                rest -= length
                flexibleCount -= 1
                lengths = [length]
            case let .adaptive(minimum, maximum):
                let share = max(0, rest) / CGFloat(max(1, flexibleCount))
                let number = max(1, Int((share + spacing) / (minimum + spacing)))
                let each = (share - spacing * CGFloat(number - 1)) / CGFloat(number)
                // A space narrower than the minimum is not overflowed: the one
                // item takes it.  An unspecified width counts as 10.
                let length = available == nil ? min(10, maximum) : min(each, maximum)
                lengths = Array(repeating: length, count: available == nil ? 1 : number)
                rest -= length * CGFloat(lengths.count) + spacing * CGFloat(lengths.count - 1)
                flexibleCount -= 1
            }
            tracks.append(contentsOf: lengths.map { Track(length: $0, spacing: spacing, alignment: item.alignment) })
        }
        return tracks
    }

    private func crossLength(_ tracks: [Track]) -> CGFloat {
        tracks.enumerated().reduce(0) {
            $0 + $1.element.length + ($1.offset < tracks.count - 1 ? $1.element.spacing : 0)
        }
    }

    private func proposal(cross: CGFloat?, main: CGFloat?) -> ProposedViewSize {
        axis == .vertical
            ? ProposedViewSize(width: cross, height: main)
            : ProposedViewSize(width: main, height: cross)
    }

    private func mainLength(_ size: CGSize) -> CGFloat {
        axis == .vertical ? size.height : size.width
    }

    // MARK: Main axis

    private func lines(subviews: Subviews, tracks: [Track]) -> [Line] {
        var lines: [Line] = []
        var line = Line()
        let total = crossLength(tracks)
        func flush() {
            if !line.indices.isEmpty { lines.append(line) }
            line = Line()
        }
        for (index, subview) in subviews.enumerated() {
            if Self.isSupplementary(subview) {
                flush()
                let size = subview.sizeThatFits(proposal(cross: total, main: nil))
                lines.append(Line(indices: [index], length: mainLength(size), isSupplementary: true))
                continue
            }
            let track = tracks[line.indices.count]
            let size = subview.sizeThatFits(proposal(cross: track.length, main: nil))
            line.indices.append(index)
            line.length = max(line.length, mainLength(size))
            if line.indices.count == tracks.count { flush() }
        }
        flush()
        return lines
    }

    /// The space before each line but the first: as given, or the largest
    /// distance the views of two neighbouring lines prefer.
    private func lineSpacings(_ lines: [Line], subviews: Subviews) -> [CGFloat] {
        zip(lines, lines.dropFirst()).map { previous, next in
            if let spacing { return spacing }
            return previous.indices.reduce(0) { distance, a in
                next.indices.reduce(distance) { distance, b in
                    max(distance, subviews[a].spacing.distance(to: subviews[b].spacing, along: axis))
                }
            }
        }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let available = axis == .vertical ? proposal.width : proposal.height
        let tracks = tracks(available: available == .infinity ? nil : available)
        guard !tracks.isEmpty else { return .zero }
        let lines = lines(subviews: subviews, tracks: tracks)
        let main = lines.reduce(0) { $0 + $1.length } + lineSpacings(lines, subviews: subviews).reduce(0, +)
        // The grid takes the whole proposed width (height) when that is larger.
        let cross = max(crossLength(tracks), available == .infinity ? 0 : available ?? 0)
        return axis == .vertical ? CGSize(width: cross, height: main) : CGSize(width: main, height: cross)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let available = axis == .vertical ? bounds.width : bounds.height
        // The same tracks as sizeThatFits resolved: the proposal, not the bounds.
        let proposed = axis == .vertical ? proposal.width : proposal.height
        let tracks = tracks(available: proposed == .infinity ? nil : proposed)
        guard !tracks.isEmpty else { return }
        let total = crossLength(tracks)
        let fraction: CGFloat = axis == .vertical
            ? (horizontalAlignment == .leading ? 0 : horizontalAlignment == .trailing ? 1 : 0.5)
            : (verticalAlignment == .top ? 0 : verticalAlignment == .bottom ? 1 : 0.5)
        let crossStart = (axis == .vertical ? bounds.minX : bounds.minY) + fraction * (available - total)
        var main = axis == .vertical ? bounds.minY : bounds.minX

        let lines = lines(subviews: subviews, tracks: tracks)
        let spacings = lineSpacings(lines, subviews: subviews)
        for (number, line) in lines.enumerated() {
            var cross = crossStart
            for (position, index) in line.indices.enumerated() {
                let length = line.isSupplementary ? total : tracks[position].length
                let cell = axis == .vertical
                    ? CGRect(x: cross, y: main, width: length, height: line.length)
                    : CGRect(x: main, y: cross, width: line.length, height: length)
                let childProposal = self.proposal(cross: length, main: line.length)
                let dimensions = subviews[index].dimensions(in: childProposal)
                let alignment = line.isSupplementary ? nil : tracks[position].alignment
                let horizontal = alignment?.horizontal ?? (axis == .vertical ? horizontalAlignment : .center)
                let vertical = alignment?.vertical ?? (axis == .horizontal ? verticalAlignment : .center)
                let x = horizontal == .leading ? 0 : horizontal == .trailing ? 1 : 0.5
                let y = vertical == .top ? 0 : vertical == .bottom ? 1 : 0.5
                subviews[index].place(
                    at: CGPoint(
                        x: cell.minX + x * (cell.width - dimensions.width),
                        y: cell.minY + y * (cell.height - dimensions.height)
                    ),
                    anchor: .topLeading,
                    proposal: childProposal
                )
                if !line.isSupplementary {
                    cross += length + tracks[position].spacing
                }
            }
            main += line.length + (number < spacings.count ? spacings[number] : 0)
        }
    }
}
