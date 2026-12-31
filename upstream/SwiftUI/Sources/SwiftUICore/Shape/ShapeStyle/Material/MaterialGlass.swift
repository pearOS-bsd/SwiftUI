//
//  MaterialGlass.swift
//  SwiftUICore
//
//  Written for pearOS (BSD-2-Clause).  Private glass materials that cache frameworks ask for.  They draw as the
//  regular material: there is no glass shader behind a material yet.

@available(SwiftUI_v3_0, *)
@_originallyDefinedIn(module: "SwiftUI", macOS 26.0)
extension Material {
    public struct _GlassVariant: Sendable {
        var name: String
        var displayAngleHighlighted = false

        public static var regular: _GlassVariant { .init(name: "regular") }
        public static var controlCenter: _GlassVariant { .init(name: "controlCenter") }
        public static var monogram: _GlassVariant { .init(name: "monogram") }

        public func highlightsDisplayAngle(_ highlights: Bool) -> _GlassVariant {
            var variant = self
            variant.displayAngleHighlighted = highlights
            return variant
        }
    }

    public static func _glass(_ variant: _GlassVariant) -> Material {
        .regular
    }

    public static var _experimentalGlass: Material {
        .regular
    }
}
