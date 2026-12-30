//
//  ScrollViewReader.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  Behaviour measured against Apple's SwiftUI on macOS 26.7.2
//  (tests/probe-lists, the `reader-` scenes).

public import Foundation
@_spi(ForSwiftUIOnly)
public import SwiftUICore

// MARK: - ScrollViewReader

/// A view that provides programmatic scrolling, by working with a proxy to scroll to known child views.
@available(SwiftUI_v2_0, *)
@frozen
public struct ScrollViewReader<Content>: View where Content: View {
    /// The view builder that creates the reader's content.
    public var content: (ScrollViewProxy) -> Content

    /// Creates an instance that can perform programmatic scrolling of its child scroll views.
    @inlinable
    public init(@ViewBuilder content: @escaping (ScrollViewProxy) -> Content) {
        self.content = content
    }

    public var body: some View {
        ScrollViewReaderBody(content: content)
    }
}

@available(*, unavailable)
extension ScrollViewReader: Sendable {}

private struct ScrollViewReaderBody<Content>: View where Content: View {
    var content: (ScrollViewProxy) -> Content

    @State private var registry = ScrollViewRegistry()

    var body: some View {
        content(ScrollViewProxy(registry: registry))
            .environment(\.scrollViewRegistry, registry)
    }
}

// MARK: - ScrollViewProxy

/// A proxy value that supports programmatic scrolling of the scrollable views within a view hierarchy.
@available(SwiftUI_v2_0, *)
public struct ScrollViewProxy {
    var registry: ScrollViewRegistry

    /// Scans all scroll views contained by the proxy for the first child view with identifier `id`, and then scrolls to
    /// that view.
    ///
    /// Without an anchor the scroll view moves as little as needed to make the view visible.  With one, the point of the
    /// view at `anchor` is moved to the point of the scroll view at `anchor`.
    public func scrollTo<ID>(_ id: ID, anchor: UnitPoint? = nil) where ID: Hashable {
        let transaction = Transaction.current
        let registry = registry
        let request = ScrollRequest { item in item.isIdentified(by: id) }
        guard !registry.scroll(request, anchor: anchor) else { return }
        // Called from `onAppear`, before the views have reported where they are.
        DispatchQueue.main.async {
            withTransaction(transaction) {
                _ = registry.scroll(request, anchor: anchor)
            }
        }
    }
}

@available(*, unavailable)
extension ScrollViewProxy: Sendable {}

struct ScrollRequest: @unchecked Sendable {
    var matches: (ScrollViewItem) -> Bool
}

// MARK: - Registry

/// One scroll view below a reader, as the reader sees it.
final class ScrollViewHandle {
    var items: [ScrollViewItem] = []
    var contentOrigin: CGPoint = .zero
    var origin: CGPoint = .zero
    var scroll: ((_ frame: CGRect, _ anchor: UnitPoint?) -> Void)?
    /// The scroll view this one is nested in.
    weak var parent: ScrollViewHandle?

    func isNested(in other: ScrollViewHandle) -> Bool {
        sequence(first: parent, next: { $0?.parent }).prefix { $0 != nil }.contains { $0 === other }
    }
}

final class ScrollViewRegistry: @unchecked Sendable {
    private struct Entry {
        weak var handle: ScrollViewHandle?
    }

    private var entries: [Entry] = []

    func register(_ handle: ScrollViewHandle) {
        entries.removeAll { $0.handle == nil }
        if !entries.contains(where: { $0.handle === handle }) {
            entries.append(Entry(handle: handle))
        }
    }

    func scroll(toOffset offset: CGPoint) {
        for handle in entries.compactMap(\.handle) {
            handle.scroll?(CGRect(origin: offset, size: CGSize(width: 1, height: 1)), .topLeading)
        }
    }

    func scroll(toRect rect: CGRect, anchor: UnitPoint?) {
        for handle in entries.compactMap(\.handle) {
            handle.scroll?(rect, anchor)
        }
    }

    /// Scrolls every scroll view to the top or to the bottom of its content.
    func scrollAll(to anchor: UnitPoint) {
        let y: CGFloat = anchor == .top ? 0 : 1_000_000
        for handle in entries.compactMap(\.handle) {
            handle.scroll?(CGRect(x: 0, y: y, width: 1, height: 1), anchor)
        }
    }

    /// Only one scroll view scrolls: the first that holds the view, and of nested ones the innermost (as Apple's).
    func scroll(_ request: ScrollRequest, anchor: UnitPoint?) -> Bool {
        var target: (handle: ScrollViewHandle, item: ScrollViewItem)?
        // Side by side or one above the other, the top leading one is the first.
        let handles = entries.compactMap(\.handle).sorted { ($0.origin.y, $0.origin.x) < ($1.origin.y, $1.origin.x) }
        for handle in handles {
            if let target, !handle.isNested(in: target.handle) { continue }
            guard let item = handle.items.first(where: request.matches) else { continue }
            target = (handle, item)
        }
        guard let (handle, item) = target else { return false }
        handle.scroll?(item.frame.offsetBy(dx: -handle.contentOrigin.x, dy: -handle.contentOrigin.y), anchor)
        return true
    }
}

private struct ScrollViewParentKey: EnvironmentKey {
    static var defaultValue: ScrollViewHandle? { nil }
}

private struct ScrollViewRegistryKey: EnvironmentKey {
    static var defaultValue: ScrollViewRegistry? { nil }
}

extension EnvironmentValues {
    var scrollViewParent: ScrollViewHandle? {
        get { self[ScrollViewParentKey.self] }
        set { self[ScrollViewParentKey.self] = newValue }
    }

    var scrollViewRegistry: ScrollViewRegistry? {
        get { self[ScrollViewRegistryKey.self] }
        set { self[ScrollViewRegistryKey.self] = newValue }
    }
}

extension ScrollViewProxy {
    /// Puts the point of the content at the top leading corner of each scroll view of the reader.
    public func setContentOffset(_ offset: CGPoint) {
        registry.scroll(toOffset: offset)
    }
}
