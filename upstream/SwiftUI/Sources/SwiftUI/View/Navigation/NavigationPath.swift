//
//  NavigationPath.swift
//  SwiftUI
//
//  pearOS (BSD-2-Clause). Declarations follow Apple's public interface.
//  Gap: no `codable` / CodableRepresentation.

/// A type-erased list of data for the content of a navigation stack.
@available(SwiftUI_v4_0, *)
public struct NavigationPath: Equatable {
    var elements: [AnyHashable]

    public var count: Int { elements.count }

    public var isEmpty: Bool { elements.isEmpty }

    public init() {
        elements = []
    }

    public init<S>(_ elements: S) where S: Sequence, S.Element: Hashable {
        self.elements = elements.map { AnyHashable($0) }
    }

    public mutating func append<V>(_ value: V) where V: Hashable {
        elements.append(AnyHashable(value))
    }

    public mutating func removeLast(_ k: Int = 1) {
        elements.removeLast(k)
    }
}
