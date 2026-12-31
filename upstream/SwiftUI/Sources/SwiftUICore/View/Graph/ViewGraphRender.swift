//
//  ViewGraphRender.swift
//  SwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete

public import Foundation

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public protocol ViewGraphRenderDelegate: AnyObject {
    var renderingRootView: AnyObject { get }
    func updateRenderContext(_ context: inout ViewGraphRenderContext)
    func withMainThreadRender(wasAsync: Bool, _ body: () -> Time) -> Time
    func renderIntervalForDisplayLink(timestamp: Time) -> Double
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension ViewGraphRenderDelegate {
    public func renderIntervalForDisplayLink(timestamp: Time) -> Double { .zero }

    public func withMainThreadRender(wasAsync: Bool, _ body: () -> Time) -> Time {
        body()
    }
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public struct ViewGraphRenderContext {
    public var contentsScale: CGFloat
    public var opaqueBackground: Bool

    public init(contentsScale: CGFloat, opaqueBackground: Bool) {
        self.contentsScale = contentsScale
        self.opaqueBackground = opaqueBackground
    }
}

package protocol ViewGraphRenderHost {
    func renderDisplayList(
        _ displayList: DisplayList,
        asynchronous: Bool,
        time: Time,
        nextTime: Time,
        targetTimestamp: Time?,
        version: DisplayList.Version,
        maxVersion: DisplayList.Version
    ) -> Time
}

package protocol ViewGraphRenderObserver {
    func didRender()
}
