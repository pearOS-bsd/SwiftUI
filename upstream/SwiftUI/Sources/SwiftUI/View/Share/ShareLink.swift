//
//  ShareLink.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  `ShareLink` for macOS: a button that opens AppKit's sharing picker.  The subject,
//  the message and the preview are accepted and not passed on: the picker takes only the items.

#if os(macOS) && canImport(CoreTransferable)

import AppKit
public import CoreTransferable
@_spi(ForSwiftUIOnly)
public import SwiftUICore

// MARK: - SharePreview

@available(SwiftUI_v4_0, *)
public struct SharePreview<Image, Icon> where Image: Transferable, Icon: Transferable {
    var title: Text?
    var image: Image?
    var icon: Icon?

    public init(_ title: Text, image: Image, icon: Icon) {
        self.title = title
        self.image = image
        self.icon = icon
    }
}

@available(SwiftUI_v4_0, *)
extension SharePreview where Image == Never, Icon == Never {
    public init(_ title: Text) {
        self.title = title
    }

    /// The preview that link metadata describes.
    public init(metadata: Any) {
        self.title = (metadata as? NSObject)
            .flatMap { $0.responds(to: NSSelectorFromString("title")) ? $0.value(forKey: "title") as? String : nil }
            .map { Text(verbatim: $0) }
    }

    public init(_ titleKey: LocalizedStringKey) {
        self.title = Text(titleKey)
    }

    @_disfavoredOverload
    public init<S>(_ title: S) where S: StringProtocol {
        self.title = Text(title)
    }
}

@available(SwiftUI_v4_0, *)
extension SharePreview where Icon == Never {
    public init<S>(_ title: S, image: Image) where S: StringProtocol {
        self.title = Text(title)
        self.image = image
    }
}

// MARK: - DefaultShareLinkLabel

@available(SwiftUI_v4_0, *)
public struct DefaultShareLinkLabel: View {
    var title: Text?

    @MainActor
    public var body: some View {
        Label {
            title ?? Text("Share…")
        } icon: {
            Image(systemName: "square.and.arrow.up")
        }
    }
}

@available(*, unavailable)
extension DefaultShareLinkLabel: Sendable {}

// MARK: - ShareLink

@available(SwiftUI_v4_0, *)
public struct ShareLink<Data, PreviewImage, PreviewIcon, Label>: View
    where Data: RandomAccessCollection, PreviewImage: Transferable, PreviewIcon: Transferable, Label: View,
    Data.Element: Transferable {
    var items: Data
    var label: Label
    @Environment(\.sharingServicesFilter) private var filter

    public init(
        items: Data,
        subject: Text? = nil,
        message: Text? = nil,
        preview: @escaping (Data.Element) -> SharePreview<PreviewImage, PreviewIcon>,
        @ViewBuilder label: () -> Label
    ) {
        self.items = items
        self.label = label()
    }

    init(items: Data, shown label: Label) {
        self.items = items
        self.label = label
    }

    @MainActor
    public var body: some View {
        let anchor = ShareAnchor()
        return Button {
            anchor.share(items.map(sharingItem), filter: filter)
        } label: {
            label
        }
        .background(ShareAnchorView(anchor: anchor))
    }
}

@available(*, unavailable)
extension ShareLink: Sendable {}

@available(SwiftUI_v4_0, *)
private func sharingItem<T: Transferable>(_ item: T) -> Any {
    if let url = item as? URL {
        return url as NSURL
    }
    if let string = item as? String {
        return string as NSString
    }
    let provider = NSItemProvider()
    provider.register(item)
    return provider
}

private final class ShareAnchor: NSObject, NSSharingServicePickerDelegate {
    weak var view: NSView?
    private var filter: (([Any], [NSSharingService]) -> [NSSharingService])?
    private var picker: NSSharingServicePicker?

    @MainActor
    func share(_ items: [Any], filter: (([Any], [NSSharingService]) -> [NSSharingService])?) {
        guard let view else { return }
        self.filter = filter
        let picker = NSSharingServicePicker(items: items)
        picker.delegate = self
        self.picker = picker
        picker.show(relativeTo: view.bounds, of: view, preferredEdge: .minY)
    }

    func sharingServicePicker(
        _ sharingServicePicker: NSSharingServicePicker,
        sharingServicesForItems items: [Any],
        proposedSharingServices: [NSSharingService]
    ) -> [NSSharingService] {
        filter?(items, proposedSharingServices) ?? proposedSharingServices
    }
}

private struct SharingServicesFilterKey: EnvironmentKey {
    static var defaultValue: (([Any], [NSSharingService]) -> [NSSharingService])? { nil }
}

extension EnvironmentValues {
    var sharingServicesFilter: (([Any], [NSSharingService]) -> [NSSharingService])? {
        get { self[SharingServicesFilterKey.self] }
        set { self[SharingServicesFilterKey.self] = newValue }
    }
}

extension View {
    /// Changes the services that the sharing pickers of the view offer.
    nonisolated public func sharingServices(
        _ services: @escaping ([Any], [NSSharingService]) -> [NSSharingService]
    ) -> some View {
        environment(\.sharingServicesFilter, services)
    }
}

private struct ShareAnchorView: NSViewRepresentable {
    var anchor: ShareAnchor

    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ view: NSView, context: Context) {
        anchor.view = view
    }
}

// MARK: - ShareLink + initialisers

@available(SwiftUI_v4_0, *)
extension ShareLink where Label == DefaultShareLinkLabel {
    nonisolated public init<I>(
        item: I,
        subject: Text? = nil,
        message: Text? = nil,
        preview: SharePreview<PreviewImage, PreviewIcon>
    ) where Data == CollectionOfOne<I>, I: Transferable {
        self.init(items: CollectionOfOne(item), shown: DefaultShareLinkLabel(title: preview.title))
    }
}

@available(SwiftUI_v4_0, *)
extension ShareLink {
    nonisolated public init<I>(
        item: I,
        subject: Text? = nil,
        message: Text? = nil,
        preview: SharePreview<PreviewImage, PreviewIcon>,
        @ViewBuilder label: () -> Label
    ) where Data == CollectionOfOne<I>, I: Transferable {
        self.init(items: CollectionOfOne(item), shown: label())
    }
}

@available(SwiftUI_v4_0, *)
extension ShareLink where PreviewImage == Never, PreviewIcon == Never, Data.Element == URL {
    nonisolated public init(items: Data, subject: Text? = nil, message: Text? = nil, @ViewBuilder label: () -> Label) {
        self.init(items: items, shown: label())
    }
}

@available(SwiftUI_v4_0, *)
extension ShareLink where PreviewImage == Never, PreviewIcon == Never, Data.Element == String {
    nonisolated public init(items: Data, subject: Text? = nil, message: Text? = nil, @ViewBuilder label: () -> Label) {
        self.init(items: items, shown: label())
    }
}

@available(SwiftUI_v4_0, *)
extension ShareLink where PreviewImage == Never, PreviewIcon == Never {
    nonisolated public init(
        item: URL,
        subject: Text? = nil,
        message: Text? = nil,
        @ViewBuilder label: () -> Label
    ) where Data == CollectionOfOne<URL> {
        self.init(items: CollectionOfOne(item), shown: label())
    }

    nonisolated public init(
        item: String,
        subject: Text? = nil,
        message: Text? = nil,
        @ViewBuilder label: () -> Label
    ) where Data == CollectionOfOne<String> {
        self.init(items: CollectionOfOne(item), shown: label())
    }
}

@available(SwiftUI_v4_0, *)
extension ShareLink where PreviewImage == Never, PreviewIcon == Never, Label == DefaultShareLinkLabel,
    Data.Element == URL {
    nonisolated public init(items: Data, subject: Text? = nil, message: Text? = nil) {
        self.init(items: items, shown: DefaultShareLinkLabel())
    }

    nonisolated public init(_ titleKey: LocalizedStringKey, items: Data, subject: Text? = nil, message: Text? = nil) {
        self.init(items: items, shown: DefaultShareLinkLabel(title: Text(titleKey)))
    }
}

@available(SwiftUI_v4_0, *)
extension ShareLink where PreviewImage == Never, PreviewIcon == Never, Label == DefaultShareLinkLabel {
    nonisolated public init(
        item: URL,
        subject: Text? = nil,
        message: Text? = nil
    ) where Data == CollectionOfOne<URL> {
        self.init(items: CollectionOfOne(item), shown: DefaultShareLinkLabel())
    }

    nonisolated public init(
        item: String,
        subject: Text? = nil,
        message: Text? = nil
    ) where Data == CollectionOfOne<String> {
        self.init(items: CollectionOfOne(item), shown: DefaultShareLinkLabel())
    }

    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        item: URL,
        subject: Text? = nil,
        message: Text? = nil
    ) where Data == CollectionOfOne<URL> {
        self.init(items: CollectionOfOne(item), shown: DefaultShareLinkLabel(title: Text(titleKey)))
    }
}

#endif
