//
//  ItemProviderDragDrop.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause): `onDrag` and `onDrop(of:delegate:)` with AppKit.

#if os(macOS)

import AppKit
public import Foundation
public import SwiftUICore
public import UniformTypeIdentifiers

// MARK: - onDrag

private struct ProviderDragModifier<Preview: View>: ViewModifier {
    var data: () -> NSItemProvider
    var preview: Preview?
    @State private var source = DragSource()

    func body(content: Content) -> some View {
        // an update of the view may change what `data` gives
        source.provider = nil
        return content
            .background(DragSourceView(source: source))
            .simultaneousGesture(DragGesture(minimumDistance: 4).onChanged { _ in
                MainActor.assumeIsolated {
                    source.begin({
                        let provider = source.provider ?? data()
                        source.provider = provider
                        return provider
                    }, image: image)
                }
            })
    }

    @MainActor
    private func image() -> NSImage? {
        let view: NSView
        let rect: NSRect
        if let preview {
            let host = NSHostingView(rootView: preview)
            host.frame.size = host.fittingSize
            view = host
            rect = host.bounds
        } else {
            guard let from = source.view, let content = from.window?.contentView else { return nil }
            view = content
            rect = content.convert(from.bounds, from: from)
        }
        guard rect.width > 0, rect.height > 0, let bitmap = view.bitmapImageRepForCachingDisplay(in: rect) else { return nil }
        view.cacheDisplay(in: rect, to: bitmap)
        let image = NSImage(size: rect.size)
        image.addRepresentation(bitmap)
        return image
    }
}

@available(SwiftUI_v1_0, *)
extension View {
    nonisolated public func onDrag(_ data: @escaping () -> NSItemProvider) -> some View {
        modifier(ProviderDragModifier(data: data, preview: EmptyView?.none))
    }

    nonisolated public func onDrag<V>(
        _ data: @escaping () -> NSItemProvider, @ViewBuilder preview: () -> V
    ) -> some View where V: View {
        modifier(ProviderDragModifier(data: data, preview: preview()))
    }
}

// MARK: - DropDelegate

@available(SwiftUI_v1_0, *)
public enum DropOperation: Sendable {
    case cancel, forbidden, copy, move
}

@available(SwiftUI_v1_0, *)
public struct DropProposal: Sendable {
    public let operation: DropOperation
    public let operationOutsideApplication: DropOperation?

    public init(operation: DropOperation) {
        self.operation = operation
        operationOutsideApplication = nil
    }
}

@available(SwiftUI_v1_0, *)
public struct DropInfo {
    public var location: CGPoint
    var items: [NSPasteboardItem]

    private func conforming(_ contentTypes: [UTType]) -> [(NSPasteboardItem, [NSPasteboard.PasteboardType])] {
        items.compactMap { item in
            let types = item.types.filter { type in
                guard let type = UTType(type.rawValue) else { return false }
                return contentTypes.contains { type.conforms(to: $0) }
            }
            return types.isEmpty ? nil : (item, types)
        }
    }

    public func hasItemsConforming(to contentTypes: [UTType]) -> Bool {
        !conforming(contentTypes).isEmpty
    }

    public func itemProviders(for contentTypes: [UTType]) -> [NSItemProvider] {
        conforming(contentTypes).map { item, types in
            let provider = NSItemProvider()
            for type in item.types {
                guard let data = item.data(forType: type) else { continue }
                provider.registerDataRepresentation(forTypeIdentifier: type.rawValue, visibility: .all) { done in
                    done(data, nil)
                    return nil
                }
            }
            return provider
        }
    }
}

@available(*, unavailable)
extension DropInfo: Sendable {}

@available(SwiftUI_v1_0, *)
@MainActor @preconcurrency
public protocol DropDelegate {
    func validateDrop(info: DropInfo) -> Bool
    func performDrop(info: DropInfo) -> Bool
    func dropEntered(info: DropInfo)
    func dropUpdated(info: DropInfo) -> DropProposal?
    func dropExited(info: DropInfo)
}

@available(SwiftUI_v1_0, *)
extension DropDelegate {
    public func validateDrop(info: DropInfo) -> Bool { true }
    public func dropEntered(info: DropInfo) {}
    public func dropUpdated(info: DropInfo) -> DropProposal? { nil }
    public func dropExited(info: DropInfo) {}
}

private struct DelegateDropArea: NSViewRepresentable {
    var types: [UTType]
    var delegate: any DropDelegate

    final class Destination: NSView {
        var types: [UTType] = []
        var delegate: (any DropDelegate)?

        override var isFlipped: Bool { true }

        private func info(_ sender: any NSDraggingInfo) -> DropInfo? {
            let info = DropInfo(
                location: convert(sender.draggingLocation, from: nil),
                items: sender.draggingPasteboard.pasteboardItems ?? []
            )
            guard info.hasItemsConforming(to: types), delegate?.validateDrop(info: info) == true else { return nil }
            return info
        }

        private func operation(_ info: DropInfo) -> NSDragOperation {
            switch delegate?.dropUpdated(info: info)?.operation {
            case .cancel, .forbidden: []
            case .move: .move
            default: .copy
            }
        }

        override func draggingEntered(_ sender: any NSDraggingInfo) -> NSDragOperation {
            guard let info = info(sender) else { return [] }
            delegate?.dropEntered(info: info)
            return operation(info)
        }

        override func draggingUpdated(_ sender: any NSDraggingInfo) -> NSDragOperation {
            guard let info = info(sender) else { return [] }
            return operation(info)
        }

        override func draggingExited(_ sender: (any NSDraggingInfo)?) {
            guard let sender, let info = info(sender) else { return }
            delegate?.dropExited(info: info)
        }

        override func performDragOperation(_ sender: any NSDraggingInfo) -> Bool {
            guard let info = info(sender) else { return false }
            return delegate?.performDrop(info: info) ?? false
        }
    }

    func makeNSView(context: Context) -> Destination {
        Destination()
    }

    func updateNSView(_ view: Destination, context: Context) {
        view.types = types
        view.delegate = delegate
        view.registerForDraggedTypes(types.map { NSPasteboard.PasteboardType($0.identifier) } + [.fileURL, .string, .URL])
    }
}

@available(SwiftUI_v2_0, *)
extension View {
    nonisolated public func onDrop(of supportedContentTypes: [UTType], delegate: any DropDelegate) -> some View {
        background(DelegateDropArea(types: supportedContentTypes, delegate: delegate))
    }
}

#endif
