//
//  ViewRendererHostProperties.swift
//  SwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete

package typealias ViewRendererHostProperties = ViewGraphRootValues

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
@frozen
public struct ViewGraphRootValues: OptionSet, Sendable {
    public let rawValue: UInt16

    public init(rawValue: UInt16) {
        self.rawValue = rawValue
    }

    public static var rootView: ViewGraphRootValues { .init(rawValue: 1 << 0) }

    public static var environment: ViewGraphRootValues { .init(rawValue: 1 << 1) }

    public static var transform: ViewGraphRootValues { .init(rawValue: 1 << 2) }

    public static var size: ViewGraphRootValues { .init(rawValue: 1 << 3) }

    public static var safeArea: ViewGraphRootValues { .init(rawValue: 1 << 4) }

    public static var containerSize: ViewGraphRootValues { .init(rawValue: 1 << 5) }

    public static var focusStore: ViewGraphRootValues { .init(rawValue: 1 << 6) }

    public static var focusedItem: ViewGraphRootValues { .init(rawValue: 1 << 7) }

    public static var focusedValues: ViewGraphRootValues { .init(rawValue: 1 << 8) }

    public static var all: ViewGraphRootValues { [
        .rootView, .environment, .transform,
        .size, .safeArea, .containerSize,
        .focusStore, .focusedItem, focusedValues,
    ] }
}
