//
//  CoreViewRepresentable.swift
//  SwiftUICore
//
//  A platform view another framework puts in a view graph. AppKit's SwiftUI
//  backed controls conform to these protocols and bring their own host view;
//  the member signatures are those of Apple's exports.
//
//  Not yet done: a view responder for the host, and the features added through
//  `appendFeature(to:)`.

#if canImport(QuartzCore)
public import Foundation
package import OpenAttributeGraphShims

// MARK: - CoreViewRepresentable

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public protocol CoreViewRepresentable: View where Host.Content == Self {
    associatedtype PlatformViewProvider

    associatedtype Host: CoreViewRepresentableHost

    associatedtype Coordinator

    static var dynamicProperties: CoreViewRepresentableDynamicPropertyFields { get }

    static func appendFeature(to buffer: inout CoreViewRepresentableFeatureBufferProxy)

    func makeViewProvider(context: PlatformViewRepresentableContext<Self>) -> PlatformViewProvider

    func updateViewProvider(_ provider: PlatformViewProvider, context: PlatformViewRepresentableContext<Self>)

    func resetViewProvider(_ provider: PlatformViewProvider, coordinator: Coordinator, destroy: () -> Void)

    static func dismantleViewProvider(_ provider: PlatformViewProvider, coordinator: Coordinator)

    static func platformView(for provider: PlatformViewProvider) -> AnyObject

    func makeCoordinator() -> Coordinator

    func sizeThatFits(_ proposal: ProposedViewSize, provider: PlatformViewProvider, context: PlatformViewRepresentableContext<Self>) -> CGSize?

    func overrideSizeThatFits(_ size: inout CGSize, in proposal: ProposedViewSize, platformView: PlatformViewProvider)

    static var isViewController: Bool { get }

    static func shouldEagerlyUpdateSafeArea(_ provider: PlatformViewProvider) -> Bool

    static func layoutOptions(_ provider: PlatformViewProvider) -> CoreViewRepresentableLayoutOptions

    func _identifiedViewTree(in provider: PlatformViewProvider) -> Any

    func overrideLayoutTraits(_ traits: inout _LayoutTraits, for provider: PlatformViewProvider)
}

// MARK: - CoreViewRepresentableHost

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public protocol CoreViewRepresentableHost: AnyObject {
    associatedtype Content: CoreViewRepresentable

    init(_ provider: Content.PlatformViewProvider, host: (any ViewGraphRootValueUpdater)?, environment: EnvironmentValues, viewPhase: ViewGraphHost.Phase)

    var coreRepresentedViewProvider: Content.PlatformViewProvider { get }

    var coreLayoutInvalidator: ViewGraphHost.LayoutInvalidator? { get set }

    func coreUpdateEnvironment(_ environment: EnvironmentValues, viewPhase: ViewGraphHost.Phase)

    func coreUpdateSafeAreaInsets(_ insets: EdgeInsets)

    func coreLayoutSizeThatFits(_ size: CGSize, fixedAxes: Axis.Set) -> CGSize

    func coreLayoutTraits() -> _LayoutTraits

    func coreBaselineOffsets(at size: CGSize) -> CoreBaselineOffsetPair
}

// MARK: - CoreBaselineOffsetPair

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public struct CoreBaselineOffsetPair {
    public var firstFromTop: CGFloat

    public var lastFromBottom: CGFloat

    public init(firstFromTop: CGFloat, lastFromBottom: CGFloat) {
        self.firstFromTop = firstFromTop
        self.lastFromBottom = lastFromBottom
    }

    public static var zero: CoreBaselineOffsetPair {
        CoreBaselineOffsetPair(firstFromTop: 0, lastFromBottom: 0)
    }
}

// MARK: - CoreViewRepresentableLayoutOptions

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public struct CoreViewRepresentableLayoutOptions: OptionSet {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static var propagatesSafeArea: CoreViewRepresentableLayoutOptions { .init(rawValue: 1 << 0) }

    public static var stretchesWithWindowSizeStayPutPriority: CoreViewRepresentableLayoutOptions { .init(rawValue: 1 << 1) }

    public static var invalidatesSizeOnConstraintChanges: CoreViewRepresentableLayoutOptions { .init(rawValue: 1 << 2) }

    public static var `default`: CoreViewRepresentableLayoutOptions { [] }
}

// MARK: - CoreViewRepresentableDynamicPropertyFields

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public struct CoreViewRepresentableDynamicPropertyFields {
    package var base: DynamicPropertyCache.Fields

    package init(base: DynamicPropertyCache.Fields) {
        self.base = base
    }

    public init(for type: Any.Type) {
        base = DynamicPropertyCache.fields(of: type)
    }
}

// MARK: - CoreViewRepresentableFeatureBufferProxy

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public struct CoreViewRepresentableFeatureBufferProxy {
    package init() {}
}

// MARK: - PlatformViewRepresentableContext

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public struct PlatformViewRepresentableContext<Content> where Content: CoreViewRepresentable {
    public var values: RepresentableContextValues

    public let coordinator: Content.Coordinator

    package init(
        coordinator: Content.Coordinator,
        preferenceBridge: PreferenceBridge?,
        transaction: Transaction,
        environmentStorage: RepresentableContextValues.EnvironmentStorage
    ) {
        values = .init(
            preferenceBridge: preferenceBridge,
            transaction: transaction,
            environmentStorage: environmentStorage
        )
        self.coordinator = coordinator
    }

    public var environment: EnvironmentValues { values.environment }

    public var transaction: Transaction { values.transaction }
}

// MARK: - CoreViewRepresentable + Defaults

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension CoreViewRepresentable where Coordinator == () {
    public func makeCoordinator() {}
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension CoreViewRepresentable {
    public var body: Never {
        preconditionFailure("body() should not be called on \(Self.self).")
    }

    public static var dynamicProperties: CoreViewRepresentableDynamicPropertyFields {
        CoreViewRepresentableDynamicPropertyFields(for: Self.self)
    }

    public static var isViewController: Bool { false }

    public static func shouldEagerlyUpdateSafeArea(_ provider: PlatformViewProvider) -> Bool { false }

    public static func layoutOptions(_ provider: PlatformViewProvider) -> CoreViewRepresentableLayoutOptions { .default }

    public func resetViewProvider(_ provider: PlatformViewProvider, coordinator: Coordinator, destroy: () -> Void) {
        destroy()
    }

    public static func dismantleViewProvider(_ provider: PlatformViewProvider, coordinator: Coordinator) {}

    public func sizeThatFits(_ proposal: ProposedViewSize, provider: PlatformViewProvider, context: PlatformViewRepresentableContext<Self>) -> CGSize? { nil }

    public func overrideSizeThatFits(_ size: inout CGSize, in proposal: ProposedViewSize, platformView: PlatformViewProvider) {}

    nonisolated public static func _makeViewList(view: _GraphValue<Self>, inputs: _ViewListInputs) -> _ViewListOutputs {
        _unaryViewList(view: view, inputs: inputs)
    }

    /// Apple's conformers call this from the `_makeViewList` they emit.
    nonisolated public static func _unaryViewList<V>(view: _GraphValue<V>, inputs: _ViewListInputs) -> _ViewListOutputs where V: View {
        _ViewListOutputs.unaryViewList(view: view, inputs: inputs)
    }

    nonisolated public static func _viewListCount(inputs: _ViewListCountInputs) -> Int? {
        1
    }

    nonisolated public static func _makeView(view: _GraphValue<Self>, inputs: _ViewInputs) -> _ViewOutputs {
        var inputs = inputs
        let bridge = PreferenceBridge()
        let fields = dynamicProperties.base
        let links = _DynamicPropertyBuffer(fields: fields, container: view, inputs: &inputs.base)
        let child = Attribute(
            CoreViewChild<Self>(
                view: view.value,
                environment: inputs.environment,
                transaction: inputs.transaction,
                phase: inputs.viewPhase,
                bridge: bridge,
                links: links
            )
        )
        links.traceMountedProperties(to: view, fields: fields)
        var outputs = _ViewOutputs()
        if inputs.preferences.requiresDisplayList {
            let identity = DisplayList.Identity()
            inputs.pushIdentity(identity)
            outputs.displayList = Attribute(
                CoreViewDisplayList<Self>(
                    identity: identity,
                    leaf: child,
                    position: inputs.animatedPosition(),
                    containerPosition: inputs.containerPosition,
                    size: inputs.animatedSize()
                )
            )
        }
        if inputs.requestsLayoutComputer {
            outputs.layoutComputer = Attribute(
                CoreViewLayoutComputer<Self>(leaf: child, environment: inputs.environment)
            )
        }
        // A hosting view made inside the represented view takes the bridge
        // from its environment, and with it these inputs: that is how the
        // `content` of a view modifier keeps its body there (Apple's
        // `_makeView` makes the same call).
        bridge.wrapOutputs(&outputs.preferences, inputs: inputs)
        return outputs
    }
}

// MARK: - CoreViewLeaf

/// The state of one represented view, made and updated by `CoreViewChild`.
private struct CoreViewLeaf<Content> where Content: CoreViewRepresentable {
    let content: Content
    let host: Content.Host
    let coordinator: Content.Coordinator
}

// MARK: - CoreViewChild

private struct CoreViewChild<Content>: StatefulRule where Content: CoreViewRepresentable {
    @Attribute var view: Content
    @Attribute var environment: EnvironmentValues
    @Attribute var transaction: Transaction
    @Attribute var phase: _GraphInputs.Phase
    let bridge: PreferenceBridge
    var links: _DynamicPropertyBuffer
    var coordinator: Content.Coordinator?
    var platformHost: Content.Host?
    var resetSeed: UInt32 = 0

    init(
        view: Attribute<Content>,
        environment: Attribute<EnvironmentValues>,
        transaction: Attribute<Transaction>,
        phase: Attribute<_GraphInputs.Phase>,
        bridge: PreferenceBridge,
        links: _DynamicPropertyBuffer
    ) {
        _view = view
        _environment = environment
        _transaction = transaction
        _phase = phase
        self.bridge = bridge
        self.links = links
    }

    typealias Value = CoreViewLeaf<Content>

    mutating func updateValue() {
        var (view, viewChanged) = $view.changedValue()
        let (phase, phaseChanged) = $phase.changedValue()
        var (environment, environmentChanged) = $environment.changedValue()
        if phase.resetSeed != resetSeed {
            links.reset()
            reset()
            resetSeed = phase.resetSeed
        }
        let linksChanged = withUnsafeMutablePointer(to: &view) { pointer in
            links.update(container: pointer, phase: phase)
        }
        guard linksChanged || !hasValue || viewChanged || phaseChanged || environmentChanged || AnyAttribute.currentWasModified else {
            return
        }
        let transaction = Graph.withoutUpdate {
            if coordinator == nil {
                coordinator = view.makeCoordinator()
            }
            return self.transaction
        }
        environment.preferenceBridge = bridge
        let context = PlatformViewRepresentableContext<Content>(
            coordinator: coordinator!,
            preferenceBridge: bridge,
            transaction: transaction,
            environmentStorage: .eager(environment)
        )
        let graphPhase = ViewGraphHost.Phase(base: phase)
        let updater = ViewGraph.viewRendererHost as? any ViewGraphRootValueUpdater
        withObservation {
            Graph.withoutUpdate {
                context.values.asCurrent {
                    if let platformHost {
                        if environmentChanged || phaseChanged {
                            platformHost.coreUpdateEnvironment(environment, viewPhase: graphPhase)
                        }
                    } else {
                        platformHost = Content.Host(
                            view.makeViewProvider(context: context),
                            host: updater,
                            environment: environment,
                            viewPhase: graphPhase
                        )
                    }
                    view.updateViewProvider(platformHost!.coreRepresentedViewProvider, context: context)
                }
            }
        }
        value = CoreViewLeaf(content: view, host: platformHost!, coordinator: coordinator!)
    }

    mutating func reset() {
        guard let coordinator, let provider = platformHost?.coreRepresentedViewProvider else {
            return
        }
        Graph.withoutUpdate {
            view.resetViewProvider(provider, coordinator: coordinator) {
                Content.dismantleViewProvider(provider, coordinator: coordinator)
                self.coordinator = nil
                platformHost = nil
            }
        }
    }
}

extension CoreViewChild: ObservedAttribute {
    mutating func destroy() {
        links.destroy()
        if let coordinator, let provider = platformHost?.coreRepresentedViewProvider {
            Update.syncMain {
                Content.dismantleViewProvider(provider, coordinator: coordinator)
            }
        }
        coordinator = nil
        platformHost = nil
        bridge.invalidate()
    }
}

// MARK: - CoreViewDisplayList

private struct CoreViewDisplayList<Content>: StatefulRule where Content: CoreViewRepresentable {
    let identity: DisplayList.Identity
    @Attribute var leaf: CoreViewLeaf<Content>
    @Attribute var position: ViewOrigin
    @Attribute var containerPosition: ViewOrigin
    @Attribute var size: ViewSize
    var contentSeed = DisplayList.Seed()

    init(
        identity: DisplayList.Identity,
        leaf: Attribute<CoreViewLeaf<Content>>,
        position: Attribute<ViewOrigin>,
        containerPosition: Attribute<ViewOrigin>,
        size: Attribute<ViewSize>
    ) {
        self.identity = identity
        _leaf = leaf
        _position = position
        _containerPosition = containerPosition
        _size = size
    }

    typealias Value = DisplayList

    mutating func updateValue() {
        let version = DisplayList.Version(forUpdate: ())
        let (leaf, leafChanged) = $leaf.changedValue()
        if leafChanged {
            contentSeed = .init(version)
        }
        var item = DisplayList.Item(
            .content(.init(
                .platformView(CoreViewFactory<Content>(host: leaf.host)),
                seed: contentSeed
            )),
            frame: CGRect(origin: CGPoint(position - containerPosition), size: size.value),
            identity: identity,
            version: version
        )
        item.canonicalize()
        value = DisplayList(item)
    }
}

// MARK: - CoreViewFactory

private struct CoreViewFactory<Content>: PlatformViewFactory where Content: CoreViewRepresentable {
    let host: Content.Host

    var viewType: any Any.Type { Content.self }

    func makePlatformView() -> AnyObject? {
        host
    }

    func updatePlatformView(_ view: inout AnyObject) {
        view = host
    }

    func renderPlatformView(in ctx: GraphicsContext, size: CGSize, renderer: DisplayList.GraphicsRenderer) {
        Update.syncMain {
            renderer.renderPlatformView(host, in: ctx, size: size, viewType: Content.self)
        }
    }
}

// MARK: - CoreViewLayoutComputer

private struct CoreViewLayoutComputer<Content>: StatefulRule where Content: CoreViewRepresentable {
    @Attribute var leaf: CoreViewLeaf<Content>
    @Attribute var environment: EnvironmentValues

    typealias Value = LayoutComputer

    mutating func updateValue() {
        let leaf = leaf
        if leaf.host.coreLayoutInvalidator == nil {
            leaf.host.coreLayoutInvalidator = ViewGraphHost.LayoutInvalidator(
                viewGraph: GraphHost.currentHost as? ViewGraph,
                layoutComputer: WeakAttribute(attribute)
            )
        }
        update(to: CoreViewLayoutEngine(leaf: leaf, environment: $environment, context: AnyRuleContext(context)))
    }
}

// MARK: - CoreViewLayoutEngine

private struct CoreViewLayoutEngine<Content>: LayoutEngine where Content: CoreViewRepresentable {
    var cache = ViewSizeCache()
    let leaf: CoreViewLeaf<Content>
    let environment: Attribute<EnvironmentValues>
    let context: AnyRuleContext

    init(leaf: CoreViewLeaf<Content>, environment: Attribute<EnvironmentValues>, context: AnyRuleContext) {
        self.leaf = leaf
        self.environment = environment
        self.context = context
    }

    mutating func sizeThatFits(_ proposedSize: _ProposedSize) -> CGSize {
        let leaf = leaf
        let environment = environment
        let ruleContext = context
        return cache.get(proposedSize) {
            var size = CGSize.zero
            Update.syncMain {
                let context = PlatformViewRepresentableContext<Content>(
                    coordinator: leaf.coordinator,
                    preferenceBridge: nil,
                    transaction: .init(),
                    environmentStorage: .lazy(environment, ruleContext)
                )
                let proposal = ProposedViewSize(proposedSize)
                let provider = leaf.host.coreRepresentedViewProvider
                Graph.withoutUpdate {
                    if let fitting = leaf.content.sizeThatFits(proposal, provider: provider, context: context) {
                        size = fitting
                        return
                    }
                    var traits = leaf.host.coreLayoutTraits()
                    leaf.content.overrideLayoutTraits(&traits, for: provider)
                    size = proposedSize
                        .fixingUnspecifiedDimensions(at: traits.idealSize)
                        .clamped(to: traits)
                    leaf.content.overrideSizeThatFits(&size, in: proposal, platformView: provider)
                }
            }
            return size
        }
    }

    func explicitAlignment(_ key: AlignmentKey, at viewSize: ViewSize) -> CGFloat? {
        let isFirst = key == VerticalAlignment.firstTextBaseline.key
        guard isFirst || key == VerticalAlignment.lastTextBaseline.key else {
            return nil
        }
        let offsets = Graph.withoutUpdate {
            leaf.host.coreBaselineOffsets(at: viewSize.value)
        }
        if isFirst {
            return offsets.firstFromTop.isNaN ? 0 : offsets.firstFromTop
        }
        return offsets.lastFromBottom.isNaN ? viewSize.height : viewSize.height - offsets.lastFromBottom
    }
}
#endif
