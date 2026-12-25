//
//  CoreGlue.swift
//  SwiftUICore
//
//  Audited for 6.0.87
//  Status: WIP

public import Foundation
#if canImport(CoreText)
public import CoreText
#endif
@_spiOnly
public import OpenAttributeGraphShims
public import OpenCoreGraphicsShims
import SwiftUI_SPI

// MARK: - CoreGlue

#if !canImport(Darwin)
// Assume SwiftUI and SwiftUICore is staticlly linked on non-Darwin platform.
// The symbol load process (_initializeCoreGlue) is somehow bugy on Linux.
// So we use it directly here on Swift.
@_spi(ForSwiftUIOnly)
@_silgen_name("SwiftUIGlueClass")
public func SwiftUIGlueClass() -> CoreGlue.Type
#endif

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
#if canImport(ObjectiveC)
@objc(SwiftUICoreGlue)
#endif
open class CoreGlue: NSObject {
    #if canImport(Darwin)
    package static var shared: CoreGlue = {
        guard let instance = _initializeCoreGlue() as? CoreGlue else {
            fatalError("Could not cast _initializeCoreGlue result to CoreGlue")
        }
        return instance
    }()
    #else
    package static var shared: CoreGlue = {
        let type = SwiftUIGlueClass()
        let instance = type.init()
        return instance
    }()
    #endif

    open func maxVelocity(_ velocity: CGFloat) {
        _swiftUIBaseClassAbstractMethod()
    }

    open func nextUpdate(nextTime: Time, interval: Double, reason: UInt32?) {
        _swiftUIBaseClassAbstractMethod()
    }

    open func hasTestHost() -> Bool {
        _swiftUIBaseClassAbstractMethod()
    }

    open func isInstantiated(graph: Graph) -> Bool {
        _swiftUIBaseClassAbstractMethod()
    }

    open var defaultImplicitRootType: DefaultImplicitRootTypeResult {
        _swiftUIBaseClassAbstractMethod()
    }

    open var defaultSpacing: CGSize {
        _swiftUIBaseClassAbstractMethod()

    }
    open func makeDefaultLayoutComputer() -> MakeDefaultLayoutComputerResult {
        _swiftUIBaseClassAbstractMethod()
    }

    open func makeDefaultLayoutComputer(graph: Graph) -> MakeDefaultLayoutComputerResult {
        _swiftUIBaseClassAbstractMethod()
    }

    open func startChildGeometries(_ params: StartChildGeometriesParameters) {
        _swiftUIBaseClassAbstractMethod()
    }

    open func endChildGeometries(_ params: EndChildGeometriesParameters) {
        _swiftUIBaseClassAbstractMethod()
    }

    open func makeLayoutView<L>(
        root: _GraphValue<L>,
        inputs: _ViewInputs,
        body: (_Graph, _ViewInputs) -> _ViewListOutputs
    ) -> _ViewOutputs where L: Layout {
        _swiftUIBaseClassAbstractMethod()
    }

    open func addDisplayListTreeValue(outputs: inout _ViewOutputs) {
        _swiftUIBaseClassAbstractMethod()
    }

//    open func updateData(_ data: inout _ViewDebug.Data, value: TreeValue) {
//        _swiftUIBaseClassAbstractMethod()
//    }

    open func makeForEachView<D, ID, C>(view: _GraphValue<ForEach<D, ID, C>>, inputs: _ViewInputs) -> _ViewOutputs? where D: RandomAccessCollection, ID: Hashable, C: View {
        _swiftUIBaseClassAbstractMethod()
    }

    open func makeForEachViewList<D, ID, C>(view: _GraphValue<ForEach<D, ID, C>>, inputs: _ViewListInputs) -> _ViewListOutputs? where D: RandomAccessCollection, ID: Hashable, C: View {
        _swiftUIBaseClassAbstractMethod()
    }

    open func defaultOpenURLAction(env: EnvironmentValues) -> OpenURLAction {
        _swiftUIBaseClassAbstractMethod()
    }

    open func defaultOpenSensitiveURLAction() -> OpenURLAction {
        _swiftUIBaseClassAbstractMethod()
    }

    #if canImport(Darwin)
    override dynamic public init() {
        super.init()
    }
    #else
    override dynamic required public init() {
        super.init()
    }
    #endif
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension CoreGlue {
    public struct DefaultImplicitRootTypeResult {
        package var value: any _VariadicView.AnyImplicitRoot.Type

        package init(_ value: any _VariadicView.AnyImplicitRoot.Type) {
            self.value = value
        }
    }

    public struct MakeDefaultLayoutComputerResult {
        package var value: Attribute<LayoutComputer>
        
        package init(value: Attribute<LayoutComputer>) {
            self.value = value
        }
    }

    public struct StartChildGeometriesParameters {
        package var recorder: LayoutTrace.Recorder

        package var parentSize: ViewSize

        package var origin: CGPoint

        package var attributeID: UInt32

        package init(recorder: LayoutTrace.Recorder, parentSize: ViewSize, origin: CGPoint, attributeID: UInt32) {
            self.recorder = recorder
            self.parentSize = parentSize
            self.origin = origin
            self.attributeID = attributeID
        }
    }

    public struct EndChildGeometriesParameters {
        package var recorder: LayoutTrace.Recorder

        package var geometries: [ViewGeometry]

        package init(recorder: LayoutTrace.Recorder, geometries: [ViewGeometry]) {
            self.recorder = recorder
            self.geometries = geometries
        }
    }
}

@available(*, unavailable)
extension CoreGlue: Sendable {}

@available(*, unavailable)
extension CoreGlue.DefaultImplicitRootTypeResult: Sendable {}

@available(*, unavailable)
extension CoreGlue.MakeDefaultLayoutComputerResult: Sendable {}

@available(*, unavailable)
extension CoreGlue.StartChildGeometriesParameters: Sendable {}

@available(*, unavailable)
extension CoreGlue.EndChildGeometriesParameters: Sendable {}

// MARK: - CoreGlue2

#if !canImport(Darwin)
// Assume SwiftUI and SwiftUICore is staticlly linked on non-Darwin platform.
// The symbol load process (_initializeCoreGlue) is somehow bugy on Linux.
// So we use it directly here on Swift.
@_spi(ForSwiftUIOnly)
@_silgen_name("SwiftUIGlue2Class")
public func SwiftUIGlue2Class() -> CoreGlue2.Type
#endif

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
#if canImport(ObjectiveC)
@objc(SwiftUICoreGlue2)
#endif
open class CoreGlue2: NSObject {
    #if canImport(Darwin)
    package static var shared: CoreGlue2 = {
        guard let instance = _initializeCoreGlue2() as? CoreGlue2 else {
            fatalError("Could not cast _initializeCoreGlue2 result to CoreGlue2")
        }
        return instance
    }()
    #else
    package static var shared: CoreGlue2 = {
        let type = SwiftUIGlue2Class()
        let instance = type.init()
        return instance
    }()
    #endif

    open func initializeTestApp() {
        _swiftUIBaseClassAbstractMethod()
    }

    open func isStatusBarHidden() -> Bool? {
        _swiftUIBaseClassAbstractMethod()
    }

    open func configureDefaultEnvironment(_: inout EnvironmentValues) {
        _swiftUIBaseClassAbstractMethod()
    }

    open func configureEmptyEnvironment(_: inout EnvironmentValues) {
        _swiftUIBaseClassAbstractMethod()
    }

    open func makeRootView(base: AnyView, rootFocusScope: Namespace.ID) -> AnyView {
        _swiftUIBaseClassAbstractMethod()
    }

    open var systemDefaultDynamicTypeSize: DynamicTypeSize {
        _swiftUIBaseClassAbstractMethod()
    }

    open var codableAttachmentCellType: CoreGlue2.CodableAttachmentCellTypeResult {
        _swiftUIBaseClassAbstractMethod()
    }
    
    open func linkURL(_ parameters: LinkURLParameters) -> URL? {
        _swiftUIBaseClassAbstractMethod()
    }
    
    package func linkURL(at point: CGPoint, in size: CGSize, stringDrawing: ResolvedStyledText.StringDrawing) -> URL? {
        linkURL(LinkURLParameters(point: point, size: size, stringDrawing: stringDrawing))
    }

    open func transformingEquivalentAttributes(_ attributedString: AttributedString) -> AttributedString {
        _swiftUIBaseClassAbstractMethod()
    }

    #if canImport(ObjectiveC)
    @objc(makeSummarySymbolHostIsOn:font:foregroundColor:)
    #endif
    open func makeSummarySymbolHost(isOn: Bool, font: CTFont, foregroundColor: CGColor) -> AnyObject {
        _swiftUIBaseClassAbstractMethod()
    }

    #if canImport(Darwin)
    override dynamic public init() {
        super.init()
    }
    #else
    override dynamic required public init() {
        super.init()
    }
    #endif
}

@available(SwiftUI_v6_0, *)
extension CoreGlue2 {
    public struct CodableAttachmentCellTypeResult {
        package var value: (any ProtobufMessage.Type)?

        package init(_ value: (any ProtobufMessage.Type)?) {
            self.value = value
        }
    }

    public struct LinkURLParameters {
        package var point: CGPoint
        package var size: CGSize
        package var stringDrawing: ResolvedStyledText.StringDrawing

        package init(point: CGPoint, size: CGSize, stringDrawing: ResolvedStyledText.StringDrawing) {
            self.point = point
            self.size = size
            self.stringDrawing = stringDrawing
        }
    }
}

@available(*, unavailable)
extension CoreGlue2: Sendable {}

@available(*, unavailable)
extension CoreGlue2.CodableAttachmentCellTypeResult: Sendable {}

@available(*, unavailable)
extension CoreGlue2.LinkURLParameters: Sendable {}
