//
//  ListMetrics.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  The least heights of a list's rows and headers.

public import Foundation
public import SwiftUICore

// MARK: - List metrics

private struct MinListRowHeightKey: EnvironmentKey {
    static var defaultValue: CGFloat? { nil }
}

private struct MinListHeaderHeightKey: EnvironmentKey {
    static var defaultValue: CGFloat? { nil }
}

@available(SwiftUI_v1_0, *)
extension EnvironmentValues {
    /// What a program set, or 24 pt: the value Apple's gives on macOS 26 (tests/names).
    public var defaultMinListRowHeight: CGFloat {
        get { self[MinListRowHeightKey.self] ?? 24 }
        set { self[MinListRowHeightKey.self] = newValue }
    }

    public var defaultMinListHeaderHeight: CGFloat? {
        get { self[MinListHeaderHeightKey.self] }
        set { self[MinListHeaderHeightKey.self] = newValue }
    }

    var setMinListRowHeight: CGFloat? { self[MinListRowHeightKey.self] }
}