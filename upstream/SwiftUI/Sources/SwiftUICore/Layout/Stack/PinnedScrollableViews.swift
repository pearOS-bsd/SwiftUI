//
//  PinnedScrollableViews.swift
//  SwiftUICore
//
//  pearOS (BSD-2-Clause). Declaration follows Apple's public interface.

/// A set of view types that may be pinned to the bounds of a scroll view.
@available(SwiftUI_v2_0, *)
public struct PinnedScrollableViews: OptionSet, Sendable {
    public let rawValue: UInt32

    public init(rawValue: UInt32) {
        self.rawValue = rawValue
    }

    public static let sectionHeaders = PinnedScrollableViews(rawValue: 1 << 0)
    public static let sectionFooters = PinnedScrollableViews(rawValue: 1 << 1)
}
