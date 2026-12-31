//
//  TransferableDragDrop.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): dragging and dropping of `Transferable` values with AppKit.

#if os(macOS) && canImport(CoreTransferable)
import AppKit
public import CoreTransferable
public import Foundation
public import SwiftUICore
import UniformTypeIdentifiers

@available(SwiftUI_v4_0, *)
extension View {
    nonisolated public func draggable<T>(_ payload: @autoclosure @escaping () -> T) -> some View where T: Transferable {
        modifier(DraggableModifier(payload: payload, preview: EmptyView?.none))
    }

    nonisolated public func draggable<V, T>(_ payload: @autoclosure @escaping () -> T, @ViewBuilder preview: () -> V) -> some View where V: View, T: Transferable {
        modifier(DraggableModifier(payload: payload, preview: preview()))
    }

    nonisolated public func dropDestination<T>(
        for payloadType: T.Type = T.self,
        action: @escaping (_ items: [T], _ location: CGPoint) -> Bool,
        isTargeted: @escaping (Bool) -> Void = { _ in }
    ) -> some View where T: Transferable {
        background(DropArea(action: action, isTargeted: isTargeted))
    }
}

/// Runs the run loop until `done`, for a second at most: AppKit asks for the data of a drag at once.
func waitForDrag(_ done: () -> Bool) {
    let limit = Date(timeIntervalSinceNow: 1)
    while !done(), Date() < limit {
        RunLoop.current.run(mode: .default, before: Date(timeIntervalSinceNow: 0.005))
    }
}

final class DragBox<Value>: @unchecked Sendable {
    var value: Value?
}

final class DragSource: NSObject, NSDraggingSource {
    weak var view: NSView?
    var dragging = false
    /// When the last session ended: events of its drag that were still queued must not start another.
    private var ended: TimeInterval = 0
    /// What `onDrag` gave: asked once, and again only after the view was updated, as Apple's.
    var provider: NSItemProvider?

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        .copy
    }

    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        dragging = false
        ended = ProcessInfo.processInfo.systemUptime
    }

    /// `make` is asked once for a drag, and only when one can start: waiting for the data below runs the run loop,
    /// so the gesture comes back here before the session exists.
    @MainActor
    func begin(_ make: () -> NSItemProvider, image: () -> NSImage?) {
        guard !dragging, let view, let event = NSApp.currentEvent,
              event.type == .leftMouseDragged || event.type == .leftMouseDown, event.timestamp > ended else { return }
        dragging = true
        let provider = make()
        let item = NSPasteboardItem()
        for type in provider.registeredTypeIdentifiers {
            let data = DragBox<Data>()
            let finished = DragBox<Bool>()
            _ = provider.loadDataRepresentation(forTypeIdentifier: type) { result, _ in
                data.value = result
                finished.value = true
            }
            waitForDrag { finished.value == true }
            if let value = data.value {
                item.setData(value, forType: NSPasteboard.PasteboardType(type))
            }
        }
        guard !item.types.isEmpty else {
            dragging = false
            return
        }
        let dragged = NSDraggingItem(pasteboardWriter: item)
        dragged.setDraggingFrame(view.bounds, contents: image())
        view.beginDraggingSession(with: [dragged], event: event, source: self)
    }
}

struct DragSourceView: NSViewRepresentable {
    var source: DragSource

    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ view: NSView, context: Context) {
        source.view = view
    }
}

private struct DraggableModifier<Payload: Transferable, Preview: View>: ViewModifier {
    var payload: () -> Payload
    var preview: Preview?
    @State private var source = DragSource()

    func body(content: Content) -> some View {
        content
            .background(DragSourceView(source: source))
            .simultaneousGesture(DragGesture(minimumDistance: 4).onChanged { _ in
                MainActor.assumeIsolated {
                    source.begin({
                        let provider = NSItemProvider()
                        let value = payload()
                        provider.register(value)
                        return provider
                    }, image: image)
                }
            })
    }

    /// The picture under the pointer: the preview, or what the view shows.
    @MainActor
    private func image() -> NSImage? {
        if let preview {
            let host = NSHostingView(rootView: preview)
            host.frame.size = host.fittingSize
            return snapshot(of: host, host.bounds)
        }
        guard let view = source.view, let content = view.window?.contentView else { return nil }
        return snapshot(of: content, content.convert(view.bounds, from: view))
    }

    private func snapshot(of view: NSView, _ rect: NSRect) -> NSImage? {
        guard rect.width > 0, rect.height > 0, let bitmap = view.bitmapImageRepForCachingDisplay(in: rect) else { return nil }
        view.cacheDisplay(in: rect, to: bitmap)
        let image = NSImage(size: rect.size)
        image.addRepresentation(bitmap)
        return image
    }
}

private struct DropArea<T: Transferable>: NSViewRepresentable {
    var action: ([T], CGPoint) -> Bool
    var isTargeted: (Bool) -> Void

    final class Destination: NSView {
        var action: (([T], CGPoint) -> Bool)?
        var isTargeted: ((Bool) -> Void)?

        override var isFlipped: Bool { true }

        override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
            isTargeted?(true)
            return .copy
        }

        override func draggingExited(_ sender: (any NSDraggingInfo)?) {
            isTargeted?(false)
        }

        override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
            isTargeted?(false)
            var values: [T] = []
            for item in sender.draggingPasteboard.pasteboardItems ?? [] {
                let provider = NSItemProvider()
                for type in item.types {
                    guard let data = item.data(forType: type) else { continue }
                    provider.registerDataRepresentation(forTypeIdentifier: type.rawValue, visibility: .all) { done in
                        done(data, nil)
                        return nil
                    }
                }
                let value = DragBox<T>()
                let finished = DragBox<Bool>()
                _ = provider.loadTransferable(type: T.self) { result in
                    value.value = try? result.get()
                    finished.value = true
                }
                waitForDrag { finished.value == true }
                if let loaded = value.value {
                    values.append(loaded)
                }
            }
            guard !values.isEmpty else { return false }
            return action?(values, convert(sender.draggingLocation, from: nil)) ?? false
        }
    }

    func makeNSView(context: Context) -> Destination {
        let view = Destination()
        view.registerForDraggedTypes([UTType.item, .data, .utf8PlainText, .url, .fileURL].map {
            NSPasteboard.PasteboardType($0.identifier)
        })
        return view
    }

    func updateNSView(_ view: Destination, context: Context) {
        view.action = action
        view.isTargeted = isTargeted
    }
}
#endif
