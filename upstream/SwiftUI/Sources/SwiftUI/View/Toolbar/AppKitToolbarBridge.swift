//
//  AppKitToolbarBridge.swift
//  SwiftUI
//
//  pearOS (BSD-2-Clause). The items of `.toolbar` in the window's NSToolbar.
//
//  Each hosting view of a scene's window (the window's own, and the columns of a NavigationSplitView) gives its
//  items; the window has one toolbar, which also takes the search field of `.searchable`.
//
//  Gaps: no customization, no accessory bars, a group is one item, placements are only leading, centre and trailing.

#if os(macOS)
@_spi(ForSwiftUIOnly)
@_spi(Private)
import SwiftUICore
import AppKit

// MARK: - The part of one hosting view

/// What a hosting view gives the toolbar of its window.
@MainActor
struct AppKitToolbarContribution {
    var seed = VersionSeedTracker<ToolbarKey>()
    weak var bridge: AppKitToolbarBridge?
}

/// The hosting view of one toolbar item: it gives nothing to the toolbar itself.
final class ToolbarItemHostingView: NSHostingView<AnyView> {}

// MARK: - The toolbar of a window

@MainActor
final class AppKitToolbarBridge: NSObject, NSToolbarDelegate {
    private enum Area: Int, Comparable {
        case leading, centre, trailing

        static func < (lhs: Area, rhs: Area) -> Bool { lhs.rawValue < rhs.rawValue }
    }

    private struct Element {
        var identifier: NSToolbarItem.Identifier
        var area: Area
        var view: AnyView
    }

    private struct Part {
        weak var host: NSView?
        var elements: [Element]
    }

    private static var key: UInt8 = 0

    static func bridge(for window: NSWindow) -> AppKitToolbarBridge {
        if let bridge = objc_getAssociatedObject(window, &key) as? AppKitToolbarBridge {
            return bridge
        }
        let bridge = AppKitToolbarBridge(window: window)
        objc_setAssociatedObject(window, &key, bridge, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
        return bridge
    }

    private weak var window: NSWindow?
    private var toolbar: NSToolbar?
    private var parts: [ObjectIdentifier: Part] = [:]
    private var search: NSToolbarItem?
    private var elements: [NSToolbarItem.Identifier: Element] = [:]
    private var items: [NSToolbarItem.Identifier: NSToolbarItem] = [:]
    private var order: [NSToolbarItem.Identifier] = []
    private var scheduled = false

    private init(window: NSWindow) {
        self.window = window
    }

    func setSearch(_ item: NSToolbarItem?) {
        guard search !== item else { return }
        search = item
        schedule()
    }

    func set(_ storage: ToolbarStorage, environment: EnvironmentValues, from host: NSView) {
        var elements: [Element] = []
        for entry in storage.entries {
            switch entry.kind {
            case let .item(item):
                guard !item.isHidden, item.defaultVisibility != .hidden, let area = Self.area(item.placement) else { continue }
                elements.append(Element(
                    identifier: identifier(entry.id, host),
                    area: area,
                    view: Self.root(AnyView(item.view), environment)
                ))
            case let .group(group):
                guard !group.isHidden, group.defaultVisibility != .hidden, !group.items.isEmpty,
                      let area = Self.area(group.placement) else { continue }
                let views = group.items.map(\.view)
                elements.append(Element(
                    identifier: identifier(entry.id, host),
                    area: area,
                    view: Self.root(AnyView(HStack(spacing: 8) {
                        ForEach(Array(views.indices), id: \.self) { views[$0] }
                    }), environment)
                ))
            default:
                break
            }
        }
        if elements.isEmpty {
            guard parts.removeValue(forKey: ObjectIdentifier(host)) != nil else { return }
        } else {
            parts[ObjectIdentifier(host)] = Part(host: host, elements: elements)
        }
        schedule()
    }

    func remove(_ host: NSView) {
        if parts.removeValue(forKey: ObjectIdentifier(host)) != nil {
            schedule()
        }
    }

    private static func area(_ placement: ToolbarItemPlacement.Role) -> Area? {
        switch placement {
        case .navigation, ._implicitNavigation, ._implicitSidebarLeading, .navigationBarLeading, ._navigationBarLeading,
             .defaultNavigationBarLeading:
            .leading
        case .principal, .status, .navigationBarTitle:
            .centre
        case .automatic, .primaryAction, .secondaryAction, .confirmationAction, .cancellationAction, .destructiveAction,
             .navigationBarTrailing, ._navigationBarTrailing:
            .trailing
        default:
            nil
        }
    }

    private static func root(_ view: AnyView, _ environment: EnvironmentValues) -> AnyView {
        AnyView(
            view
                .labelStyle(.iconOnly)
                .buttonStyle(.borderless)
                .fixedSize()
                .padding(.horizontal, 6)
                .frame(minHeight: 28)
                .environment(\.self, environment)
        )
    }

    private func identifier(_ id: ToolbarStorage.Entry.ID, _ host: NSView) -> NSToolbarItem.Identifier {
        NSToolbarItem.Identifier("org.pearos.SwiftUI.item-\(ObjectIdentifier(host).hashValue)-\(id.hashValue)")
    }

    // the parts change while their graphs update: the toolbar follows on the next turn, after layout
    private func schedule() {
        guard !scheduled else { return }
        scheduled = true
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated { self?.apply() }
        }
    }

    private func apply() {
        scheduled = false
        guard let window else { return }
        // a window that has a toolbar of its own keeps it
        guard window.toolbar == nil || window.toolbar === toolbar else { return }
        parts = parts.filter { $0.value.host?.window === window }
        let sorted = parts.values
            .sorted { ($0.host?.convert(NSPoint.zero, to: nil).x ?? 0) < ($1.host?.convert(NSPoint.zero, to: nil).x ?? 0) }
            .flatMap(\.elements)
        elements = Dictionary(sorted.map { ($0.identifier, $0) }, uniquingKeysWith: { first, _ in first })

        var new: [NSToolbarItem.Identifier] = sorted.filter { $0.area == .leading }.map(\.identifier)
        let centre = sorted.filter { $0.area == .centre }.map(\.identifier)
        let trailing = sorted.filter { $0.area == .trailing }.map(\.identifier)
        if !centre.isEmpty {
            new.append(.flexibleSpace)
            new += centre
        }
        if !trailing.isEmpty || search != nil {
            new.append(.flexibleSpace)
            new += trailing
            if let search {
                new.append(search.itemIdentifier)
            }
        }

        if new.isEmpty {
            if window.toolbar === toolbar, toolbar != nil {
                window.toolbar = nil
            }
            toolbar = nil
            items = [:]
            order = []
            return
        }
        for (identifier, item) in items {
            if let element = elements[identifier], let host = item.view as? ToolbarItemHostingView {
                host.rootView = element.view
                host.setFrameSize(host.fittingSize)
            }
        }
        if let toolbar {
            guard new != order else { return }
            while !toolbar.items.isEmpty {
                toolbar.removeItem(at: toolbar.items.count - 1)
            }
            items = items.filter { new.contains($0.key) }
            order = new
            for (index, identifier) in new.enumerated() {
                toolbar.insertItem(withItemIdentifier: identifier, at: index)
            }
        } else {
            order = new
            let toolbar = NSToolbar(identifier: "com.apple.SwiftUI.toolbar")
            toolbar.delegate = self
            toolbar.displayMode = .iconOnly
            self.toolbar = toolbar
            window.toolbar = toolbar
        }
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        order
    }

    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        order
    }

    func toolbar(
        _ toolbar: NSToolbar,
        itemForItemIdentifier identifier: NSToolbarItem.Identifier,
        willBeInsertedIntoToolbar flag: Bool
    ) -> NSToolbarItem? {
        if let search, identifier == search.itemIdentifier {
            return search
        }
        if let item = items[identifier] {
            return item
        }
        guard let element = elements[identifier] else { return nil }
        let item = NSToolbarItem(itemIdentifier: identifier)
        let host = ToolbarItemHostingView(rootView: element.view)
        host.setFrameSize(host.fittingSize)
        item.view = host
        item.isNavigational = element.area == .leading
        items[identifier] = item
        return item
    }
}
#endif
