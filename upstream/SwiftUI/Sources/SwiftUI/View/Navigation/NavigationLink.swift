//
//  NavigationLink.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//
//  Modified for pearOS: NavigationLink inside a NavigationStack. Declarations
//  follow Apple's public interface. Gap: links do not drive the detail column
//  of a NavigationSplitView.

public import SwiftUICore

// MARK: - NavigationLink

/// A view that controls a navigation presentation.
@available(SwiftUI_v1_0, *)
public struct NavigationLink<Label, Destination>: View where Label: View, Destination: View {
    var label: Label
    var value: AnyHashable?
    var destination: Destination?

    @Environment(\.navigationStackContext) private var context
    @Namespace private var id

    public init(@ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label) {
        self.label = label()
        self.destination = destination()
    }

    public init(destination: Destination, @ViewBuilder label: () -> Label) {
        self.label = label()
        self.destination = destination
    }

    init(label: Label, value: AnyHashable?) {
        self.label = label
        self.value = value
    }

    public var body: some View {
        Button {
            if let value {
                context?.push(value)
            } else if let destination {
                context?.push(AnyHashable(NavigationViewDestination(id: id, view: AnyView(destination))))
            }
        } label: {
            label
        }
        .disabled(value == nil && destination == nil)
    }
}

@available(*, unavailable)
extension NavigationLink: Sendable {}

@available(SwiftUI_v4_0, *)
extension NavigationLink where Destination == Never {
    public init<P>(value: P?, @ViewBuilder label: () -> Label) where P: Hashable {
        self.label = label()
        self.value = value.map { AnyHashable($0) }
    }

    public init<P>(_ titleKey: LocalizedStringKey, value: P?) where Label == Text, P: Hashable {
        self.init(value: value) { Text(titleKey) }
    }

    @_disfavoredOverload
    public init<S, P>(_ title: S, value: P?) where Label == Text, S: StringProtocol, P: Hashable {
        self.init(value: value) { Text(title) }
    }
}

@available(SwiftUI_v1_0, *)
extension NavigationLink where Label == Text {
    public init(_ titleKey: LocalizedStringKey, @ViewBuilder destination: () -> Destination) {
        self.init(destination: destination) { Text(titleKey) }
    }

    @_disfavoredOverload
    public init<S>(_ title: S, @ViewBuilder destination: () -> Destination) where S: StringProtocol {
        self.init(destination: destination) { Text(title) }
    }
}

// MARK: - NavigationButtonInput

struct NavigationButtonInput: ViewInputBoolFlag {}
