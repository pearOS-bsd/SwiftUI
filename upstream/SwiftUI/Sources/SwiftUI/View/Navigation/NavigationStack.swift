//
//  NavigationStack.swift
//  SwiftUI
//
//  pearOS (BSD-2-Clause). NavigationStack and navigationDestination.
//
//  Gaps: the back button is drawn inside the stack (Apple puts it in the window
//  toolbar), there is no transition, and navigationDestination(isPresented:) and
//  navigationDestination(item:) are missing.

#if SWIFTUI_OPENCOMBINE
import OpenCombine
#else
import Combine
#endif
public import SwiftUICore

// MARK: - NavigationStackContext

/// What a NavigationStack offers to the views inside it.
@MainActor
final class NavigationStackContext: ObservableObject {
    private(set) var destinations: [ObjectIdentifier: (AnyHashable) -> AnyView] = [:]
    var push: (AnyHashable) -> Void = { _ in }

    func register(_ type: ObjectIdentifier, _ make: @escaping (AnyHashable) -> AnyView) {
        let isNew = destinations[type] == nil
        destinations[type] = make
        // Destinations register while the views update; a path that already
        // holds values of a new type needs one more update of the stack.
        if isNew {
            Task { @MainActor in self.objectWillChange.send() }
        }
    }
}

struct NavigationStackContextKey: EnvironmentKey {
    static var defaultValue: NavigationStackContext? { nil }
}

extension EnvironmentValues {
    var navigationStackContext: NavigationStackContext? {
        get { self[NavigationStackContextKey.self] }
        set { self[NavigationStackContextKey.self] = newValue }
    }
}

/// The destination of a NavigationLink that was given a view, not a value.
struct NavigationViewDestination: Hashable {
    let id: Namespace.ID
    let view: AnyView

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.id == rhs.id }

    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

// MARK: - NavigationStack

/// A view that displays a root view and lets you present more views over it.
@available(SwiftUI_v4_0, *)
public struct NavigationStack<Data, Root>: View where Root: View {
    var root: Root
    /// The bound path, as type-erased values; nil when the stack owns it.
    var path: Binding<[AnyHashable]>?

    @State private var ownPath: [AnyHashable] = []
    /// Destinations given directly as views; they sit above the data path.
    @State private var viewPath: [AnyHashable] = []
    @StateObject private var context = NavigationStackContext()

    public init(@ViewBuilder root: () -> Root) where Data == NavigationPath {
        self.root = root()
        path = nil
    }

    public init(path: Binding<NavigationPath>, @ViewBuilder root: () -> Root) where Data == NavigationPath {
        self.root = root()
        self.path = Binding(
            get: { path.wrappedValue.elements },
            set: { path.wrappedValue.elements = $0 }
        )
    }

    public init(path: Binding<Data>, @ViewBuilder root: () -> Root)
        where Data: MutableCollection, Data: RandomAccessCollection, Data: RangeReplaceableCollection, Data.Element: Hashable {
        self.root = root()
        self.path = Binding(
            get: { path.wrappedValue.map { AnyHashable($0) } },
            set: { path.wrappedValue = Data($0.compactMap { $0.base as? Data.Element }) }
        )
    }

    private var values: [AnyHashable] {
        (path?.wrappedValue ?? ownPath) + viewPath
    }

    private func push(_ value: AnyHashable) {
        if value.base is NavigationViewDestination || !viewPath.isEmpty {
            viewPath.append(value)
        } else if let path {
            path.wrappedValue.append(value)
        } else {
            ownPath.append(value)
        }
    }

    private func pop() {
        if !viewPath.isEmpty {
            viewPath.removeLast()
        } else if let path {
            if !path.wrappedValue.isEmpty { path.wrappedValue.removeLast() }
        } else if !ownPath.isEmpty {
            ownPath.removeLast()
        }
    }

    private func destination(for value: AnyHashable) -> AnyView {
        if let direct = value.base as? NavigationViewDestination {
            return direct.view
        }
        if let make = context.destinations[ObjectIdentifier(type(of: value.base))] {
            return make(value)
        }
        return AnyView(EmptyView())
    }

    public var body: some View {
        context.push = push
        let values = values
        return ZStack(alignment: .topLeading) {
            // The root stays in the hierarchy so that it keeps its state.
            root
                .opacity(values.isEmpty ? 1 : 0)
                .allowsHitTesting(values.isEmpty)
            if let top = values.last {
                VStack(alignment: .leading, spacing: 0) {
                    Button("\u{2039} Back") { pop() }
                        .padding(6)
                    destination(for: top)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .id(values.count)
            }
        }
        .environment(\.navigationStackContext, context)
    }
}

@available(*, unavailable)
extension NavigationStack: Sendable {}

// MARK: - navigationDestination

struct NavigationDestinationModifier<D, C>: ViewModifier where D: Hashable, C: View {
    var destination: (D) -> C
    @Environment(\.navigationStackContext) private var context

    func body(content: Content) -> some View {
        context?.register(ObjectIdentifier(D.self)) { value in
            if let value = value.base as? D {
                return AnyView(destination(value))
            }
            return AnyView(EmptyView())
        }
        // The result must differ from `content`: SwiftUI never calls the body
        // of a modifier whose body type is its content (seen on macOS 26.7).
        return content.environment(\.navigationStackContext, context)
    }
}

@available(SwiftUI_v4_0, *)
extension View {
    nonisolated public func navigationDestination<D, C>(
        for data: D.Type,
        @ViewBuilder destination: @escaping (D) -> C
    ) -> some View where D: Hashable, C: View {
        modifier(NavigationDestinationModifier(destination: destination))
    }
}

// MARK: - navigationTitle

@available(SwiftUI_v2_0, *)
extension View {
    nonisolated public func navigationTitle(_ title: Text) -> some View {
        preference(key: NavigationTitleKey.self, value: NavigationTitleStorage(title: title))
    }

    nonisolated public func navigationTitle(_ titleKey: LocalizedStringKey) -> some View {
        navigationTitle(Text(titleKey))
    }

    @_disfavoredOverload
    nonisolated public func navigationTitle<S>(_ title: S) -> some View where S: StringProtocol {
        navigationTitle(Text(title))
    }
}
