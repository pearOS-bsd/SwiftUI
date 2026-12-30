//
//  ColorPicker.swift
//  SwiftUI
//
//  Written for pearOS from Apple's declarations: a label and an NSColorWell.

#if os(macOS)

public import CoreGraphics
public import Foundation
public import SwiftUICore
#if os(macOS)
import AppKit
#endif

/// A control used to select a color from the system color picker UI.
public struct ColorPicker<Label>: View where Label: View {
    var label: Label
    var selection: Binding<Color>?
    var cgSelection: Binding<CGColor>?
    var supportsOpacity: Bool

    public init(selection: Binding<Color>, supportsOpacity: Bool = true, @ViewBuilder label: () -> Label) {
        self.label = label()
        self.selection = selection
        self.supportsOpacity = supportsOpacity
    }

    public init(selection: Binding<CGColor>, supportsOpacity: Bool = true, @ViewBuilder label: () -> Label) {
        self.label = label()
        self.cgSelection = selection
        self.supportsOpacity = supportsOpacity
    }

    @MainActor
    @preconcurrency
    public var body: some View {
        LabeledContent {
            #if os(macOS)
            ColorWell(selection: selection, cgSelection: cgSelection, supportsOpacity: supportsOpacity)
                .frame(width: 48, height: 24)
            #endif
        } label: {
            label
        }
    }
}

@available(*, unavailable)
extension ColorPicker: Sendable {}

extension ColorPicker where Label == Text {
    nonisolated public init(_ titleKey: LocalizedStringKey, selection: Binding<Color>, supportsOpacity: Bool = true) {
        self.label = Text(titleKey)
        self.selection = selection
        self.supportsOpacity = supportsOpacity
    }

    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, selection: Binding<Color>, supportsOpacity: Bool = true) where S: StringProtocol {
        self.label = Text(title)
        self.selection = selection
        self.supportsOpacity = supportsOpacity
    }

    nonisolated public init(_ titleKey: LocalizedStringKey, selection: Binding<CGColor>, supportsOpacity: Bool = true) {
        self.label = Text(titleKey)
        self.cgSelection = selection
        self.supportsOpacity = supportsOpacity
    }

    @_disfavoredOverload
    nonisolated public init<S>(_ title: S, selection: Binding<CGColor>, supportsOpacity: Bool = true) where S: StringProtocol {
        self.label = Text(title)
        self.cgSelection = selection
        self.supportsOpacity = supportsOpacity
    }
}

#if os(macOS)
private struct ColorWell: NSViewRepresentable {
    var selection: Binding<Color>?
    var cgSelection: Binding<CGColor>?
    var supportsOpacity: Bool

    final class Coordinator: NSObject {
        var parent: ColorWell?
        var environment = EnvironmentValues()

        @MainActor
        @objc func changed(_ sender: NSColorWell) {
            guard let parent, let color = sender.color.usingColorSpace(.sRGB) else { return }
            parent.cgSelection?.wrappedValue = color.cgColor
            parent.selection?.wrappedValue = Color(
                .sRGB,
                red: Double(color.redComponent),
                green: Double(color.greenComponent),
                blue: Double(color.blueComponent),
                opacity: Double(color.alphaComponent)
            )
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> NSColorWell {
        let well = NSColorWell()
        well.target = context.coordinator
        well.action = #selector(Coordinator.changed(_:))
        return well
    }

    func updateNSView(_ well: NSColorWell, context: Context) {
        context.coordinator.parent = self
        well.isEnabled = context.environment.isEnabled
        if #available(macOS 14.0, *) {
            well.supportsAlpha = supportsOpacity
        }
        let color: NSColor?
        if let cgSelection {
            color = NSColor(cgColor: cgSelection.wrappedValue)
        } else if let selection {
            let resolved = selection.wrappedValue.resolve(in: context.environment)
            color = NSColor(
                srgbRed: CGFloat(resolved.red),
                green: CGFloat(resolved.green),
                blue: CGFloat(resolved.blue),
                alpha: CGFloat(resolved.opacity)
            )
        } else {
            color = nil
        }
        if let color, well.color != color {
            well.color = color
        }
    }
}
#endif

#endif
