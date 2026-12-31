//
//  PlatformEnvironmentValues.swift
//  SwiftUICore
//
//  What AppKit sets and reads in the environment of its SwiftUI backed
//  controls, and the colour it makes from an `NSColor`. Apple declares these
//  in extensions: tools/pack-framework.sh exports their names marked so.

public import Foundation

private struct DefaultAccentColorOverrideKey: EnvironmentKey {
    static var defaultValue: Color? { nil }
}

private struct LowPowerModeKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

private struct WindowBackgroundOpaqueKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

private struct BackgroundGroupLevelKey: EnvironmentKey {
    static var defaultValue: Int { 0 }
}

private struct GlassColorSchemeKey: EnvironmentKey {
    static var defaultValue: ColorScheme? { nil }
}

private struct GlassFrostKey: EnvironmentKey {
    static var defaultValue: _Glass.Frost { .automatic }
}

private struct GlassDiffusionKey: EnvironmentKey {
    static var defaultValue: _Glass.Diffusion { .automatic }
}

@available(SwiftUI_v1_0, *)
extension EnvironmentValues {
    public var _defaultAccentColor: Color? {
        get { self[DefaultAccentColorOverrideKey.self] ?? defaultAccentColor }
        set { self[DefaultAccentColorOverrideKey.self] = newValue }
    }

    public var isLowPowerModeEnabled: Bool {
        get { self[LowPowerModeKey.self] }
        set { self[LowPowerModeKey.self] = newValue }
    }

    public var windowBackgroundIsOpaque: Bool {
        get { self[WindowBackgroundOpaqueKey.self] }
        set { self[WindowBackgroundOpaqueKey.self] = newValue }
    }

    public var backgroundGroupLevel: Int {
        get { self[BackgroundGroupLevelKey.self] }
        set { self[BackgroundGroupLevelKey.self] = newValue }
    }

    public var glassColorScheme: ColorScheme? {
        get { self[GlassColorSchemeKey.self] }
        set { self[GlassColorSchemeKey.self] = newValue }
    }

    public var glassFrost: _Glass.Frost {
        get { self[GlassFrostKey.self] }
        set { self[GlassFrostKey.self] = newValue }
    }

    public var glassDiffusion: _Glass.Diffusion {
        get { self[GlassDiffusionKey.self] }
        set { self[GlassDiffusionKey.self] = newValue }
    }

    public func isIdentical(to other: EnvironmentValues) -> Bool {
        plist.isIdentical(to: other.plist)
    }

    public mutating func override(with other: EnvironmentValues) {
        var merged = plist
        merged.override(with: other.plist)
        self = EnvironmentValues(merged)
    }
}

// MARK: - Color + platform colour

private struct PlatformColorProvider: ColorProvider {
    var color: NSObject
    var definition: PlatformColorDefinition.Type

    func resolve(in environment: EnvironmentValues) -> Color.Resolved {
        definition.resolvedColor(color, environment: environment) ?? Color.clear.resolve(in: environment)
    }

    static func == (lhs: PlatformColorProvider, rhs: PlatformColorProvider) -> Bool {
        lhs.color == rhs.color && lhs.definition == rhs.definition
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(color)
        hasher.combine(ObjectIdentifier(definition))
    }
}

@available(SwiftUI_v1_0, *)
extension Color {
    public init(_platformColor color: any (NSObject & NSSecureCoding), definition: PlatformColorDefinition.Type) {
        self.init(provider: PlatformColorProvider(color: color as NSObject, definition: definition))
    }
}
