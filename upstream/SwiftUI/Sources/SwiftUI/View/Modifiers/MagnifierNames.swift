//
//  MagnifierNames.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  Names that MagnifierSupport uses: a document group of reference documents,
//  focused objects, the toolbar spacer and a few small modifiers.

#if os(macOS)

public import Combine
public import Foundation
import OpenAttributeGraphShims
@_spi(ForSwiftUIOnly) @_spi(Private)
public import SwiftUICore
public import UniformTypeIdentifiers

// MARK: - Documents held by reference

@available(SwiftUI_v2_0, *)
@preconcurrency
public protocol ReferenceFileDocument: ObservableObject, Sendable {
    associatedtype Snapshot

    static var readableContentTypes: [UTType] { get }
    static var writableContentTypes: [UTType] { get }

    typealias ReadConfiguration = FileDocumentReadConfiguration

    init(configuration: ReadConfiguration) throws

    func snapshot(contentType: UTType) throws -> Snapshot

    typealias WriteConfiguration = FileDocumentWriteConfiguration

    func fileWrapper(snapshot: Snapshot, configuration: WriteConfiguration) throws -> FileWrapper
}

@available(SwiftUI_v2_0, *)
extension ReferenceFileDocument {
    public static var writableContentTypes: [UTType] {
        readableContentTypes
    }
}

@available(SwiftUI_v2_0, *)
@MainActor
@preconcurrency
public struct ReferenceFileDocumentConfiguration<Document> where Document: ReferenceFileDocument {
    @ObservedObject public var document: Document
    public var fileURL: URL?
    public var isEditable: Bool
}

@available(*, unavailable)
extension ReferenceFileDocumentConfiguration: Sendable {}

/// The document of one window, made when the window first shows.
private final class DocumentHolder<Document> {
    private var made: Document?

    func document(_ make: () -> Document) -> Document {
        if let made {
            return made
        }
        let document = make()
        made = document
        return document
    }
}

private struct DocumentEditor<Document, Content>: View where Content: View {
    let make: () -> Document
    let editor: (Document) -> Content
    @State private var holder = DocumentHolder<Document>()

    var body: some View {
        editor(holder.document(make))
    }
}

/// A scene of document windows.  A window opens with a new document; opening and saving files is not done yet.
@available(SwiftUI_v2_0, *)
public struct DocumentGroup<Document, Content>: Scene where Content: View {
    private let make: () -> Document
    private let editor: (Document) -> Content

    public var body: some Scene {
        WindowGroup {
            DocumentEditor(make: make, editor: editor)
        }
    }
}

@available(*, unavailable)
extension DocumentGroup: Sendable {}

@available(SwiftUI_v2_0, *)
extension DocumentGroup where Document: ReferenceFileDocument {
    nonisolated public init(
        newDocument: @escaping () -> Document,
        @ViewBuilder editor: @escaping (ReferenceFileDocumentConfiguration<Document>) -> Content
    ) {
        make = newDocument
        self.editor = { document in
            MainActor.assumeIsolated {
                editor(ReferenceFileDocumentConfiguration(document: document, fileURL: nil, isEditable: true))
            }
        }
    }
}

// MARK: - Focused objects

private struct FocusedObjectKey<ObjectType: AnyObject>: FocusedValueKey {
    typealias Value = ObjectType
}

private struct FocusedObjectID<ObjectType: AnyObject>: Hashable {}

extension FocusedValues {
    fileprivate subscript<ObjectType: AnyObject>(object _: FocusedObjectID<ObjectType>) -> ObjectType? {
        get { self[FocusedObjectKey<ObjectType>.self] }
        set { self[FocusedObjectKey<ObjectType>.self] = newValue }
    }
}

@available(SwiftUI_v4_0, *)
extension ObservableObject {
    @usableFromInline
    static var focusedValueKey: WritableKeyPath<FocusedValues, Self?> {
        \FocusedValues.[object: FocusedObjectID<Self>()]
    }
}

/// The observable object of the focused view or scene.  It follows focus; the object's own changes do not redraw.
@available(SwiftUI_v4_0, *)
@frozen
@propertyWrapper
@preconcurrency
@MainActor
public struct FocusedObject<ObjectType>: DynamicProperty where ObjectType: ObservableObject {
    @preconcurrency
    @MainActor
    @dynamicMemberLookup
    @frozen
    public struct Wrapper {
        @MainActor
        internal let root: ObjectType

        @MainActor
        public subscript<T>(dynamicMember keyPath: ReferenceWritableKeyPath<ObjectType, T>) -> Binding<T> {
            let root = root
            return Binding(get: { root[keyPath: keyPath] }, set: { root[keyPath: keyPath] = $0 })
        }
    }

    @usableFromInline
    internal var _store: ObjectType?

    @usableFromInline
    internal var _seed: Int = 0

    @inlinable
    public var wrappedValue: ObjectType? {
        get { _store }
    }

    public var projectedValue: FocusedObject<ObjectType>.Wrapper? {
        _store.map(Wrapper.init(root:))
    }

    public init() {
        _store = nil
    }

    nonisolated public static func _makeProperty<V>(
        in buffer: inout _DynamicPropertyBuffer,
        container: _GraphValue<V>,
        fieldOffset: Int,
        inputs: inout _GraphInputs
    ) {
        let box = FocusedObjectBox<ObjectType>(focusedValues: inputs[FocusedValuesInputKey.self])
        buffer.append(box, fieldOffset: fieldOffset)
    }
}

@available(*, unavailable)
extension FocusedObject.Wrapper: Sendable {}

@available(*, unavailable)
extension FocusedObject: Sendable {}

private struct FocusedObjectBox<ObjectType: ObservableObject>: DynamicPropertyBox {
    @OptionalAttribute var focusedValues: FocusedValues?
    var object: ObjectType?
    var seed: Int = 0

    typealias Property = FocusedObject<ObjectType>

    mutating func update(property: inout Property, phase _: ViewPhase) -> Bool {
        let values = $focusedValues?.changedValue()
        var changed = false
        if let values, values.changed {
            let found = values.value[object: FocusedObjectID<ObjectType>()]
            if found !== object {
                object = found
                seed += 1
                changed = true
            }
        }
        MainActor.assumeIsolated {
            property._store = object
            property._seed = seed
        }
        return changed
    }
}

@available(SwiftUI_v4_0, *)
extension View {
    @inlinable
    nonisolated public func focusedObject<T>(_ object: T) -> some View where T: ObservableObject {
        focusedValue(T.focusedValueKey, object)
    }

    @inlinable
    nonisolated public func focusedObject<T>(_ object: T?) -> some View where T: ObservableObject {
        focusedValue(T.focusedValueKey, object)
    }

    @inlinable
    nonisolated public func focusedSceneObject<T>(_ object: T) -> some View where T: ObservableObject {
        focusedSceneValue(T.focusedValueKey, object)
    }

    @inlinable
    nonisolated public func focusedSceneObject<T>(_ object: T?) -> some View where T: ObservableObject {
        focusedSceneValue(T.focusedValueKey, object)
    }
}

// MARK: - Toolbar spacer

@available(SwiftUI_v6_0, *)
public struct SpacerSizing: Sendable {
    let isFlexible: Bool

    public static let flexible = SpacerSizing(isFlexible: true)
    public static let fixed = SpacerSizing(isFlexible: false)
}

/// Room between toolbar items.  The window's toolbar spaces its items itself, so this adds nothing.
@available(SwiftUI_v6_0, *)
public struct ToolbarSpacer: ToolbarContent, CustomizableToolbarContent {
    let sizing: SpacerSizing
    let placement: ToolbarItemPlacement

    public init(_ sizing: SpacerSizing = .flexible, placement: ToolbarItemPlacement = .automatic) {
        self.sizing = sizing
        self.placement = placement
    }

    public var body: Never {
        return _swiftUIUnreachableCode()
    }

    nonisolated public static func _makeToolbar(
        content: _GraphValue<ToolbarSpacer>,
        inputs: _ToolbarInputs
    ) -> _ToolbarOutputs {
        _ToolbarOutputs(preferences: .init(), nextImplicitID: inputs.implicitID)
    }

    nonisolated public static func _makeContent(
        content: _GraphValue<ToolbarSpacer>,
        inputs: _GraphInputs,
        resolved: inout _ToolbarItemList
    ) {}
}

@available(*, unavailable)
extension ToolbarSpacer: Sendable {}

// MARK: - Small modifiers

@available(SwiftUI_v3_0, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    nonisolated public func accessibilityCustomAttribute(
        _ name: String, value: Double
    ) -> ModifiedContent<Content, Modifier> {
        accessibilityCustomAttribute(name, value: NSNumber(value: value))
    }
}

@available(SwiftUI_v3_0, *)
extension View {
    nonisolated public func accessibilityCustomAttribute(
        _ name: String, value: Double
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().accessibilityCustomAttribute(name, value: value)
    }
}

@available(SwiftUI_v3_0, *)
extension Material {
    public static var _experimentalGlass: Material {
        .ultraThin
    }
}

#endif
