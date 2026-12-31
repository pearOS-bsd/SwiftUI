//
//  SDFLayerFactory.swift
//  SwiftUICore
//
//  Written for pearOS (BSD-2-Clause).  The distance field layers of a material (Liquid Glass) as the Core Animation
//  layers the window server draws.  The tree is the one Apple's SwiftUICore of macOS 26.7.2 makes for the glass of a
//  toolbar capsule (read from the live layers): a CABackdropLayer with the glassBackground filter, under it a
//  CASDFLayer whose CASDFElementLayer is the shape; fills and highlights are layers above it.

#if canImport(QuartzCore) && canImport(ObjectiveC)

import Foundation
import OpenQuartzCoreShims

@available(SwiftUI_v6_0, *)
struct SDFLayerFactory: PlatformLayerFactory {
    var root: Material.Layer.SDFLayer

    var cornerRadius: CGFloat

    var viewType: any Any.Type { SDFLayerFactory.self }

    var platformLayerType: CALayer.Type { CALayer.self }

    func renderPlatformLayer(in ctx: GraphicsContext, size: CGSize, renderer: DisplayList.GraphicsRenderer) {}

    func updatePlatformLayer(_ layer: CALayer) {
        var builder = Builder(bounds: CGRect(origin: .zero, size: layer.bounds.size), cornerRadius: cornerRadius)
        layer.sublayers = builder.layers(for: root)
    }

    private struct Builder: CAFilterContext {
        var bounds: CGRect
        var cornerRadius: CGFloat

        /// The shape the glass filter reads is the sublayer of this name.
        func sdfSublayerName(at index: Int) -> String {
            "@\(index)"
        }

        private func sized(_ layer: CALayer) -> CALayer {
            layer.anchorPoint = .zero
            layer.bounds = bounds
            layer.position = .zero
            // The item's layer is resized without a new update (a sidebar that settles on its width).
            layer.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
            return layer
        }

        private func make(_ name: String) -> CALayer {
            sized(((NSClassFromString(name) as? CALayer.Type) ?? CALayer.self).init())
        }

        private func effect(_ name: String, _ values: [String: Any]) -> NSObject? {
            guard let type = NSClassFromString(name) as? NSObject.Type else { return nil }
            let effect = type.init()
            for (key, value) in values {
                let setter = "set" + key.prefix(1).uppercased() + key.dropFirst() + ":"
                if effect.responds(to: NSSelectorFromString(setter)) {
                    effect.setValue(value, forKey: key)
                }
            }
            return effect
        }

        /// A CASDFLayer holding the shape, with what it draws from the shape's distance.
        private func shape(_ effect: NSObject?) -> CALayer {
            let layer = make("CASDFLayer")
            layer.name = sdfSublayerName(at: 0)
            let element = make("CASDFElementLayer")
            element.cornerRadius = cornerRadius
            element.setValue("continuous", forKey: "cornerCurve")
            layer.addSublayer(element)
            if let effect {
                layer.setValue(effect, forKey: "effect")
            }
            return layer
        }

        private func fill(_ color: Color.Resolved, inset: CGFloat) -> CALayer {
            let layer = sized(CALayer())
            layer.bounds = bounds.insetBy(dx: inset, dy: inset)
            layer.position = CGPoint(x: inset, y: inset)
            layer.cornerRadius = max(cornerRadius - inset, 0)
            layer.setValue("continuous", forKey: "cornerCurve")
            layer.backgroundColor = color.cgColor
            return layer
        }

        mutating func layers(for layer: Material.Layer.SDFLayer) -> [CALayer] {
            switch layer.contents {
            case let .fill(value):
                return [fill(value.color, inset: value.inset)]
            case let .stroke(value):
                let border = fill(value.color, inset: value.inset)
                border.backgroundColor = nil
                border.borderColor = value.color.cgColor
                border.borderWidth = value.lineWidth
                return [border]
            case let .shadow(value):
                guard !value.isInverted else { return [] }
                let shadow = fill(value.color, inset: value.inset)
                shadow.backgroundColor = nil
                shadow.shadowColor = value.color.cgColor
                shadow.shadowOpacity = 1
                shadow.shadowRadius = value.radius
                shadow.shadowOffset = value.offset
                shadow.shadowPath = CGPath(
                    roundedRect: shadow.bounds,
                    cornerWidth: min(shadow.cornerRadius, shadow.bounds.width / 2),
                    cornerHeight: min(shadow.cornerRadius, shadow.bounds.height / 2),
                    transform: nil
                )
                return [shadow]
            case let .glassKeyFillHighlight(value):
                return [shape(effect("CASDFKeyFillHighlightEffect", [
                    "keyColor": value.keyColor.base.cgColor,
                    "keyHeight": value.keyHeight,
                    "keyAngle": value.keyAngle.radians,
                    "keySpread": value.keySpread.radians,
                    "keyAmount": value.keyAmount,
                    "fillColor": value.fillColor.base.cgColor,
                    "fillHeight": value.fillHeight,
                    "fillAngle": value.fillAngle.radians,
                    "fillSpread": value.fillSpread.radians,
                    "fillAmount": value.fillAmount,
                    "curvature": value.curvature,
                ]))]
            case let .outputSDF(value):
                return [shape(effect("CASDFOutputEffect", [
                    "minimum": value.range.lowerBound,
                    "maximum": value.range.upperBound,
                ]))]
            case let .mask(value):
                return layers(for: value.content)
            case let .group(group):
                return layers(for: group)
            // The next three: the effect classes of QuartzCore and their property names (macOS 26.7.2).  Which field of
            // Apple's value goes to which property is read from the names only, not from Apple's live layers, and the
            // pearOS window server does not draw these effects yet.
            case let .gradient(value):
                return [shape(effect("CASDFGradientEffect", [
                    "colors": value.colors.map(\.cgColor),
                    "distances": value.distances,
                ]))]
            case let .glassHighlight(value):
                return [shape(effect("CASDFGlassHighlightEffect", [
                    "color": value.color.cgColor,
                    "height": value.height,
                    "angle": value.angle.radians,
                    "spread": value.spread.radians,
                    "amount": value.amount,
                    "curvature": value.curvature,
                ]))]
            case let .glassDisplacement(value):
                return [shape(effect("CASDFGlassDisplacementEffect", [
                    "height": value.height,
                    "curvature": value.curvature,
                    "angle": value.angle.radians,
                    "maskOffset": value.maskInset,
                ]))]
            case .customFill:
                // Not drawn: the provider renders it with shaders of its own.
                return []
            }
        }

        private mutating func layers(for group: Material.Layer.SDFLayer.Contents.Group) -> [CALayer] {
            var children: [CALayer] = []
            for member in group.layers where member.opacity > 0 {
                let made = layers(for: member.layer)
                for child in made {
                    child.opacity *= member.opacity
                }
                children += made
            }
            guard case let .backdropLayer(options) = group.type else {
                return children
            }
            let backdrop = make("CABackdropLayer")
            backdrop.name = sdfSublayerName(at: 0)
            backdrop.setValue(CGFloat(options.scale), forKey: "scale")
            backdrop.setValue(options.captureOnly, forKey: "captureOnly")
            backdrop.setValue(options.allowsWindowServerAware, forKey: "windowServerAware")
            var margin: CGFloat = 0
            backdrop.filters = group.filters.compactMap { filter -> Any? in
                guard case let .caFilter(provider) = filter.contents else { return nil }
                margin = max(margin, provider.sdfBackdropMargin)
                return provider.resolve(in: self)
            }
            backdrop.setValue(margin, forKey: "marginWidth")
            children.forEach(backdrop.addSublayer)
            return [backdrop]
        }
    }
}

#endif
