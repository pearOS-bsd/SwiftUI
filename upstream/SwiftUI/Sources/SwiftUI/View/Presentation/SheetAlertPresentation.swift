//
//  SheetAlertPresentation.swift
//  SwiftUI
//
//  pearOS: View.sheet and View.alert for macOS.  Apple presents both as window sheets (the alert is an NSAlert);
//  so do these.  Presentation options (detents, dismissal policy) are not written.

#if os(macOS)

import AppKit
@_spi(ForSwiftUIOnly)
@_spi(Private)
public import SwiftUICore

// MARK: - View + sheet

@available(SwiftUI_v1_0, *)
extension View {
    nonisolated public func sheet<Item, Content>(
        item: Binding<Item?>,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View where Item: Identifiable, Content: View {
        let isPresented = Binding<Bool>(
            get: { item.wrappedValue != nil },
            set: { if !$0 { item.wrappedValue = nil } }
        )
        return modifier(SheetModifier(
            isPresented: isPresented,
            identity: item.wrappedValue.map { AnyHashable($0.id) },
            onDismiss: onDismiss,
            sheetContent: { item.wrappedValue.map(content) }
        ))
    }

    nonisolated public func sheet<Content>(
        isPresented: Binding<Bool>,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View where Content: View {
        modifier(SheetModifier(
            isPresented: isPresented,
            identity: nil,
            onDismiss: onDismiss,
            sheetContent: { Optional(content()) }
        ))
    }
}

private struct SheetModifier<SheetContent: View>: ViewModifier {
    @Binding var isPresented: Bool
    var identity: AnyHashable?
    var onDismiss: (() -> Void)?
    var sheetContent: () -> SheetContent?

    func body(content: Content) -> some View {
        content.background(SheetHost(
            isPresented: $isPresented,
            identity: identity,
            onDismiss: onDismiss,
            sheetContent: sheetContent
        ))
    }
}

private struct SheetRoot<Content: View>: View {
    var content: Content?
    var isPresented: Binding<Bool>
    var environment: EnvironmentValues

    var body: some View {
        // the outer write is applied first: the parent's whole environment, then dismiss for this sheet
        content
            .environment(\.presentationMode, Binding(
                get: { PresentationMode(isPresented: true) },
                set: { if !$0.isPresented { isPresented.wrappedValue = false } }
            ))
            .environment(\.self, environment)
            .transformEnvironment(\.self) { $0.setSheetPresented() }
    }
}

private struct SheetHost<SheetContent: View>: NSViewRepresentable {
    var isPresented: Binding<Bool>
    var identity: AnyHashable?
    var onDismiss: (() -> Void)?
    var sheetContent: () -> SheetContent?

    @MainActor
    final class Coordinator {
        var sheet: NSWindow?
        var controller: NSHostingController<SheetRoot<SheetContent>>?
        var identity: AnyHashable?
        var onDismiss: (() -> Void)?

        func close() {
            guard let sheet else { return }
            self.sheet = nil
            controller = nil
            sheet.sheetParent?.endSheet(sheet)
            sheet.orderOut(nil)
            onDismiss?()
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ view: NSView, context: Context) {
        let coordinator = context.coordinator
        coordinator.onDismiss = onDismiss
        let environment = context.environment
        let presented = isPresented.wrappedValue
        // AppKit must not start or end a sheet in the middle of a view update
        DispatchQueue.main.async {
            guard presented else {
                coordinator.close()
                return
            }
            // another item: close this sheet and open one for the new item
            if coordinator.sheet != nil, coordinator.identity != identity {
                coordinator.close()
            }
            let root = SheetRoot(content: sheetContent(), isPresented: isPresented, environment: environment)
            if let controller = coordinator.controller {
                controller.rootView = root
                return
            }
            guard let parent = view.window else { return }
            let controller = NSHostingController(rootView: root)
            let sheet = NSWindow(contentViewController: controller)
            sheet.styleMask = [.titled, .docModalWindow]
            sheet.setContentSize(controller.view.fittingSize)
            coordinator.controller = controller
            coordinator.sheet = sheet
            coordinator.identity = identity
            parent.beginSheet(sheet)
        }
    }

    static func dismantleNSView(_ view: NSView, coordinator: Coordinator) {
        coordinator.close()
    }
}

// MARK: - View + alert

@available(SwiftUI_v3_0, *)
extension View {
    nonisolated public func alert<A>(
        _ titleKey: LocalizedStringKey,
        isPresented: Binding<Bool>,
        @ViewBuilder actions: () -> A
    ) -> some View where A: View {
        modifier(AlertModifier(title: Text(titleKey), isPresented: isPresented, actions: actions(), message: EmptyView()))
    }

    @_disfavoredOverload
    nonisolated public func alert<S, A>(
        _ title: S,
        isPresented: Binding<Bool>,
        @ViewBuilder actions: () -> A
    ) -> some View where S: StringProtocol, A: View {
        modifier(AlertModifier(title: Text(title), isPresented: isPresented, actions: actions(), message: EmptyView()))
    }

    nonisolated public func alert<A>(
        _ title: Text,
        isPresented: Binding<Bool>,
        @ViewBuilder actions: () -> A
    ) -> some View where A: View {
        modifier(AlertModifier(title: title, isPresented: isPresented, actions: actions(), message: EmptyView()))
    }

    nonisolated public func alert<A, M>(
        _ titleKey: LocalizedStringKey,
        isPresented: Binding<Bool>,
        @ViewBuilder actions: () -> A,
        @ViewBuilder message: () -> M
    ) -> some View where A: View, M: View {
        modifier(AlertModifier(title: Text(titleKey), isPresented: isPresented, actions: actions(), message: message()))
    }

    @_disfavoredOverload
    nonisolated public func alert<S, A, M>(
        _ title: S,
        isPresented: Binding<Bool>,
        @ViewBuilder actions: () -> A,
        @ViewBuilder message: () -> M
    ) -> some View where S: StringProtocol, A: View, M: View {
        modifier(AlertModifier(title: Text(title), isPresented: isPresented, actions: actions(), message: message()))
    }

    nonisolated public func alert<A, M>(
        _ title: Text,
        isPresented: Binding<Bool>,
        @ViewBuilder actions: () -> A,
        @ViewBuilder message: () -> M
    ) -> some View where A: View, M: View {
        modifier(AlertModifier(title: title, isPresented: isPresented, actions: actions(), message: message()))
    }

    nonisolated public func alert<A, T>(
        _ titleKey: LocalizedStringKey,
        isPresented: Binding<Bool>,
        presenting data: T?,
        @ViewBuilder actions: (T) -> A
    ) -> some View where A: View {
        modifier(AlertModifier(
            title: Text(titleKey), isPresented: isPresented, actions: data.map(actions), message: EmptyView()
        ))
    }

    @_disfavoredOverload
    nonisolated public func alert<S, A, T>(
        _ title: S,
        isPresented: Binding<Bool>,
        presenting data: T?,
        @ViewBuilder actions: (T) -> A
    ) -> some View where S: StringProtocol, A: View {
        modifier(AlertModifier(
            title: Text(title), isPresented: isPresented, actions: data.map(actions), message: EmptyView()
        ))
    }

    nonisolated public func alert<A, T>(
        _ title: Text,
        isPresented: Binding<Bool>,
        presenting data: T?,
        @ViewBuilder actions: (T) -> A
    ) -> some View where A: View {
        modifier(AlertModifier(title: title, isPresented: isPresented, actions: data.map(actions), message: EmptyView()))
    }

    nonisolated public func alert<A, M, T>(
        _ titleKey: LocalizedStringKey,
        isPresented: Binding<Bool>,
        presenting data: T?,
        @ViewBuilder actions: (T) -> A,
        @ViewBuilder message: (T) -> M
    ) -> some View where A: View, M: View {
        modifier(AlertModifier(
            title: Text(titleKey), isPresented: isPresented, actions: data.map(actions), message: data.map(message)
        ))
    }

    @_disfavoredOverload
    nonisolated public func alert<S, A, M, T>(
        _ title: S,
        isPresented: Binding<Bool>,
        presenting data: T?,
        @ViewBuilder actions: (T) -> A,
        @ViewBuilder message: (T) -> M
    ) -> some View where S: StringProtocol, A: View, M: View {
        modifier(AlertModifier(
            title: Text(title), isPresented: isPresented, actions: data.map(actions), message: data.map(message)
        ))
    }

    nonisolated public func alert<A, M, T>(
        _ title: Text,
        isPresented: Binding<Bool>,
        presenting data: T?,
        @ViewBuilder actions: (T) -> A,
        @ViewBuilder message: (T) -> M
    ) -> some View where A: View, M: View {
        modifier(AlertModifier(
            title: title, isPresented: isPresented, actions: data.map(actions), message: data.map(message)
        ))
    }
}

// MARK: - View + confirmationDialog

// On macOS a confirmation dialog is an alert sheet, so it is presented as the alert is.
@available(SwiftUI_v3_0, *)
extension View {
    nonisolated public func confirmationDialog<A>(
        _ titleKey: LocalizedStringKey,
        isPresented: Binding<Bool>,
        titleVisibility: Visibility = .automatic,
        @ViewBuilder actions: () -> A
    ) -> some View where A: View {
        modifier(AlertModifier(
            title: Text(titleKey), visibility: titleVisibility, isPresented: isPresented,
            actions: actions(), message: EmptyView()
        ))
    }

    nonisolated public func confirmationDialog<A, M>(
        _ titleKey: LocalizedStringKey,
        isPresented: Binding<Bool>,
        titleVisibility: Visibility = .automatic,
        @ViewBuilder actions: () -> A,
        @ViewBuilder message: () -> M
    ) -> some View where A: View, M: View {
        modifier(AlertModifier(
            title: Text(titleKey), visibility: titleVisibility, isPresented: isPresented,
            actions: actions(), message: message()
        ))
    }

    nonisolated public func confirmationDialog<A, T>(
        _ titleKey: LocalizedStringKey,
        isPresented: Binding<Bool>,
        titleVisibility: Visibility = .automatic,
        presenting data: T?,
        @ViewBuilder actions: (T) -> A
    ) -> some View where A: View {
        modifier(AlertModifier(
            title: Text(titleKey), visibility: titleVisibility, isPresented: isPresented,
            actions: data.map(actions), message: EmptyView()
        ))
    }

    nonisolated public func confirmationDialog<A, M, T>(
        _ titleKey: LocalizedStringKey,
        isPresented: Binding<Bool>,
        titleVisibility: Visibility = .automatic,
        presenting data: T?,
        @ViewBuilder actions: (T) -> A,
        @ViewBuilder message: (T) -> M
    ) -> some View where A: View, M: View {
        modifier(AlertModifier(
            title: Text(titleKey), visibility: titleVisibility, isPresented: isPresented,
            actions: data.map(actions), message: data.map(message)
        ))
    }

    @_disfavoredOverload
    nonisolated public func confirmationDialog<S, A>(
        _ title: S,
        isPresented: Binding<Bool>,
        titleVisibility: Visibility = .automatic,
        @ViewBuilder actions: () -> A
    ) -> some View where S: StringProtocol, A: View {
        modifier(AlertModifier(
            title: Text(title), visibility: titleVisibility, isPresented: isPresented,
            actions: actions(), message: EmptyView()
        ))
    }

    @_disfavoredOverload
    nonisolated public func confirmationDialog<S, A, M>(
        _ title: S,
        isPresented: Binding<Bool>,
        titleVisibility: Visibility = .automatic,
        @ViewBuilder actions: () -> A,
        @ViewBuilder message: () -> M
    ) -> some View where S: StringProtocol, A: View, M: View {
        modifier(AlertModifier(
            title: Text(title), visibility: titleVisibility, isPresented: isPresented,
            actions: actions(), message: message()
        ))
    }

    @_disfavoredOverload
    nonisolated public func confirmationDialog<S, A, T>(
        _ title: S,
        isPresented: Binding<Bool>,
        titleVisibility: Visibility = .automatic,
        presenting data: T?,
        @ViewBuilder actions: (T) -> A
    ) -> some View where S: StringProtocol, A: View {
        modifier(AlertModifier(
            title: Text(title), visibility: titleVisibility, isPresented: isPresented,
            actions: data.map(actions), message: EmptyView()
        ))
    }

    @_disfavoredOverload
    nonisolated public func confirmationDialog<S, A, M, T>(
        _ title: S,
        isPresented: Binding<Bool>,
        titleVisibility: Visibility = .automatic,
        presenting data: T?,
        @ViewBuilder actions: (T) -> A,
        @ViewBuilder message: (T) -> M
    ) -> some View where S: StringProtocol, A: View, M: View {
        modifier(AlertModifier(
            title: Text(title), visibility: titleVisibility, isPresented: isPresented,
            actions: data.map(actions), message: data.map(message)
        ))
    }

    nonisolated public func confirmationDialog<A>(
        _ title: Text,
        isPresented: Binding<Bool>,
        titleVisibility: Visibility = .automatic,
        @ViewBuilder actions: () -> A
    ) -> some View where A: View {
        modifier(AlertModifier(
            title: title, visibility: titleVisibility, isPresented: isPresented,
            actions: actions(), message: EmptyView()
        ))
    }

    nonisolated public func confirmationDialog<A, M>(
        _ title: Text,
        isPresented: Binding<Bool>,
        titleVisibility: Visibility = .automatic,
        @ViewBuilder actions: () -> A,
        @ViewBuilder message: () -> M
    ) -> some View where A: View, M: View {
        modifier(AlertModifier(
            title: title, visibility: titleVisibility, isPresented: isPresented,
            actions: actions(), message: message()
        ))
    }

    nonisolated public func confirmationDialog<A, T>(
        _ title: Text,
        isPresented: Binding<Bool>,
        titleVisibility: Visibility = .automatic,
        presenting data: T?,
        @ViewBuilder actions: (T) -> A
    ) -> some View where A: View {
        modifier(AlertModifier(
            title: title, visibility: titleVisibility, isPresented: isPresented,
            actions: data.map(actions), message: EmptyView()
        ))
    }

    nonisolated public func confirmationDialog<A, M, T>(
        _ title: Text,
        isPresented: Binding<Bool>,
        titleVisibility: Visibility = .automatic,
        presenting data: T?,
        @ViewBuilder actions: (T) -> A,
        @ViewBuilder message: (T) -> M
    ) -> some View where A: View, M: View {
        modifier(AlertModifier(
            title: title, visibility: titleVisibility, isPresented: isPresented,
            actions: data.map(actions), message: data.map(message)
        ))
    }
}

// MARK: - View + alert with auxiliary content

extension View {
    /// Private API (System Settings): an alert with a view under its message.
    nonisolated public func alert<A, B, C>(
        _ title: Text,
        isPresented: Binding<Bool>,
        @ViewBuilder actions: () -> A,
        @ViewBuilder message: () -> B,
        @ViewBuilder auxiliaryContent: () -> C
    ) -> some View where A: View, B: View, C: View {
        modifier(AlertModifier(
            title: title, isPresented: isPresented, actions: actions(), message: message(),
            accessory: AnyView(auxiliaryContent())
        ))
    }
}

// The title, the buttons and the message are read as platform item lists, as menus do.
private struct AlertModifier<Actions: View, Message: View>: ViewModifier {
    var title: Text
    var visibility: Visibility = .automatic
    @Binding var isPresented: Bool
    var actions: Actions
    var message: Message
    var accessory: AnyView?
    @Environment(\.self) private var environment

    func body(content: Content) -> some View {
        content.background(
            PlatformItemListReader(flags: AllPlatformItemListFlags.self) { titleList in
                PlatformItemListReader(flags: AllPlatformItemListFlags.self) { actionList in
                    PlatformItemListReader(flags: AllPlatformItemListFlags.self) { messageList in
                        AlertHost(
                            isPresented: $isPresented,
                            title: visibility == .hidden ? "" : titleList.items.first?.text?.string ?? "",
                            actions: actionList.items,
                            message: messageList.items.compactMap { $0.text?.string }.joined(separator: "\n"),
                            accessory: accessory.map { AnyView($0.environment(\.self, environment)) }
                        )
                    } source: {
                        message
                    }
                } source: {
                    // only this style puts the button's action into the item
                    actions.buttonStyle(PlatformItemListButtonStyle())
                }
            } source: {
                title
            }
        )
    }
}

private struct AlertHost: NSViewRepresentable {
    var isPresented: Binding<Bool>
    var title: String
    var actions: [PlatformItemList.Item]
    var message: String
    var accessory: AnyView?

    @MainActor
    final class Coordinator {
        var alert: NSAlert?
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ view: NSView, context: Context) {
        let coordinator = context.coordinator
        let presented = isPresented.wrappedValue
        DispatchQueue.main.async {
            guard presented else {
                if let alert = coordinator.alert {
                    coordinator.alert = nil
                    alert.window.sheetParent?.endSheet(alert.window, returnCode: .abort)
                }
                return
            }
            guard coordinator.alert == nil, let parent = view.window else { return }
            let alert = NSAlert()
            alert.messageText = title
            alert.informativeText = message
            if let accessory {
                let host = NSHostingView(rootView: accessory)
                host.frame.size = host.fittingSize
                alert.accessoryView = host
            }
            // the cancel button comes after the others, as in Apple's alert
            let buttons = actions.filter { $0.buttonRole != .cancel } + actions.filter { $0.buttonRole == .cancel }
            for item in buttons {
                let button = alert.addButton(withTitle: item.text?.string ?? "")
                button.hasDestructiveAction = item.buttonRole == .destructive
                button.isEnabled = item.isEnabled
                if item.buttonRole == .cancel {
                    button.keyEquivalent = "\u{1b}"
                }
            }
            let hasCancel = buttons.contains { $0.buttonRole == .cancel }
            if buttons.isEmpty {
                alert.addButton(withTitle: "OK")
            } else if !hasCancel, buttons.contains(where: { $0.buttonRole == .destructive }) {
                alert.addButton(withTitle: "Cancel").keyEquivalent = "\u{1b}"
            }
            coordinator.alert = alert
            alert.beginSheetModal(for: parent) { response in
                // .abort: closed because the binding became false
                guard response != .abort else { return }
                coordinator.alert = nil
                let index = response.rawValue - NSApplication.ModalResponse.alertFirstButtonReturn.rawValue
                if buttons.indices.contains(index) {
                    buttons[index].selectionBehavior?.onSelect?()
                }
                isPresented.wrappedValue = false
            }
        }
    }
}

#endif
