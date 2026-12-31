//
//  ScrollPosition.swift
//  SwiftUICore
//
//  Where a scroll view is asked to be.  Modified for pearOS: the value itself (BSD-2-Clause).

public import Foundation

@available(SwiftUI_v6_0, *)
public struct ScrollPosition: Sendable {
    package enum Target: Sendable {
        case none
        case id(AnyHashableSendable, UnitPoint?)
        case edge(Edge)
        case point(x: CGFloat?, y: CGFloat?)
    }

    package var target: Target = .none
    /// Counts the requests, so that asking for the same place again scrolls again.
    package var seed: UInt32 = 0
    private var positionedByUser = false

    public init(id: some Hashable & Sendable, anchor: UnitPoint? = nil) {
        target = .id(AnyHashableSendable(id), anchor)
    }

    public init(idType: (some Hashable & Sendable).Type = Never.self) {}

    public init(idType: (some Hashable & Sendable).Type = Never.self, edge: Edge) {
        target = .edge(edge)
    }

    public init(idType: (some Hashable & Sendable).Type = Never.self, point: CGPoint) {
        target = .point(x: point.x, y: point.y)
    }

    public init(idType: (some Hashable & Sendable).Type = Never.self, x: CGFloat, y: CGFloat) {
        target = .point(x: x, y: y)
    }

    public init(idType: (some Hashable & Sendable).Type = Never.self, x: CGFloat) {
        target = .point(x: x, y: nil)
    }

    public init(idType: (some Hashable & Sendable).Type = Never.self, y: CGFloat) {
        target = .point(x: nil, y: y)
    }

    private mutating func ask(_ target: Target) {
        self.target = target
        seed &+= 1
        positionedByUser = false
    }

    public mutating func scrollTo(id: some Hashable & Sendable, anchor: UnitPoint? = nil) {
        ask(.id(AnyHashableSendable(id), anchor))
    }

    public mutating func scrollTo(edge: Edge) {
        ask(.edge(edge))
    }

    public mutating func scrollTo(point: CGPoint) {
        ask(.point(x: point.x, y: point.y))
    }

    public mutating func scrollTo(x: CGFloat, y: CGFloat) {
        ask(.point(x: x, y: y))
    }

    public mutating func scrollTo(x: CGFloat) {
        ask(.point(x: x, y: nil))
    }

    public mutating func scrollTo(y: CGFloat) {
        ask(.point(x: nil, y: y))
    }

    public var isPositionedByUser: Bool {
        get { positionedByUser }
        set { positionedByUser = newValue }
    }

    public var edge: Edge? {
        if case let .edge(edge) = target { edge } else { nil }
    }

    public var point: CGPoint? {
        if case let .point(x, y) = target { CGPoint(x: x ?? 0, y: y ?? 0) } else { nil }
    }

    public var x: CGFloat? {
        if case let .point(x, _) = target { x } else { nil }
    }

    public var y: CGFloat? {
        if case let .point(_, y) = target { y } else { nil }
    }

    public var viewID: (any Hashable & Sendable)? {
        if case let .id(id, _) = target { id.base } else { nil }
    }

    public func viewID<ID>(type: ID.Type) -> ID? where ID: Hashable & Sendable {
        viewID as? ID
    }
}

/// An identifier that remembers that it may cross threads.
package struct AnyHashableSendable: Hashable, Sendable {
    package let base: any Hashable & Sendable

    package init(_ base: any Hashable & Sendable) {
        self.base = base
    }

    package static func == (lhs: Self, rhs: Self) -> Bool {
        AnyHashable(lhs.base) == AnyHashable(rhs.base)
    }

    package func hash(into hasher: inout Hasher) {
        hasher.combine(AnyHashable(base))
    }
}

@available(SwiftUI_v6_0, *)
extension ScrollPosition: Equatable {
    public static func == (lhs: ScrollPosition, rhs: ScrollPosition) -> Bool {
        guard lhs.seed == rhs.seed else { return false }
        switch (lhs.target, rhs.target) {
        case (.none, .none): return true
        case let (.id(a, b), .id(c, d)): return a == c && b == d
        case let (.edge(a), .edge(b)): return a == b
        case let (.point(a, b), .point(c, d)): return a == c && b == d
        default: return false
        }
    }
}
