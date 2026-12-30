//
//  HelpLink.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): the help button of macOS, and the Delete command of a view.

#if os(macOS)
public import AppKit
public import Foundation
public import SwiftUICore

// MARK: - HelpLink

/// A button with a standard appearance that opens app-specific help documentation.
@available(SwiftUI_v5_0, *)
public struct HelpLink: View {
    var action: () -> Void

    public init(action: @escaping () -> Void) {
        self.action = action
    }

    public init(destination: URL) {
        action = { NSWorkspace.shared.open(destination) }
    }

    public init(anchor: NSHelpManager.AnchorName) {
        action = { NSHelpManager.shared.openHelpAnchor(anchor, inBook: nil) }
    }

    public init(anchor: NSHelpManager.AnchorName, book: NSHelpManager.BookName) {
        action = { NSHelpManager.shared.openHelpAnchor(anchor, inBook: book) }
    }

    public var body: some View {
        HelpButtonView(action: action).fixedSize()
    }
}

@available(*, unavailable)
extension HelpLink: Sendable {}

/// The round button with a question mark that opens a page of a help book.
public struct HelpButton: View {
    var anchor: String
    var book: String

    public init(anchor: String, book: String) {
        self.anchor = anchor
        self.book = book
    }

    public var body: some View {
        HelpLink(anchor: anchor, book: book)
    }
}

@available(*, unavailable)
extension HelpButton: Sendable {}

private struct HelpButtonView: NSViewRepresentable {
    var action: () -> Void

    @MainActor
    final class Coordinator: NSObject {
        var action: () -> Void = {}

        @objc func pressed(_ sender: Any?) {
            action()
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSButton {
        let button = NSButton(title: "", target: context.coordinator, action: #selector(Coordinator.pressed))
        button.bezelStyle = .helpButton
        return button
    }

    func updateNSView(_ button: NSButton, context: Context) {
        context.coordinator.action = action
        button.isEnabled = context.environment.isEnabled
    }
}

// MARK: - Delete command

@available(SwiftUI_v1_0, *)
extension View {
    /// Adds an action to perform for the Delete command while this view has the focus.
    nonisolated public func onDeleteCommand(perform action: (() -> Void)?) -> some View {
        onCommand(Selector(("delete:")), perform: action)
    }
}
#endif
