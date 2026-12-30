//
//  FontBookNames.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  Names that Apple's applications import: file export, list tints, the pinch
//  gesture, split view styles, sidebar commands.

#if os(macOS)

import AppKit
public import Foundation
@_spi(ForSwiftUIOnly)
public import SwiftUICore
public import UniformTypeIdentifiers

// MARK: - Rectangle as a rounded rectangular shape

@available(SwiftUI_v6_0, *)
extension Rectangle: RoundedRectangularShape {
    public func corners(in size: CGSize?) -> RoundedRectangularShapeCorners? {
        RoundedRectangularShapeCorners(radius: 0)
    }
}

// MARK: - FileDocument

@available(SwiftUI_v2_0, *)
public struct FileDocumentReadConfiguration {
    public let contentType: UTType
    public let file: FileWrapper
}

@available(SwiftUI_v2_0, *)
public struct FileDocumentWriteConfiguration {
    public let contentType: UTType
    public let existingFile: FileWrapper?
}

@available(SwiftUI_v2_0, *)
public protocol FileDocument: Sendable {
    static var readableContentTypes: [UTType] { get }
    static var writableContentTypes: [UTType] { get }

    typealias ReadConfiguration = FileDocumentReadConfiguration

    init(configuration: ReadConfiguration) throws

    typealias WriteConfiguration = FileDocumentWriteConfiguration

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper
}

@available(SwiftUI_v2_0, *)
extension FileDocument {
    public static var writableContentTypes: [UTType] {
        readableContentTypes
    }
}

private struct FileExporterModifier<Document: FileDocument>: ViewModifier {
    @Binding var isPresented: Bool
    var document: Document?
    var contentType: UTType
    var defaultFilename: String?
    var onCompletion: (Result<URL, any Error>) -> Void

    func body(content: Content) -> some View {
        content.onChange(of: isPresented, initial: true) { _, presented in
            if presented {
                MainActor.assumeIsolated { run() }
            }
        }
    }

    @MainActor
    private func run() {
        guard let document else {
            isPresented = false
            return
        }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [contentType]
        if let defaultFilename {
            panel.prompt = "Export"
            panel.nameFieldStringValue = defaultFilename
        }
        let done: (NSApplication.ModalResponse) -> Void = { response in
            isPresented = false
            guard response == .OK, let url = panel.url else { return }
            do {
                let wrapper = try document.fileWrapper(
                    configuration: .init(contentType: contentType, existingFile: nil)
                )
                try wrapper.write(to: url, options: .atomic, originalContentsURL: nil)
                onCompletion(.success(url))
            } catch {
                onCompletion(.failure(error))
            }
        }
        if let window = NSApp.keyWindow {
            panel.beginSheetModal(for: window, completionHandler: done)
        } else {
            panel.begin(completionHandler: done)
        }
    }
}

@available(SwiftUI_v2_0, *)
extension View {
    nonisolated public func fileExporter<D>(
        isPresented: Binding<Bool>,
        document: D?,
        contentType: UTType,
        defaultFilename: String? = nil,
        onCompletion: @escaping (Result<URL, any Error>) -> Void
    ) -> some View where D: FileDocument {
        modifier(FileExporterModifier(
            isPresented: isPresented, document: document, contentType: contentType,
            defaultFilename: defaultFilename, onCompletion: onCompletion
        ))
    }
}

// MARK: - ScrollViewProxy.scrollTo(rect:)

extension ScrollViewProxy {
    /// Makes `rect` of the content visible in the scroll views of the reader.
    public func scrollTo(rect: CGRect, anchor: UnitPoint? = nil) {
        registry.scroll(toRect: rect, anchor: anchor)
    }
}

// MARK: - PrintingHostingView

/// The hosting view that a program prints.
public class PrintingHostingView<Content>: NSHostingView<Content> where Content: View {
    public required init(rootView: Content) {
        super.init(rootView: rootView)
        frame.size = fittingSize
    }

    @available(*, unavailable)
    public required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

// MARK: - MagnificationGesture

/// The pinch of a trackpad; its value is how much the pinch has scaled so far, 1 being none.
@available(SwiftUI_v1_0, *)
public struct MagnificationGesture: Gesture {
    public var minimumScaleDelta: CGFloat

    public init(minimumScaleDelta: CGFloat = 0.01) {
        self.minimumScaleDelta = minimumScaleDelta
    }

    public typealias Value = CGFloat

    public var body: some Gesture<CGFloat> {
        let minimum = minimumScaleDelta
        return EventListener<MagnifyEvent>().mapPhase { phase -> GesturePhase<CGFloat> in
            func scale(_ event: MagnifyEvent) -> CGFloat {
                event.initialScale + event.scaleDelta
            }
            switch phase {
            case let .possible(event):
                return .possible(event.map(scale))
            case let .active(event):
                let value = scale(event)
                return abs(value - 1) < minimum ? .possible(value) : .active(value)
            case let .ended(event):
                let value = scale(event)
                return abs(value - 1) < minimum ? .failed : .ended(value)
            case .failed:
                return .failed
            }
        }
    }
}

@available(*, unavailable)
extension MagnificationGesture: Sendable {}

// MARK: - SymbolVariableValueMode environment

private struct SymbolVariableValueModeKey: EnvironmentKey {
    static var defaultValue: SymbolVariableValueMode? { nil }
}

@available(SwiftUI_v6_0, *)
extension EnvironmentValues {
    public var symbolVariableValueMode: SymbolVariableValueMode? {
        get { self[SymbolVariableValueModeKey.self] }
        set { self[SymbolVariableValueModeKey.self] = newValue }
    }
}

@available(SwiftUI_v6_0, *)
extension View {
    @_alwaysEmitIntoClient
    nonisolated public func symbolVariableValueMode(_ mode: SymbolVariableValueMode?) -> some View {
        environment(\.symbolVariableValueMode, mode)
    }
}

// MARK: - NavigationSplitViewStyle

@available(SwiftUI_v4_0, *)
public struct NavigationSplitViewStyleConfiguration {}

@available(*, unavailable)
extension NavigationSplitViewStyleConfiguration: Sendable {}

/// Ours draws a split view one way, so a style changes nothing yet.
@available(SwiftUI_v4_0, *)
@MainActor @preconcurrency
public protocol NavigationSplitViewStyle {
    associatedtype Body: View

    @ViewBuilder
    func makeBody(configuration: Configuration) -> Body

    typealias Configuration = NavigationSplitViewStyleConfiguration
}

@available(SwiftUI_v4_0, *)
public struct AutomaticNavigationSplitViewStyle: NavigationSplitViewStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        EmptyView()
    }
}

@available(SwiftUI_v4_0, *)
extension NavigationSplitViewStyle where Self == AutomaticNavigationSplitViewStyle {
    @MainActor @preconcurrency
    public static var automatic: AutomaticNavigationSplitViewStyle {
        AutomaticNavigationSplitViewStyle()
    }
}

@available(SwiftUI_v4_0, *)
public struct BalancedNavigationSplitViewStyle: NavigationSplitViewStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        EmptyView()
    }
}

@available(SwiftUI_v4_0, *)
extension NavigationSplitViewStyle where Self == BalancedNavigationSplitViewStyle {
    @MainActor @preconcurrency
    public static var balanced: BalancedNavigationSplitViewStyle {
        BalancedNavigationSplitViewStyle()
    }
}

@available(SwiftUI_v4_0, *)
public struct ProminentDetailNavigationSplitViewStyle: NavigationSplitViewStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        EmptyView()
    }
}

@available(SwiftUI_v4_0, *)
public struct BalancedNavigationSplitViewStyle: NavigationSplitViewStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        EmptyView()
    }
}

@available(SwiftUI_v4_0, *)
extension NavigationSplitViewStyle where Self == BalancedNavigationSplitViewStyle {
    @MainActor @preconcurrency
    public static var balanced: BalancedNavigationSplitViewStyle {
        BalancedNavigationSplitViewStyle()
    }
}

@available(SwiftUI_v4_0, *)
extension NavigationSplitViewStyle where Self == ProminentDetailNavigationSplitViewStyle {
    @MainActor @preconcurrency
    public static var prominentDetail: ProminentDetailNavigationSplitViewStyle {
        ProminentDetailNavigationSplitViewStyle()
    }
}

@available(SwiftUI_v4_0, *)
extension View {
    nonisolated public func navigationSplitViewStyle<S>(_ style: S) -> some View where S: NavigationSplitViewStyle {
        self
    }
}

// MARK: - SidebarCommands

@available(SwiftUI_v2_0, *)
public struct SidebarCommands: Commands {
    public init() {}

    public var body: some Commands {
        CommandGroup(before: .sidebar) {
            Button(SidebarToggle.title) {
                SidebarToggle.perform()
            }
            .keyboardShortcut("s", modifiers: [.command, .control])
        }
    }
}

// MARK: - Forms, inspector, control sizing

extension View {
    /// The space around the content of a form.
    nonisolated public func formInsets(_ edges: Edge.Set, _ length: CGFloat) -> some View {
        padding(edges, length)
    }
}

@available(SwiftUI_v5_0, *)
extension View {
    nonisolated public func inspectorColumnWidth(min: CGFloat? = nil, ideal: CGFloat, max: CGFloat? = nil) -> some View {
        preference(key: InspectorWidthKey.self, value: ideal)
    }

    nonisolated public func inspectorColumnWidth(_ width: CGFloat) -> some View {
        preference(key: InspectorWidthKey.self, value: width)
    }
}

struct InspectorWidthKey: PreferenceKey {
    static var defaultValue: CGFloat? { nil }

    static func reduce(value: inout CGFloat?, nextValue: () -> CGFloat?) {
        value = value ?? nextValue()
    }
}

/// Whether a control keeps its ideal size or fills what it is given.  Ours keeps its ideal size.
public struct ControlSizingBehavior_v0: Sendable {
    var fills: Bool

    public static let fixed = ControlSizingBehavior_v0(fills: false)
    public static let flexible = ControlSizingBehavior_v0(fills: true)
}

extension View {
    nonisolated public func _controlSizingBehavior(_ behavior: ControlSizingBehavior_v0) -> some View {
        self
    }
}

#endif
