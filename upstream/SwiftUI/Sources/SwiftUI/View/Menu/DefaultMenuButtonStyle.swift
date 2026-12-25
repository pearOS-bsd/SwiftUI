//
//  DefaultMenuButtonStyle.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(ForSwiftUIOnly)
public import SwiftUICore

// MARK: - DefaultMenuButtonStyle

/// The default menu button style.
@available(iOS, unavailable)
@available(macOS, introduced: 10.15, deprecated: 100000.0, message: "Use `menuStyle(.automatic)` instead.")
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct DefaultMenuButtonStyle: MenuButtonStyle {
    public init() {
        _swiftUIEmptyStub()
    }

    public func _body(configuration: _Configuration) -> some View {
        ResolvedMenuButton(configuration: configuration)
            .modifier(
                MenuButtonStyleWriter(style: _TexturedPullDownMenuButtonStyle())
                    .requiring(ToolbarStyleContext.self)
            )
            .menuButtonStyle(PullDownMenuButtonStyle())
    }
}

@available(*, unavailable)
extension DefaultMenuButtonStyle: Sendable {}
