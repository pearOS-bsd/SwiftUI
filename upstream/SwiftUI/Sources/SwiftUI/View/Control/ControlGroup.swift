//
//  ControlGroup.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  Declarations are Apple's public interface.  On macOS the buttons of a control
//  group are the segments of one momentary segmented control.  Compared with Apple's in tests/settings.

#if os(macOS)

import AppKit
public import SwiftUICore

// MARK: - ControlGroup

/// A container view that displays semantically related controls in a visually appropriate manner.
@available(SwiftUI_v3_0, *)
public struct ControlGroup<Content>: View where Content: View {
    var content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        ResolvedControlGroup(configuration: ControlGroupStyleConfiguration(content: .init()))
            .viewAlias(ControlGroupStyleConfiguration.Content.self) { content }
    }
}

@available(*, unavailable)
extension ControlGroup: Sendable {}

@available(SwiftUI_v3_0, *)
extension ControlGroup where Content == ControlGroupStyleConfiguration.Content {
    nonisolated public init(_ configuration: ControlGroupStyleConfiguration) {
        self.content = configuration.content
    }
}

// MARK: - ControlGroupStyle

/// The properties of a control group.
@available(SwiftUI_v3_0, *)
@preconcurrency
@MainActor
public protocol ControlGroupStyle {
    associatedtype Body: View

    @ViewBuilder
    func makeBody(configuration: Configuration) -> Body

    typealias Configuration = ControlGroupStyleConfiguration
}

/// The properties of a control group.
@available(SwiftUI_v3_0, *)
public struct ControlGroupStyleConfiguration {
    @MainActor
    @preconcurrency
    public struct Content: ViewAlias {
        init() {}
    }

    public let content: Content
}

@available(*, unavailable)
extension ControlGroupStyleConfiguration: Sendable {}

@available(*, unavailable)
extension ControlGroupStyleConfiguration.Content: Sendable {}

@available(SwiftUI_v3_0, *)
extension View {
    nonisolated public func controlGroupStyle<S>(_ style: S) -> some View where S: ControlGroupStyle {
        modifier(ControlGroupStyleModifier(style: style))
    }
}

struct ResolvedControlGroup: StyleableView {
    var configuration: ControlGroupStyleConfiguration

    static var defaultStyleModifier: ControlGroupStyleModifier<AutomaticControlGroupStyle> {
        ControlGroupStyleModifier(style: AutomaticControlGroupStyle())
    }

    var body: some View {
        _UnaryViewAdaptor(ControlGroup(configuration))
    }
}

struct ControlGroupStyleModifier<Style>: StyleModifier where Style: ControlGroupStyle {
    var style: Style

    func styleBody(configuration: ControlGroupStyleConfiguration) -> Style.Body {
        style.makeBody(configuration: configuration)
    }
}

// MARK: - Styles

/// The default control group style.
@available(SwiftUI_v3_0, *)
public struct AutomaticControlGroupStyle: ControlGroupStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        ControlGroupSegments(content: configuration.content)
    }
}

/// The style of back and forward buttons.
@available(SwiftUI_v3_0, *)
public struct NavigationControlGroupStyle: ControlGroupStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        ControlGroupSegments(content: configuration.content)
    }
}

@available(*, unavailable)
extension AutomaticControlGroupStyle: Sendable {}

@available(*, unavailable)
extension NavigationControlGroupStyle: Sendable {}

@available(SwiftUI_v3_0, *)
extension ControlGroupStyle where Self == AutomaticControlGroupStyle {
    @_alwaysEmitIntoClient
    @MainActor
    @preconcurrency
    public static var automatic: AutomaticControlGroupStyle { .init() }
}

@available(SwiftUI_v3_0, *)
extension ControlGroupStyle where Self == NavigationControlGroupStyle {
    @_alwaysEmitIntoClient
    @MainActor
    @preconcurrency
    public static var navigation: NavigationControlGroupStyle { .init() }
}

// MARK: - ControlGroupSegments

// The buttons are read as platform item lists, as menus read them.
private struct ControlGroupSegments: View {
    var content: ControlGroupStyleConfiguration.Content

    var body: some View {
        PlatformItemListReader(flags: AllPlatformItemListFlags.self) { list in
            SegmentsHost(items: list.items)
                .fixedSize()
        } source: {
            content.buttonStyle(PlatformItemListButtonStyle())
        }
    }
}

private struct SegmentsHost: NSViewRepresentable {
    var items: [PlatformItemList.Item]

    @MainActor
    final class Coordinator: NSObject {
        var items: [PlatformItemList.Item] = []

        @objc func selected(_ sender: NSSegmentedControl) {
            let index = sender.selectedSegment
            if items.indices.contains(index) {
                items[index].selectionBehavior?.onSelect?()
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSSegmentedControl {
        let control = NSSegmentedControl()
        control.trackingMode = .momentary
        control.segmentStyle = .rounded
        control.target = context.coordinator
        control.action = #selector(Coordinator.selected(_:))
        return control
    }

    func updateNSView(_ control: NSSegmentedControl, context: Context) {
        context.coordinator.items = items
        control.segmentCount = items.count
        for (index, item) in items.enumerated() {
            let image = item.namedResolvedImage.flatMap {
                NSImage(systemSymbolName: $0.name, accessibilityDescription: item.text?.string)
            }
            control.setImage(image, forSegment: index)
            control.setLabel(image == nil ? item.text?.string ?? "" : "", forSegment: index)
            control.setEnabled(item.isEnabled && context.environment.isEnabled, forSegment: index)
        }
        control.sizeToFit()
    }
}

#endif
