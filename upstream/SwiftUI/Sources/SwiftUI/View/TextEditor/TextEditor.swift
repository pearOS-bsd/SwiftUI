//
//  TextEditor.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  `TextEditor`: an NSTextView in a scroll view.  Styles are not written.

#if os(macOS)

import AppKit
@_spi(ForSwiftUIOnly)
public import SwiftUICore

@available(SwiftUI_v2_0, *)
public struct TextEditor: View {
    private var text: Binding<String>

    public init(text: Binding<String>) {
        self.text = text
    }

    @MainActor
    public var body: some View {
        TextEditorHost(text: text)
    }
}

@available(*, unavailable)
extension TextEditor: Sendable {}

private struct TextEditorHost: NSViewRepresentable {
    var text: Binding<String>

    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
        var text: Binding<String>?

        func textDidChange(_ notification: Notification) {
            if let view = notification.object as? NSTextView {
                text?.wrappedValue = view.string
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        if let view = scroll.documentView as? NSTextView {
            view.delegate = context.coordinator
            view.allowsUndo = true
            view.isRichText = false
            view.font = .systemFont(ofSize: NSFont.systemFontSize)
        }
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.text = text
        guard let view = scroll.documentView as? NSTextView else { return }
        view.isEditable = context.environment.isEnabled
        let value = text.wrappedValue
        if view.string != value {
            view.string = value
        }
    }
}

#endif
