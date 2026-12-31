//
//  ViewGraphRootValueUpdater.swift
//  SwiftUICore
//
//  The object that feeds a view graph which it does not own: AppKit's SwiftUI
//  backed controls conform to this and hold a `ViewGraphHost`. The state (graph,
//  time, pending values) lives in the `ViewGraphOwner`, which the conformer
//  hands out through `as(_:)`.

public import Foundation
import OpenAttributeGraphShims

// MARK: - ViewGraphOwner

package protocol ViewGraphOwner: AnyObject {
    var viewGraph: ViewGraph { get }

    var currentTimestamp: Time { get set }

    var valuesNeedingUpdate: ViewGraphRootValues { get set }

    var renderingPhase: ViewRenderingPhase { get set }

    var externalUpdateCount: Int { get set }
}

// MARK: - ViewGraphRootValueUpdater

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public protocol ViewGraphRootValueUpdater: ViewGraphDelegate {
    func updateRootView()

    func updateEnvironment()

    func updateTransform()

    func updateSize()

    func updateSafeArea()

    func updateContainerSize()

    func updateFocusStore()

    func updateFocusedItem()

    func updateFocusedValues()

    func updateAccessibilityEnvironment()
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension ViewGraphRootValueUpdater {
    public func updateTransform() {
        _ = owner?.viewGraph.invalidateTransform()
    }

    public func updateFocusStore() {}

    public func updateFocusedItem() {}

    public func updateFocusedValues() {}

    public func updateAccessibilityEnvironment() {}

    private var owner: (any ViewGraphOwner)? {
        self.as((any ViewGraphOwner).self)
    }

    package func initializeViewGraph() {
        owner?.viewGraph.delegate = self
    }

    package func invalidateViewGraphDelegate() {
        guard let owner, owner.viewGraph.delegate === self else {
            return
        }
        owner.viewGraph.delegate = nil
    }

    public func updateGraph<T>(body: (GraphHost) -> T) -> T {
        guard let owner else {
            preconditionFailure("ViewGraphRootValueUpdater without a ViewGraphOwner")
        }
        return Update.perform {
            Graph.withoutUpdate {
                updateGraph()
                return body(owner.viewGraph)
            }
        }
    }

    public func graphDidChange() {
        Update.locked {
            if let owner, owner.renderingPhase == ViewRenderingPhase.none {
                requestUpdate(after: .zero)
            }
        }
    }

    public func preferencesDidChange() {}

    public func invalidateProperties(_ values: ViewGraphRootValues, mayDeferUpdate: Bool = true) {
        guard let owner else {
            return
        }
        Update.locked {
            guard !owner.valuesNeedingUpdate.contains(values) else {
                return
            }
            owner.valuesNeedingUpdate = owner.valuesNeedingUpdate.union(values)
            owner.viewGraph.setNeedsUpdate(mayDeferUpdate: mayDeferUpdate, values: owner.valuesNeedingUpdate)
            requestUpdate(after: .zero)
        }
    }

    package func updateGraph() {
        guard let owner else {
            return
        }
        let values = owner.valuesNeedingUpdate
        guard !values.isEmpty else {
            return
        }
        Update.syncMain {
            func update(_ value: ViewGraphRootValues, _ body: () -> Void) {
                guard values.contains(value) else {
                    return
                }
                owner.valuesNeedingUpdate.remove(value)
                body()
            }
            update(.rootView) { updateRootView() }
            update(.environment) { updateEnvironment() }
            update(.transform) { updateTransform() }
            update(.size) { updateSize() }
            update(.safeArea) { updateSafeArea() }
            update(.containerSize) { updateContainerSize() }
            update(.focusStore) { updateFocusStore() }
            update(.focusedItem) { updateFocusedItem() }
            update(.focusedValues) { updateFocusedValues() }
        }
    }

    public func render(interval: Double = 0, updateDisplayList: Bool = true, targetTimestamp: Time? = nil) {
        guard let owner else {
            return
        }
        Update.begin()
        defer { Update.end() }
        guard owner.renderingPhase == .none else {
            return
        }
        let viewGraph = owner.viewGraph
        owner.currentTimestamp += interval
        let time = owner.currentTimestamp
        viewGraph.flushTransactions()
        Graph.withoutUpdate {
            updateGraph()
        }
        owner.renderingPhase = .rendering
        var (displayList, version) = (DisplayList(), DisplayList.Version())
        var isFirst = true
        repeat {
            var shouldContinue = isFirst
            Update.dispatchActions()
            viewGraph.updateOutputs(at: time)
            Update.dispatchActions()
            viewGraph.flushTransactions()
            if updateDisplayList {
                (displayList, version) = viewGraph.rootDisplayList ?? (.init(), .init())
            }
            isFirst = false
            if !Update.canDispatch {
                shouldContinue = shouldContinue && viewGraph.needsTransaction
            }
            guard shouldContinue else {
                break
            }
        } while true
        var nextTime = viewGraph.nextUpdate.views.time
        if updateDisplayList,
           let delegate = self.as((any ViewGraphRenderDelegate).self),
           let renderer = self.as(DisplayList.ViewRenderer.self) {
            var context = ViewGraphRenderContext(contentsScale: .zero, opaqueBackground: false)
            delegate.updateRenderContext(&context)
            var environment = DisplayList.ViewRenderer.Environment(contentsScale: context.contentsScale)
            #if os(macOS)
            environment.opaqueBackground = context.opaqueBackground
            #endif
            let rootView = delegate.renderingRootView
            nextTime = delegate.withMainThreadRender(wasAsync: false) {
                renderer.render(
                    rootView: rootView,
                    from: displayList,
                    time: time,
                    nextTime: nextTime,
                    version: version,
                    maxVersion: DisplayList.Version(forUpdate: ()),
                    environment: environment
                )
            }
        }
        owner.renderingPhase = .none
        if nextTime.seconds.isFinite {
            let delay = max(nextTime.seconds, time.seconds) - time.seconds
            requestUpdate(after: max(delay, 1e-6))
        }
    }

    public func _preferenceValue<K>(_ key: K.Type) -> K.Value where K: HostPreferenceKey {
        updateGraph { _ in
            owner!.viewGraph.preferenceValue(key)
        }
    }

    public func _addPreference<K>(_ key: K.Type) where K: HostPreferenceKey {
        owner?.viewGraph.addPreference(key)
    }

    public func _idealSize() -> CGSize {
        _sizeThatFits(.unspecified)
    }

    public func _sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        updateGraph { _ in
            owner!.viewGraph.sizeThatFits(_ProposedSize(width: proposal.width, height: proposal.height))
        }
    }

    public func _explicitAlignment(of guide: HorizontalAlignment, at size: CGSize) -> CGFloat? {
        updateGraph { _ in
            owner!.viewGraph.explicitAlignment(of: guide, at: size)
        }
    }

    public func _explicitAlignment(of guide: VerticalAlignment, at size: CGSize) -> CGFloat? {
        updateGraph { _ in
            owner!.viewGraph.explicitAlignment(of: guide, at: size)
        }
    }

    public func _alignment(of guide: HorizontalAlignment, at size: CGSize) -> CGFloat {
        updateGraph { _ in
            owner!.viewGraph.alignment(of: guide, at: size)
        }
    }

    public func _alignment(of guide: VerticalAlignment, at size: CGSize) -> CGFloat {
        updateGraph { _ in
            owner!.viewGraph.alignment(of: guide, at: size)
        }
    }

    public var isRendering: Bool {
        guard let owner else {
            return false
        }
        return owner.renderingPhase != .none
    }

    public var responderNode: ResponderNode? {
        updateGraph { _ in
            owner!.viewGraph.rootResponders?.first
        }
    }

    public func invalidate() {
        invalidateViewGraphDelegate()
    }
}
