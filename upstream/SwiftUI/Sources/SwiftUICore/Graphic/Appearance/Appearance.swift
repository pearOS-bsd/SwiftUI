//
//  Appearance.swift
//  SwiftUICore
//
//  Audited for 6.5.4
//  Status: Complete
//  ID: 1A9A53F98573644BA5D4D23074F52071 (SwiftUICore)

#if os(macOS)

import Foundation

// MARK: - Appearance

package struct Appearance: Hashable {
    private var provider: any AppearanceBoxBase

    package init<P>(provider: P) where P: AppearanceProvider {
        self.provider = AppearanceBox(provider)
    }

    package func resolve(in environment: EnvironmentValues) -> any _ResolvedAppearance {
        provider.resolve(in: environment)
    }

    package func hash(into hasher: inout Hasher) {
        provider.hash(into: &hasher)
    }

    package static func == (lhs: Appearance, rhs: Appearance) -> Bool {
        lhs.provider.isEqual(to: rhs.provider)
    }
}

package protocol AppearanceProvider: Hashable {
    func resolve(in environment: EnvironmentValues) -> any _ResolvedAppearance
}

private protocol AppearanceBoxBase: AnyObject {
    func resolve(in environment: EnvironmentValues) -> any _ResolvedAppearance

    func hash(into hasher: inout Hasher)

    func isEqual(to other: any AppearanceBoxBase) -> Bool
}

private final class AppearanceBox<P>: AppearanceBoxBase where P: AppearanceProvider {
    let provider: P

    init(_ provider: P) {
        self.provider = provider
    }

    func resolve(in environment: EnvironmentValues) -> any _ResolvedAppearance {
        provider.resolve(in: environment)
    }

    func hash(into hasher: inout Hasher) {
        provider.hash(into: &hasher)
    }

    func isEqual(to other: any AppearanceBoxBase) -> Bool {
        guard let other = other as? AppearanceBox<P> else {
            return false
        }
        return provider == other.provider
    }
}

// MARK: - _ResolvedAppearance

package protocol _ResolvedAppearance {
    func asset<K>(
        for key: K,
        accentColor: @autoclosure () -> Color.Resolved
    ) -> K.AssetType? where K: AppearanceAssetKey

    func containsAsset<K>(for key: K) -> Bool where K: AppearanceAssetKey

    func isEqual(to other: any _ResolvedAppearance) -> Bool

    func hash(into hasher: inout Hasher)
}

extension _ResolvedAppearance {
    package func asset<K>(for key: K) -> K.AssetType? where K: AppearanceAssetKey {
        asset(for: key, accentColor: Color.Resolved.blue)
    }

    package func containsAsset<K>(for key: K) -> Bool where K: AppearanceAssetKey {
        asset(for: key) != nil
    }
}

package protocol AppearanceAssetKey {
    associatedtype AssetType
}

extension EnvironmentValues {
    package func appearance(allowsVibrantBlending: Bool?) -> any _ResolvedAppearance {
        let allowsVibrantBlending = allowsVibrantBlending ?? self.allowsVibrantBlending
        #if SWIFTUI_LINK_COREUI
        if isInTouchBar {
            return CatalogAppearance.touchBar
        }
        var appearances = [CatalogAppearance.base]
        func append(_ appearance: CatalogAppearance?, graphite: CatalogAppearance?) {
            if let appearance {
                appearances.append(appearance)
            }
            if systemAccentValue == .graphite, let graphite {
                appearances.append(graphite)
            }
        }
        switch colorScheme {
        case .light:
            append(.light, graphite: .lightGraphite)
            if colorSchemeContrast == .increased {
                append(.axLight, graphite: .axLightGraphite)
            }
            if backgroundMaterial != nil {
                append(.fauxVibrantLight, graphite: .fauxVibrantLightGraphite)
                if allowsVibrantBlending {
                    append(.vibrantLight, graphite: .vibrantLightGraphite)
                }
                if colorSchemeContrast == .increased {
                    append(.axLight, graphite: .axLightGraphite)
                    append(.axVibrantLight, graphite: .axVibrantLightGraphite)
                }
            }
        case .dark:
            append(.dark, graphite: .darkGraphite)
            if colorSchemeContrast == .increased {
                append(.axDark, graphite: .axDarkGraphite)
            }
            if backgroundMaterial != nil {
                append(.fauxVibrantDark, graphite: .fauxVibrantDarkGraphite)
                if allowsVibrantBlending {
                    append(.vibrantDark, graphite: .vibrantDarkGraphite)
                }
                if colorSchemeContrast == .increased {
                    append(.axDark, graphite: .axDarkGraphite)
                    append(.axVibrantDark, graphite: .axVibrantDarkGraphite)
                }
            }
        }
        return _ResolvedCompositeAppearance(appearances)
        #elseif os(macOS)
        return SystemColorAppearance(
            isDark: colorScheme == .dark,
            increasedContrast: colorSchemeContrast == .increased
        )
        #else
        _swiftUIPlatformUnimplementedFailure()
        #endif
    }
}

#if !SWIFTUI_LINK_COREUI && os(macOS)
/// Without CoreUI the catalog colors are asked of AppKit, whose `NSColor` class methods carry the catalog names.
/// Only colors are answered: there are no material assets.  Reached through the Objective-C runtime, as this
/// module does not import AppKit.
package struct SystemColorAppearance: _ResolvedAppearance, Hashable {
    var isDark: Bool
    var increasedContrast: Bool

    package func asset<K>(
        for key: K,
        accentColor: @autoclosure () -> Color.Resolved
    ) -> K.AssetType? where K: AppearanceAssetKey {
        guard let name = key as? CoreUISystemCatalogColorName,
              let color = resolve(name.rawValue)
        else {
            return nil
        }
        let asset: CoreUISystemCatalogColorName.AssetType = (color, .normal)
        return asset as? K.AssetType
    }

    private func object(_ target: AnyObject, _ selector: String, _ argument: AnyObject? = nil) -> AnyObject? {
        let selector = NSSelectorFromString(selector)
        guard target.responds(to: selector) else { return nil }
        if let argument {
            return target.perform(selector, with: argument)?.takeUnretainedValue()
        }
        return target.perform(selector)?.takeUnretainedValue()
    }

    private func resolve(_ name: String) -> Color.Resolved? {
        guard let colorClass = NSClassFromString("NSColor") as AnyObject?,
              let appearanceClass = NSClassFromString("NSAppearance") as AnyObject?,
              let spaceClass = NSClassFromString("NSColorSpace") as AnyObject?
        else {
            return nil
        }
        let appearanceName = switch (isDark, increasedContrast) {
        case (false, false): "NSAppearanceNameAqua"
        case (true, false): "NSAppearanceNameDarkAqua"
        case (false, true): "NSAppearanceNameAccessibilityHighContrastAqua"
        case (true, true): "NSAppearanceNameAccessibilityHighContrastDarkAqua"
        }
        let previous = object(appearanceClass, "currentAppearance")
        if let appearance = object(appearanceClass, "appearanceNamed:", appearanceName as NSString) {
            _ = object(appearanceClass, "setCurrentAppearance:", appearance)
        }
        defer { _ = object(appearanceClass, "setCurrentAppearance:", previous) }
        guard let dynamic = object(colorClass, name),
              let space = object(spaceClass, "sRGBColorSpace"),
              let color = object(dynamic, "colorUsingColorSpace:", space) as? NSObject
        else {
            return nil
        }
        // Key-value coding answers CGFloat properties, not CGColor.
        func component(_ key: String) -> Float {
            Float((color.value(forKey: key) as? Double) ?? 0)
        }
        return Color.Resolved(
            red: component("redComponent"),
            green: component("greenComponent"),
            blue: component("blueComponent"),
            opacity: component("alphaComponent")
        )
    }

    package func isEqual(to other: any _ResolvedAppearance) -> Bool {
        other as? SystemColorAppearance == self
    }
}
#endif

#endif
