//
//  SystemSettingsSPI.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  Names that System Settings imports: badges, picker content that is disabled,
//  the accessibility role, and private API (fixed sidebar, reselection of a row, navigation path tokens and the
//  performance test cases of Apple's test harness).  The signatures are those of the symbols Apple's program imports;
//  what the private ones do was read from Apple's SwiftUI 26.7.2 (docs/SYSTEM-SETTINGS.md).

#if os(macOS)
import AppKit
#endif
public import Foundation
@_spi(ForSwiftUIOnly)
@_spi(Private)
public import SwiftUICore

// MARK: - Traits that the list and the split view read

struct BadgeTraitKey: _ViewTraitKey {
    static var defaultValue: Text? { nil }
}

/// What a row of a list does when the person clicks it while it is already selected.
struct ReselectionTraitKey: _ViewTraitKey {
    static var defaultValue: (() -> Void)? { nil }
}

/// A sidebar that the person cannot hide.
struct FixedSidebarTraitKey: _ViewTraitKey {
    static var defaultValue: Bool { false }
}

private struct FixedSidebarKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

extension EnvironmentValues {
    var isSidebarFixed: Bool {
        get { self[FixedSidebarKey.self] }
        set { self[FixedSidebarKey.self] = newValue }
    }
}

#if os(macOS)

// MARK: - badge

private struct BadgeModifier: ViewModifier {
    var label: Text?
    @Environment(\.self) private var environment

    func body(content: Content) -> some View {
        let string = label?._resolveText(in: environment)
        content
            .transformPlatformItemList(LayoutPlatformItemListFlags.self) { list in
                list.modify { $0.badge = string }
            }
            ._trait(BadgeTraitKey.self, label)
    }
}

@available(SwiftUI_v3_0, *)
extension View {
    /// A count of zero shows no badge.
    nonisolated public func badge(_ count: Int) -> some View {
        modifier(BadgeModifier(label: count == 0 ? nil : Text(verbatim: count.formatted())))
    }

    nonisolated public func badge(_ label: Text?) -> some View {
        modifier(BadgeModifier(label: label))
    }

    nonisolated public func badge(_ key: LocalizedStringKey?) -> some View {
        modifier(BadgeModifier(label: key.map { Text($0) }))
    }

    @_disfavoredOverload
    nonisolated public func badge<S>(_ label: S?) -> some View where S: StringProtocol {
        modifier(BadgeModifier(label: label.map { Text($0) }))
    }
}

// MARK: - Disabled picker content

@_spi(_)
@available(SwiftUI_v4_0, *)
public struct _DisabledPickerContent<Content>: PrimitivePickerContent, PickerContent where Content: PickerContent {
    public typealias SelectionValue = Content.SelectionValue

    var content: Content
    var disabled: Bool

    public var _identifiedView: some View {
        content._identifiedView.disabled(disabled)
    }
}

@_spi(_)
@available(SwiftUI_v4_0, *)
extension PickerContent {
    nonisolated public func disabled(_ disabled: Bool) -> _DisabledPickerContent<Self> {
        _DisabledPickerContent(content: self, disabled: disabled)
    }
}

// MARK: - Accessibility role

@available(SwiftUI_v2_0, *)
extension ModifiedContent where Modifier == AccessibilityAttachmentModifier {
    nonisolated public func accessibilityRole(_ role: NSAccessibility.Role) -> ModifiedContent<Content, Modifier> {
        update(AccessibilityProperties.RoleKey.self, replacing: role)
    }
}

// MARK: - Fixed sidebar

extension View {
    nonisolated public func fixedSidebar(_ fixed: Bool) -> some View {
        transformEnvironment(\.isSidebarFixed) { $0 = $0 || fixed }
            ._trait(FixedSidebarTraitKey.self, fixed)
    }
}

// MARK: - Reselection

extension View {
    nonisolated public func onReselect(isEnabled: Bool, perform action: (() -> Void)?) -> some View {
        _trait(ReselectionTraitKey.self, isEnabled ? action : nil)
    }
}

// MARK: - PathToken

/// A navigation path in the form in which it is stored.
public enum PathToken: Codable {
    case navigationPath(Data)
    case pathTokens([Data])

    public static func == (lhs: PathToken, rhs: PathToken) -> Bool {
        switch (lhs, rhs) {
        case let (.navigationPath(left), .navigationPath(right)): left == right
        case let (.pathTokens(left), .pathTokens(right)): left == right
        default: false
        }
    }
}

extension PathToken: Equatable {}

// MARK: - Performance test cases

/// A test case that Apple's performance test harness runs in a view that declares it with `onTest`.
public struct PPTTestCase {
    public struct Name: RawRepresentable, Hashable, Sendable {
        public var rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }

        public init(_ name: String) {
            rawValue = name
        }
    }

    public var name: Name
    public var parameters: [AnyHashable: Any]

    init(name: Name, parameters: [AnyHashable: Any]) {
        self.name = name
        self.parameters = parameters
    }

    public enum ScrollMode {
        case oscillate
    }

    public func performScrollTest(_ proxy: ScrollViewProxy, scrollMode: ScrollMode) {
        performScrollTest(proxy)
    }

    public func startTest() {
        NSLog("PPT test %@ started", name.rawValue)
    }

    public func finishTest() {
        NSLog("PPT test %@ finished", name.rawValue)
    }

    public func failTest(reason: String?) {
        NSLog("PPT test %@ failed: %@", name.rawValue, reason ?? "no reason")
    }

    /// Scrolls the scroll views of the proxy to their end and back, then finishes the test.
    public func performScrollTest(_ proxy: ScrollViewProxy) {
        CATransaction.flush()
        startTest()
        let registry = proxy.registry
        let test = self
        DispatchQueue.main.async {
            registry.scrollAll(to: .bottom)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                registry.scrollAll(to: .top)
                test.finishTest()
            }
        }
    }
}

@available(*, unavailable)
extension PPTTestCase: Sendable {}

extension PPTTestCase {
    /// Scrolls as `performScrollTest(_:)` does, then calls `onComplete`.
    public func performScrollTest(_ proxy: ScrollViewProxy, onComplete: ((PPTTestCase) -> Void)?) {
        performScrollTest(proxy)
        let test = self
        // after the scroll to the end and back
        DispatchQueue.main.async {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { onComplete?(test) }
        }
    }

    /// Resizes the key window to a smaller frame and back, then finishes the test.
    public func performResizeTest(onComplete: ((PPTTestCase) -> Void)?) {
        startTest()
        let test = self
        DispatchQueue.main.async {
            let window = NSApp.keyWindow ?? NSApp.mainWindow
            let frame = window?.frame ?? .zero
            var smaller = frame
            smaller.size.width *= 0.75
            smaller.size.height *= 0.75
            window?.setFrame(smaller, display: true)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                window?.setFrame(frame, display: true)
                test.finishTest()
                onComplete?(test)
            }
        }
    }
}

/// The test cases of the views that are on screen.
@MainActor
enum PPTTests {
    static var handlers: [PPTTestCase.Name: (PPTTestCase) -> Void] = [:]

    static func run(_ name: String, options: [AnyHashable: Any]) -> Bool {
        let name = PPTTestCase.Name(name)
        guard let handler = handlers[name] else { return false }
        handler(PPTTestCase(name: name, parameters: options))
        return true
    }
}

extension View {
    nonisolated public func onTest(_ name: PPTTestCase.Name, handler: @escaping (PPTTestCase) -> Void) -> some View {
        onAppear {
            MainActor.assumeIsolated { PPTTests.handlers[name] = handler }
        }
        .onDisappear {
            MainActor.assumeIsolated { PPTTests.handlers[name] = nil }
        }
    }
}

extension NSHostingView {
    /// The harness's entry: runs the test case `name` that a view of the application declares.
    @discardableResult
    public func runTest(_ name: String, options: [AnyHashable: Any]) -> Bool {
        PPTTests.run(name, options: options)
    }
}

#endif
