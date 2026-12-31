//
//  CacheFrameworkNames.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  Names that frameworks of the shared cache (GameStoreKit, _JetEngine_SwiftUI,
//  AccountsUISettings, ContactsUI, ContactsUICore) and the frameworks inside Freeform, iPhone Mirroring and Shortcuts
//  use.  Where a modifier only links, its comment says so: the program loads and the view is drawn without it.

#if os(macOS)
import AppKit
public import CoreGraphics
public import Foundation
public import SwiftUICore
public import UniformTypeIdentifiers

// MARK: - Values

@available(SwiftUI_v3_0, *)
extension ButtonRole {
    public static var confirm: ButtonRole { ButtonRole(rawValue: 1 << 4) }
}

@available(SwiftUI_v4_0, *)
public struct ToolbarRole: Sendable {
    var name: String

    public static var automatic: ToolbarRole { .init(name: "automatic") }
    public static var navigationStack: ToolbarRole { .init(name: "navigationStack") }
    public static var browser: ToolbarRole { .init(name: "browser") }
    public static var editor: ToolbarRole { .init(name: "editor") }
}

@available(SwiftUI_v5_0, *)
public struct DialogSeverity: Equatable, Sendable {
    var level: Int

    public static var automatic: DialogSeverity { .init(level: 0) }
    public static var informational: DialogSeverity { .init(level: 1) }
    public static var standard: DialogSeverity { .init(level: 2) }
    public static var critical: DialogSeverity { .init(level: 3) }
}

public struct SheetBehavior: Sendable {
    var name: String

    public static var automatic: SheetBehavior { .init(name: "automatic") }
    public static var sheet: SheetBehavior { .init(name: "sheet") }
}

@available(SwiftUI_v5_0, *)
public struct SearchPresentationToolbarBehavior: Sendable {
    var hides: Bool?

    public static var automatic: SearchPresentationToolbarBehavior { .init(hides: nil) }
    public static var avoidHidingContent: SearchPresentationToolbarBehavior { .init(hides: false) }
}

@available(SwiftUI_v6_0, *)
public struct PresentationAppQuitBehavior: Sendable {
    var allows: Bool?

    public static var automatic: PresentationAppQuitBehavior { .init(allows: nil) }
    public static var allow: PresentationAppQuitBehavior { .init(allows: true) }
    public static var block: PresentationAppQuitBehavior { .init(allows: false) }
}

@available(SwiftUI_v2_0, *)
extension SearchFieldPlacement {
    public static var never: SearchFieldPlacement { .init(role: .automatic) }
}

extension BarMagicPocketStyle {
    public static var floating: BarMagicPocketStyle { .init() }
}

@available(SwiftUI_v5_0, *)
public struct ContainerBackgroundPlacement: Sendable, Hashable {
    var name: String

    public static var window: ContainerBackgroundPlacement { .init(name: "window") }
}

@available(SwiftUI_v6_0, *)
public struct WindowContentShapeSizingBehavior: Sendable {
    var size: CGSize?
    var anchor: UnitPoint = .center

    public static var none: WindowContentShapeSizingBehavior { .init() }

    public static func rect(size: CGSize, anchor: UnitPoint) -> WindowContentShapeSizingBehavior {
        .init(size: size, anchor: anchor)
    }
}

@available(SwiftUI_v6_0, *)
public struct SceneLaunchBehavior: Sendable {
    var presents: Bool?

    public static var automatic: SceneLaunchBehavior { .init(presents: nil) }
    public static var presented: SceneLaunchBehavior { .init(presents: true) }
    public static var suppressed: SceneLaunchBehavior { .init(presents: false) }
}

@available(SwiftUI_v6_0, *)
extension Scene {
    /// `.suppressed` is a scene that is hidden at launch.
    nonisolated public func defaultLaunchBehavior(_ behavior: SceneLaunchBehavior) -> some Scene {
        defaultVisibility(behavior.presents.map { $0 ? .visible : .hidden } ?? .automatic)
    }

    /// Links only.
    nonisolated public func windowInsets(_ insets: EdgeInsets) -> some Scene {
        self
    }
}

// MARK: - Windows

@available(SwiftUI_v5_0, *)
public struct DismissWindowAction {
    public func callAsFunction() {
        MainActor.assumeIsolated {
            NSApplication.shared.keyWindow?.performClose(nil)
        }
    }

    public func callAsFunction(id: String) {
        MainActor.assumeIsolated {
            (NSApplication.shared.delegate as? AppDelegate)?.dismissWindow(id: id)
        }
    }
}

@available(SwiftUI_v5_0, *)
extension DismissWindowAction: Sendable {}

@available(SwiftUI_v5_0, *)
extension EnvironmentValues {
    public var dismissWindow: DismissWindowAction { DismissWindowAction() }
}

/// A drag that moves the window.
@available(SwiftUI_v6_0, *)
public struct WindowDragGesture: Gesture {
    public init() {}

    public var body: some Gesture {
        DragGesture(minimumDistance: 1).onChanged { _ in
            MainActor.assumeIsolated {
                guard let event = NSApplication.shared.currentEvent, event.type == .leftMouseDragged else { return }
                event.window?.performDrag(with: event)
            }
        }
    }
}

private struct WindowResizeSetter: NSViewRepresentable {
    var resizable: Bool?

    final class Probe: NSView {
        var resizable: Bool?

        override func viewDidMoveToWindow() {
            apply()
        }

        func apply() {
            guard let window, let resizable else { return }
            if resizable {
                window.styleMask.insert(.resizable)
            } else {
                window.styleMask.remove(.resizable)
            }
        }
    }

    func makeNSView(context: Context) -> Probe { Probe() }

    func updateNSView(_ view: Probe, context: Context) {
        view.resizable = resizable
        view.apply()
    }
}

@available(SwiftUI_v6_0, *)
extension View {
    public func windowResizeBehavior(_ behavior: WindowInteractionBehavior) -> some View {
        background(WindowResizeSetter(
            resizable: behavior.role == .automatic ? nil : behavior.role == .enabled
        ))
    }

    /// Links only.
    public func windowContentShape<S>(_ shape: S, sizingBehavior: WindowContentShapeSizingBehavior) -> some View
    where S: Shape {
        self
    }
}

@available(SwiftUI_v5_0, *)
extension EnvironmentValues {
    /// There is no window sharing indicator on pearOS.
    public var isWindowSharingIndicatorVisible: Bool { false }
}

private struct NavigationIndicatorVisibilityKey: EnvironmentKey {
    static var defaultValue: Visibility { .automatic }
}

extension EnvironmentValues {
    public var navigationIndicatorVisibility: Visibility {
        get { self[NavigationIndicatorVisibilityKey.self] }
        set { self[NavigationIndicatorVisibilityKey.self] = newValue }
    }

    public var effectiveForegroundColor: Color? {
        foregroundColor
    }
}

// MARK: - Accessibility

@available(SwiftUI_v2_0, *)
extension View {
    nonisolated public func accessibilityLabel<S>(
        _ label: S,
        isEnabled: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> where S: StringProtocol {
        accessibility().accessibilityLabel(Text(label), isEnabled: isEnabled)
    }

    nonisolated public func accessibilityHint(
        _ hint: Text,
        isEnabled: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility().update(AccessibilityProperties.HintsKey.self, replacing: [hint], isEnabled: isEnabled)
    }

    nonisolated public func accessibilityInputLabels(
        _ inputLabels: [Text]
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        let result = accessibility()
        result.modifier.storage.value.properties.inputLabels = inputLabels
        return result
    }

    /// Links only.
    nonisolated public func accessibilityActivationPoint(
        _ activationPoint: CGPoint
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility()
    }

    /// Links only.
    nonisolated public func accessibilityRespondsToUserInteraction(
        _ respondsToUserInteraction: Bool = true
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility()
    }

    /// Links only.
    nonisolated public func accessibilityAutoInteractable(
        _ value: Bool
    ) -> ModifiedContent<Self, AccessibilityAttachmentModifier> {
        accessibility()
    }
}

@available(SwiftUI_v2_0, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    /// Links only.
    nonisolated public func automationHidden(_ hidden: Bool, isEnabled: Bool) -> ModifiedContent<Content, Modifier> {
        self
    }
}

// MARK: - Modifiers that act

private struct FileImporter: ViewModifier {
    @Binding var isPresented: Bool
    var types: [UTType]
    var completion: (Result<URL, any Error>) -> Void

    private func open() {
        guard isPresented else { return }
        MainActor.assumeIsolated {
            let panel = NSOpenPanel()
            panel.allowedContentTypes = types
            panel.canChooseDirectories = types.contains(.folder) || types.contains(.directory)
            panel.begin { response in
                isPresented = false
                if response == .OK, let url = panel.url {
                    completion(.success(url))
                }
            }
        }
    }

    func body(content: Content) -> some View {
        content
            .onAppear { DispatchQueue.main.async { open() } }
            .onChange(of: isPresented) { open() }
    }
}

@available(SwiftUI_v2_0, *)
extension View {
    public func fileImporter(
        isPresented: Binding<Bool>,
        allowedContentTypes: [UTType],
        onCompletion: @escaping (Result<URL, any Error>) -> Void
    ) -> some View {
        modifier(FileImporter(isPresented: isPresented, types: allowedContentTypes, completion: onCompletion))
    }

    /// Space inside a scroll view around its content.
    public func scrollContentPadding(_ edges: Edge.Set, _ length: CGFloat) -> some View {
        transformEnvironment(\.scrollContentMargins) { insets in
            if edges.contains(.top) { insets.top = length }
            if edges.contains(.bottom) { insets.bottom = length }
            if edges.contains(.leading) { insets.leading = length }
            if edges.contains(.trailing) { insets.trailing = length }
        }
    }

    /// The edges that are not named keep no inset (Apple's keep the list's own).
    public func listRowInsets(_ edges: Edge.Set, _ length: CGFloat?) -> some View {
        listRowInsets(length.map { length in
            EdgeInsets(
                top: edges.contains(.top) ? length : 0,
                leading: edges.contains(.leading) ? length : 0,
                bottom: edges.contains(.bottom) ? length : 0,
                trailing: edges.contains(.trailing) ? length : 0
            )
        })
    }

    public func presentationBackground<S>(_ style: S) -> some View where S: ShapeStyle {
        background(style)
    }

    public func containerBackground<V>(
        for container: ContainerBackgroundPlacement,
        alignment: Alignment = .center,
        @ViewBuilder content: () -> V
    ) -> some View where V: View {
        background(alignment: alignment, content: content)
    }
}

// MARK: - Modifiers that only link

@available(SwiftUI_v2_0, *)
extension View {
    public func toolbarRole(_ role: ToolbarRole) -> some View { self }

    public func dialogIcon(_ icon: Image?) -> some View { self }

    public func dialogSeverity(_ severity: DialogSeverity) -> some View { self }

    public func dismissalConfirmationDialog<S, A, M>(
        _ title: S,
        shouldPresent: Bool,
        @ViewBuilder actions: () -> A,
        @ViewBuilder message: () -> M
    ) -> some View where S: StringProtocol, A: View, M: View {
        self
    }

    public func sheetBehavior(_ behavior: SheetBehavior) -> some View { self }

    public func searchPresentationToolbarBehavior(_ behavior: SearchPresentationToolbarBehavior) -> some View { self }

    public func presentationAppQuitBehavior(_ behavior: PresentationAppQuitBehavior) -> some View { self }

    public func presentationPreventsAppTermination(_ prevents: Bool?) -> some View { self }

    public func navigationBarBackButtonHidden(_ hidesBackButton: Bool = true) -> some View { self }

    public func navigationStackHistoryUTType(_ type: String) -> some View { self }

    public func scrollEdgeEffectHidden(_ hidden: Bool = true, for edges: Edge.Set = .all) -> some View { self }

    public func _focusSection() -> some View { self }

    public func formAccessory<A>(@ViewBuilder accessories: () -> A) -> some View where A: View { self }

    public func formAccessoryVisibility(_ visibility: Visibility) -> some View { self }

    public func formRowInsets(_ insets: EdgeInsets?) -> some View { self }
}

@available(SwiftUI_v2_0, *)
extension ToolbarContent {
    /// Links only.
    public func sharedBackgroundVisibility(_ visibility: Visibility) -> some ToolbarContent { self }

    /// Links only.
    public func platterHidden(_ hidden: Bool) -> some ToolbarContent { self }
}
#endif
