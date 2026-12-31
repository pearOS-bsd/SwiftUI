//
//  TabView.swift
//  SwiftUI
//
//  pearOS (BSD-2-Clause). TabView on NSTabView. Declarations follow Apple's
//  public interface.
//
//  Gaps: no Tab / TabContentBuilder, no tab view styles, no badges; a tab shows
//  the first Text of its label as the title.

#if os(macOS)
import AppKit
public import SwiftUICore

// MARK: - tabItem

struct TabItemTraitKey: _ViewTraitKey {
    static var defaultValue: Text? { nil }
}

/// The first Text found in a label (a Text, a Label, or a tuple with one).
private func firstText(in value: Any, depth: Int = 0) -> Text? {
    if let text = value as? Text { return text }
    guard depth < 6 else { return nil }
    for child in Mirror(reflecting: value).children {
        if let text = firstText(in: child.value, depth: depth + 1) { return text }
    }
    return nil
}

@available(SwiftUI_v1_0, *)
extension View {
    nonisolated public func tabItem<V>(@ViewBuilder _ label: () -> V) -> some View where V: View {
        _trait(TabItemTraitKey.self, firstText(in: label()))
    }
}

// MARK: - TabView

/// A view that switches between multiple child views using tabs.
@available(SwiftUI_v1_0, *)
public struct TabView<SelectionValue, Content>: View where SelectionValue: Hashable, Content: View {
    var selection: Binding<SelectionValue>?
    nonisolated(unsafe) var content: Content

    @State private var index = 0

    public init(selection: Binding<SelectionValue>?, @ViewBuilder content: () -> Content) {
        self.selection = selection
        self.content = content()
    }

    public var body: some View {
        _VariadicView.Tree(TabViewRoot(selection: selection, index: $index)) { content }
    }
}

@available(*, unavailable)
extension TabView: Sendable {}

@available(SwiftUI_v1_0, *)
extension TabView where SelectionValue == Int {
    nonisolated public init(@ViewBuilder content: () -> Content) {
        selection = nil
        self.content = content()
    }
}

// MARK: - TabViewRoot

private struct TabViewRoot<SelectionValue>: _VariadicView.UnaryViewRoot where SelectionValue: Hashable {
    var selection: Binding<SelectionValue>?
    var index: Binding<Int>

    func tag(of child: _VariadicView.Children.Element) -> SelectionValue? {
        if case let .tagged(value) = child[TagValueTraitKey<SelectionValue>.self] {
            return value
        }
        return nil
    }

    func body(children: _VariadicView.Children) -> some View {
        let tags = children.map { tag(of: $0) }
        let selected = selection.flatMap { selection in
            tags.firstIndex { $0 == selection.wrappedValue }
        } ?? index.wrappedValue
        return PlatformTabView(
            tabs: children.map { .init(title: $0[TabItemTraitKey.self], view: AnyView($0)) },
            selected: selected
        ) { newIndex in
            index.wrappedValue = newIndex
            if let selection, tags.indices.contains(newIndex), let tag = tags[newIndex] {
                selection.wrappedValue = tag
            }
        }
    }
}

// MARK: - PlatformTabView

private struct PlatformTabView: NSViewRepresentable {
    struct Page {
        var title: Text?
        var view: AnyView
    }

    var tabs: [Page]
    var selected: Int
    var onSelect: (Int) -> Void

    final class Coordinator: NSObject, NSTabViewDelegate {
        var onSelect: (Int) -> Void = { _ in }
        var updating = false

        func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
            guard !updating, let tabViewItem else { return }
            onSelect(tabView.indexOfTabViewItem(tabViewItem))
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSTabView {
        let view = NSTabView()
        view.delegate = context.coordinator
        return view
    }

    func updateNSView(_ view: NSTabView, context: Context) {
        let coordinator = context.coordinator
        coordinator.onSelect = onSelect
        coordinator.updating = true
        defer { coordinator.updating = false }

        while view.numberOfTabViewItems > tabs.count {
            view.removeTabViewItem(view.tabViewItem(at: view.numberOfTabViewItems - 1))
        }
        let environment = context.environment
        for (i, tab) in tabs.enumerated() {
            let root = AnyView(tab.view.environment(\.self, environment))
            let item: NSTabViewItem
            if i < view.numberOfTabViewItems {
                item = view.tabViewItem(at: i)
            } else {
                item = NSTabViewItem(identifier: i)
                view.addTabViewItem(item)
            }
            item.label = tab.title?._resolveText(in: environment) ?? ""
            if let host = item.view as? NSHostingView<AnyView> {
                host.rootView = root
            } else {
                item.view = NSHostingView(rootView: root)
            }
        }
        if tabs.indices.contains(selected) {
            view.selectTabViewItem(at: selected)
        }
    }
}
#endif
