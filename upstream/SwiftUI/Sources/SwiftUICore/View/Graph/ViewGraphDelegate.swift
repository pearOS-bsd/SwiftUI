//
//  ViewGraphDelegate.swift
//  SwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public protocol ViewGraphDelegate: GraphDelegate {
    func `as`<T>(_ type: T.Type) -> T?
    func requestUpdate(after delay: Double)
    func setNeedsUpdate()
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension ViewGraphDelegate {
    public func `as`<T>(_ type: T.Type) -> T? { nil }

    public func setNeedsUpdate() {
        requestUpdate(after: 0)
    }
}
