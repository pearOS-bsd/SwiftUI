//
//  ViewGraphHost.swift
//  SwiftUICore
//
//  A view graph and its renderer without a view of their own: AppKit's SwiftUI
//  backed controls hold one and act as its `ViewGraphRootValueUpdater` and
//  render delegate. The member signatures are those of Apple's exports.

#if canImport(QuartzCore)
public import Foundation
package import OpenAttributeGraphShims
public import QuartzCore

// MARK: - ViewGraphHostDelegate

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public protocol ViewGraphHostDelegate: AnyObject {
    func updateGraphInputs(_ inputs: inout _GraphInputs)
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension ViewGraphHostDelegate {
    public func updateGraphInputs(_ inputs: inout _GraphInputs) {}
}

// MARK: - ViewGraphHostEnvironmentWrapper

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public class ViewGraphHostEnvironmentWrapper: NSObject, NSSecureCoding {
    public var environment: EnvironmentValues = .init()

    public var phase: ViewGraphHost.Phase = .init()

    override public init() {
        super.init()
    }

    public static var supportsSecureCoding: Bool { true }

    public required init?(coder: NSCoder) {
        super.init()
    }

    // The values are live graph state: nothing of them is archived.
    public func encode(with coder: NSCoder) {}
}

// MARK: - ViewGraphHost

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public class ViewGraphHost {
    // MARK: Idiom

    public struct Idiom: Hashable {
        package var base: AnyInterfaceIdiom

        package init(_ base: AnyInterfaceIdiom) {
            self.base = base
        }

        public static var phone: Idiom { Idiom(AnyInterfaceIdiom(.phone)) }
        public static var pad: Idiom { Idiom(AnyInterfaceIdiom(.pad)) }
        public static var tv: Idiom { Idiom(AnyInterfaceIdiom(.tv)) }
        public static var watch: Idiom { Idiom(AnyInterfaceIdiom(.watch)) }
        public static var carPlay: Idiom { Idiom(AnyInterfaceIdiom(.carPlay)) }
        public static var mac: Idiom { Idiom(AnyInterfaceIdiom(.mac)) }
        public static var vision: Idiom { Idiom(AnyInterfaceIdiom(.vision)) }
    }

    // MARK: Phase

    public struct Phase: Equatable {
        package var base: _GraphInputs.Phase

        package init(base: _GraphInputs.Phase = .init()) {
            self.base = base
        }
    }

    // MARK: LayoutInvalidator

    public struct LayoutInvalidator {
        package weak var viewGraph: ViewGraph?

        package var layoutComputer: WeakAttribute<LayoutComputer>

        package init(viewGraph: ViewGraph?, layoutComputer: WeakAttribute<LayoutComputer>) {
            self.viewGraph = viewGraph
            self.layoutComputer = layoutComputer
        }

        public func invalidate() {
            guard let viewGraph else {
                return
            }
            viewGraph.asyncTransaction(
                .current,
                invalidating: layoutComputer,
                style: .immediate
            )
        }
    }

    // MARK: State

    public final weak var updateDelegate: (any ViewGraphRootValueUpdater)?

    public final weak var renderDelegate: (any ViewGraphRenderDelegate)?

    public final weak var delegate: (any ViewGraphHostDelegate)?

    package final var idiom: Idiom?

    package final var initialInheritedEnvironment: EnvironmentValues?

    package final let viewGraph: ViewGraph

    package final let renderer: DisplayList.ViewRenderer

    package final var currentTimestamp: Time = .zero

    package final var valuesNeedingUpdate: ViewGraphRootValues = .all

    package final var renderingPhase: ViewRenderingPhase = .none

    package final var externalUpdateCount: Int = .zero

    private let setRootViewValue: (Any) -> Void

    private var updateTimer: Timer?

    private var displayLink: CADisplayLink?

    private var displayLinkTarget: DisplayLinkTarget?

    public convenience init<Root>(
        rootViewType: Root.Type,
        viewDefinition: PlatformViewDefinition.Type
    ) where Root: View {
        self.init(rootViewType: rootViewType, outputs: .defaults, viewDefinition: viewDefinition)
    }

    package init<Root>(
        rootViewType: Root.Type,
        outputs: ViewGraph.Outputs,
        viewDefinition: PlatformViewDefinition.Type
    ) where Root: View {
        Update.begin()
        let viewGraph = ViewGraph(
            rootViewType: ModifiedContent<Root, HitTestBindingModifier>.self,
            requestedOutputs: outputs
        )
        self.viewGraph = viewGraph
        renderer = DisplayList.ViewRenderer(platform: .init(definition: viewDefinition))
        setRootViewValue = { [unowned viewGraph] view in
            viewGraph.setRootView((view as! Root).modifier(HitTestBindingModifier()))
        }
        Update.end()
    }

    deinit {
        updateTimer?.invalidate()
        displayLink?.invalidate()
    }

    // MARK: Lifecycle

    public final func setUp() {
        viewGraph.append(feature: GraphInputsFeature(host: self))
        updateDelegate?.initializeViewGraph()
    }

    public final func tearDown(delegate: any ViewGraphRootValueUpdater) {
        clearDisplayLink()
        clearUpdateTimer()
        if viewGraph.delegate === delegate {
            viewGraph.delegate = nil
        }
    }

    // MARK: Root values

    public final func setRootView<Root>(_ view: Root) where Root: View {
        setRootViewValue(view)
    }

    public final func updateRootView(transaction: Transaction) {
        viewGraph.asyncTransaction(transaction) { [weak self] in
            self?.updateDelegate?.updateRootView()
        }
    }

    public final var environment: EnvironmentValues {
        viewGraph.environment
    }

    public final func setEnvironment(_ environment: EnvironmentValues, wrapper: ViewGraphHostEnvironmentWrapper) {
        viewGraph.setEnvironment(environment)
        viewGraph.setPhase(wrapper.phase.base)
        viewGraph.updatePreferenceBridge(environment: environment) { [weak self] in
            self?.updateDelegate?.updateEnvironment()
        }
    }

    public final func setProposedSize(_ size: CGSize) {
        viewGraph.setProposedSize(size)
    }

    public final func setContainerSize(_ size: CGSize) {
        viewGraph.setContainerSize(ViewSize.fixed(size))
    }

    @discardableResult
    public final func setSafeAreaInsets(_ insets: EdgeInsets?, keyboardHeight: CGFloat?) -> Bool {
        viewGraph.setSafeAreaInsets(insets ?? .zero)
    }

    @discardableResult
    public final func invalidateTransform() -> Bool {
        viewGraph.invalidateTransform()
    }

    public final func updateRemovedState(isUnattached: Bool, isHiddenForReuse: Bool) {
        var removedState: GraphHost.RemovedState = []
        if isUnattached {
            removedState.insert(.unattached)
        }
        if isHiddenForReuse {
            removedState.insert(.hiddenForReuse)
        }
        Update.locked {
            if isHiddenForReuse {
                cancelAsyncRendering()
            }
            viewGraph.removedState = removedState
        }
    }

    // MARK: Update scheduling

    public final var mayDeferUpdate: Bool {
        viewGraph.mayDeferUpdate
    }

    public final var updateRequiredMainThread: Bool {
        viewGraph.updateRequiredMainThread
    }

    public final func nextRenderInterval(interval: () -> Double) -> Double {
        displayLink == nil ? interval() : 0
    }

    public final func startUpdateTimer(delay: Double) {
        clearUpdateTimer()
        updateTimer = withDelay(max(delay, 0.1)) { [weak self] in
            guard let self else {
                return
            }
            updateTimer = nil
            updateDelegate?.requestUpdate(after: .zero)
        }
    }

    package final func clearUpdateTimer() {
        updateTimer?.invalidate()
        updateTimer = nil
    }

    public final func startDisplayLink(delay: Double, makeCADisplayLink: (Any, Selector) -> CADisplayLink?) {
        clearDisplayLink()
        let target = DisplayLinkTarget(host: self)
        guard let link = makeCADisplayLink(target, #selector(DisplayLinkTarget.tick(_:))) else {
            startUpdateTimer(delay: delay)
            return
        }
        displayLinkTarget = target
        displayLink = link
        link.add(to: .main, forMode: .common)
    }

    public final func clearDisplayLink() {
        displayLink?.invalidate()
        displayLink = nil
        displayLinkTarget = nil
    }

    public final func cancelAsyncRendering() {
        clearDisplayLink()
    }

    // MARK: Queries

    public final func preferenceValue<K>(_ key: K.Type) -> K.Value where K: HostPreferenceKey {
        Update.perform {
            viewGraph.preferenceValue(key)
        }
    }

    public final func convertAnchor<Value>(_ anchor: Anchor<Value>) -> Value {
        anchor.convert(to: viewGraph.transform)
    }

    public final func rootContentPath(kind: ContentShapeKinds) -> Path {
        var path = Path()
        Update.perform {
            guard let responder = viewGraph.rootResponders?.first else {
                return
            }
            responder.addContentPath(to: &path, kind: kind, in: .root, observer: nil)
        }
        return path
    }

    public final func observeSizeThatFitsChanges(proposal: ProposedViewSize, handler: @escaping (CGSize) -> Void) {
        viewGraph.sizeThatFitsObservers.addObserver(
            for: _ProposedSize(width: proposal.width, height: proposal.height),
            exclusive: false
        ) { _, size in
            handler(size)
        }
    }

    public final func `as`<T>(_ type: T.Type) -> T? {
        if T.self == (any ViewGraphOwner).self {
            return (self as any ViewGraphOwner) as? T
        } else if T.self == DisplayList.ViewRenderer.self {
            return renderer as? T
        } else if T.self == (any ViewGraphRenderDelegate).self {
            return renderDelegate as? T
        } else if T.self == (any RootTransformProvider).self {
            return (self as any RootTransformProvider) as? T
        }
        return nil
    }
}

extension ViewGraphHost: ViewGraphOwner {}

extension ViewGraphHost: RootTransformProvider {
    package func rootTransform() -> ViewTransform {
        ViewTransform()
    }
}

// MARK: - ViewGraphHost + graph inputs

extension ViewGraphHost {
    fileprivate struct GraphInputsFeature: ViewGraphFeature {
        weak var host: ViewGraphHost?

        func modifyViewInputs(inputs: inout _ViewInputs, graph: ViewGraph) {
            if let idiom = host?.idiom {
                inputs.base[InterfaceIdiomInput.self] = idiom.base
            }
            host?.delegate?.updateGraphInputs(&inputs.base)
        }
    }

    // A display link retains its target: this one does not retain the host.
    fileprivate final class DisplayLinkTarget: NSObject {
        weak var host: ViewGraphHost?

        init(host: ViewGraphHost) {
            self.host = host
        }

        @objc func tick(_ link: CADisplayLink) {
            guard let host, let updater = host.updateDelegate else {
                link.invalidate()
                return
            }
            updater.render(targetTimestamp: Time(seconds: link.targetTimestamp))
        }
    }
}

// MARK: - _GraphInputs + viewGraphHostIdiom

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension _GraphInputs {
    public var viewGraphHostIdiom: ViewGraphHost.Idiom? {
        get { self[InterfaceIdiomInput.self].map { ViewGraphHost.Idiom($0) } }
        set { self[InterfaceIdiomInput.self] = newValue?.base }
    }
}
#endif
