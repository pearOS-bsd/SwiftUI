//
//  NavigationSplitView.swift
//  SwiftUI
//
//  pearOS (BSD-2-Clause). NavigationSplitView on NSSplitView. Declarations
//  follow Apple's public interface.
//
//  Gaps: no sidebar material or toolbar button, no preferredCompactColumn.

#if os(macOS)
import AppKit
public import SwiftUICore

// MARK: - NavigationSplitViewVisibility

/// The visibility of the leading columns in a navigation split view.
@available(SwiftUI_v4_0, *)
public struct NavigationSplitViewVisibility: Equatable, Codable, Sendable {
    enum Kind: Codable {
        case automatic, all, doubleColumn, detailOnly
    }

    var kind: Kind

    public static var detailOnly: NavigationSplitViewVisibility { .init(kind: .detailOnly) }
    public static var doubleColumn: NavigationSplitViewVisibility { .init(kind: .doubleColumn) }
    public static var all: NavigationSplitViewVisibility { .init(kind: .all) }
    public static var automatic: NavigationSplitViewVisibility { .init(kind: .automatic) }
}

// MARK: - Column width

struct NavigationColumnWidth: Equatable {
    var min: CGFloat?
    var ideal: CGFloat
    var max: CGFloat?
}

struct NavigationColumnWidthTraitKey: _ViewTraitKey {
    static var defaultValue: NavigationColumnWidth? { nil }
}

@available(SwiftUI_v4_0, *)
extension View {
    nonisolated public func navigationSplitViewColumnWidth(_ width: CGFloat) -> some View {
        _trait(NavigationColumnWidthTraitKey.self, NavigationColumnWidth(min: width, ideal: width, max: width))
    }

    nonisolated public func navigationSplitViewColumnWidth(
        min: CGFloat? = nil,
        ideal: CGFloat,
        max: CGFloat? = nil
    ) -> some View {
        _trait(NavigationColumnWidthTraitKey.self, NavigationColumnWidth(min: min, ideal: ideal, max: max))
    }
}

// MARK: - NavigationSplitView

/// A view that presents views in two or three columns.
@available(SwiftUI_v4_0, *)
public struct NavigationSplitView<Sidebar, Content, Detail>: View where Sidebar: View, Content: View, Detail: View {
    var visibility: Binding<NavigationSplitViewVisibility>?
    var sidebar: Sidebar
    var content: Content
    var detail: Detail

    public init(
        @ViewBuilder sidebar: () -> Sidebar,
        @ViewBuilder content: () -> Content,
        @ViewBuilder detail: () -> Detail
    ) {
        self.sidebar = sidebar()
        self.content = content()
        self.detail = detail()
    }

    public init(
        columnVisibility: Binding<NavigationSplitViewVisibility>,
        @ViewBuilder sidebar: () -> Sidebar,
        @ViewBuilder content: () -> Content,
        @ViewBuilder detail: () -> Detail
    ) {
        visibility = columnVisibility
        self.sidebar = sidebar()
        self.content = content()
        self.detail = detail()
    }

    public init(
        @ViewBuilder sidebar: () -> Sidebar,
        @ViewBuilder detail: () -> Detail
    ) where Content == EmptyView {
        self.sidebar = sidebar()
        content = EmptyView()
        self.detail = detail()
    }

    public init(
        columnVisibility: Binding<NavigationSplitViewVisibility>,
        @ViewBuilder sidebar: () -> Sidebar,
        @ViewBuilder detail: () -> Detail
    ) where Content == EmptyView {
        visibility = columnVisibility
        self.sidebar = sidebar()
        content = EmptyView()
        self.detail = detail()
    }

    @Environment(\.isSidebarFixed) private var isSidebarFixed
    /// The user hid or showed the sidebar ("Toggle Sidebar") and the program keeps no visibility.
    @State private var sidebarHidden = false

    public var body: some View {
        // read here: the closures below run outside this body, where a read does not ask for an update
        let hidden = sidebarHidden
        return _VariadicView.Tree(NavigationColumnReader { sidebarWidth in
            _VariadicView.Tree(NavigationColumnReader { contentWidth in
                PlatformSplitView(columns: columns(sidebarWidth, contentWidth, hidden), toggleSidebar: {
                    if let visibility {
                        let hidden = visibility.wrappedValue.kind == .detailOnly
                        visibility.wrappedValue = hidden ? .all : .detailOnly
                    } else {
                        sidebarHidden.toggle()
                    }
                })
            }) { content }
        }) { sidebar }
    }

    private func columns(
        _ sidebarColumn: NavigationColumn,
        _ contentColumn: NavigationColumn,
        _ sidebarHidden: Bool
    ) -> [PlatformSplitView.Column] {
        let kind = visibility?.wrappedValue.kind ?? (sidebarHidden ? .detailOnly : .automatic)
        let threeColumns = Content.self != EmptyView.self
        var columns: [PlatformSplitView.Column] = []
        // A fixed sidebar stays whatever the column visibility says.
        if isSidebarFixed || sidebarColumn.isFixed || (kind != .detailOnly && !(kind == .doubleColumn && threeColumns)) {
            // lists of the sidebar column take the sidebar style; a list's own style still wins
            columns.append(.init(id: 0, view: AnyView(sidebarColumn.view.listStyle(.sidebar)), width: sidebarColumn.width, isDetail: false))
        }
        if threeColumns, kind != .detailOnly {
            columns.append(.init(id: 1, view: contentColumn.view, width: contentColumn.width, isDetail: false))
        }
        columns.append(.init(id: 2, view: AnyView(detail), width: nil, isDetail: true))
        return columns
    }
}

@available(*, unavailable)
extension NavigationSplitView: Sendable {}

// MARK: - NavigationColumnReader

struct NavigationColumn {
    var view: AnyView
    var width: NavigationColumnWidth?
    var isFixed = false
}

/// Reads the column width trait of a column's content.
struct NavigationColumnReader<Result>: _VariadicView.UnaryViewRoot where Result: View {
    var result: (NavigationColumn) -> Result

    func body(children: _VariadicView.Children) -> Result {
        result(NavigationColumn(
            view: AnyView(VStack { children }),
            width: children.first.flatMap { $0[NavigationColumnWidthTraitKey.self] },
            isFixed: children.first.map { $0[FixedSidebarTraitKey.self] } ?? false
        ))
    }
}

// MARK: - PlatformSplitView

struct PlatformSplitView: NSViewRepresentable {
    struct Column {
        var id: Int
        var view: AnyView
        var width: NavigationColumnWidth?
        var isDetail: Bool
    }

    var columns: [Column]
    var toggleSidebar: () -> Void

    /// Sizes measured on macOS 26.7: the sidebar is inset by 8 points, 140 wide
    /// inside, the content column 200; the detail column takes what is left.
    static let sidebarWidth: CGFloat = 140
    static let contentWidth: CGFloat = 200
    static let sidebarInset: CGFloat = 8

    final class Coordinator: NSObject, NSSplitViewDelegate {
        var columns: [Column] = []
        var hosts: [Int: NSHostingView<AnyView>] = [:]
        var shown: [Int] = []
        /// The narrowest each column's content can be (its own minimum width frames), padding included.
        var minimums: [Int: CGFloat] = [:]

        func splitView(_ splitView: NSSplitView, resizeSubviewsWithOldSize oldSize: NSSize) {
            place(in: splitView)
        }

        func place(in splitView: NSSplitView) {
            let size = splitView.bounds.size
            var x: CGFloat = 0
            for (column, view) in zip(columns, splitView.arrangedSubviews) {
                let isSidebar = column.id == 0
                var width = size.width - x
                if !column.isDetail {
                    width = column.width?.ideal ?? (isSidebar ? PlatformSplitView.sidebarWidth : PlatformSplitView.contentWidth)
                    if isSidebar { width += PlatformSplitView.sidebarInset }
                    // content narrower than its minimum would be centred and cut on both sides
                    width = max(width, min(minimums[column.id] ?? 0, size.width / 2))
                }
                view.frame = NSRect(x: x, y: 0, width: max(0, width), height: size.height)
                // No divider after the sidebar, one point after the content column.
                x += width + (isSidebar ? 0 : splitView.dividerThickness)
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSSplitView {
        let view = SidebarSplitView()
        view.isVertical = true
        view.dividerStyle = .thin
        view.delegate = context.coordinator
        return view
    }

    func updateNSView(_ view: NSSplitView, context: Context) {
        let coordinator = context.coordinator
        coordinator.columns = columns
        let environment = context.environment
        for column in columns {
            let inset = column.id == 0 ? Self.sidebarInset : 0
            let root = AnyView(
                column.view
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(EdgeInsets(top: inset, leading: inset, bottom: inset, trailing: 0))
                    .environment(\.self, environment)
            )
            let host = coordinator.hosts[column.id] ?? NSHostingView(rootView: root)
            host.rootView = root
            coordinator.hosts[column.id] = host
            if !column.isDetail {
                let measure = NSHostingController(rootView: root)
                coordinator.minimums[column.id] = measure.sizeThatFits(in: CGSize(width: 0, height: view.bounds.height)).width
            }
        }
        let ids = columns.map(\.id)
        if ids != coordinator.shown {
            coordinator.shown = ids
            view.arrangedSubviews.forEach { $0.removeFromSuperview() }
            for column in columns {
                if let host = coordinator.hosts[column.id] {
                    view.addArrangedSubview(host)
                }
            }
        }
        coordinator.place(in: view)
        if let view = view as? SidebarSplitView {
            view.toggle = toggleSidebar
            view.isSidebarShown = ids.contains(0)
            DispatchQueue.main.async { SidebarToggle.retitle() }
        }
    }
}

// MARK: - The sidebar command

/// The split view of a NavigationSplitView: `toggleSidebar:` of the responder chain, and what "Toggle Sidebar" finds.
final class SidebarSplitView: NSSplitView {
    var toggle: (() -> Void)?
    var isSidebarShown = true

    @objc func toggleSidebar(_ sender: Any?) {
        toggle?()
    }
}

@MainActor
enum SidebarToggle {
    static let title = "Show Sidebar"

    static func find(in view: NSView) -> SidebarSplitView? {
        if let split = view as? SidebarSplitView { return split }
        for child in view.subviews {
            if let split = find(in: child) { return split }
        }
        return nil
    }

    private static var current: SidebarSplitView? {
        [NSApp.keyWindow, NSApp.mainWindow].compactMap { $0?.contentView }.lazy.compactMap { find(in: $0) }.first
            ?? NSApp.windows.lazy.filter(\.isVisible).compactMap { $0.contentView.flatMap(find) }.first
    }

    static func perform() {
        // our split view first: a window answers toggleSidebar: and does nothing with it
        if let split = current {
            split.toggle?()
        } else {
            NSApp.sendAction(NSSelectorFromString("toggleSidebar:"), to: nil, from: nil)
        }
    }

    /// The menu item says what it will do, as AppKit titles it.
    static func retitle() {
        guard let split = current else { return }
        let title = split.isSidebarShown ? "Hide Sidebar" : "Show Sidebar"
        for menu in (NSApp.mainMenu?.items ?? []).compactMap(\.submenu) {
            for item in menu.items where item.keyEquivalent == "s" && item.title.hasSuffix(" Sidebar") {
                item.title = title
            }
        }
    }
}
#endif
