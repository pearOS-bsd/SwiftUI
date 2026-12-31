//
//  SystemSymbol.swift
//  SwiftUICore
//
//  pearOS: system symbols in a build that does not link CoreUI.  The same catalogue and the same CoreUI calls as
//  Apple's SwiftUI (CoreGlyphs.bundle, namedVectorGlyphWithName:...), reached through the Objective-C runtime.

#if !SWIFTUI_LINK_COREUI && canImport(Darwin)
import CoreGraphics
import Foundation
import ObjectiveC

private typealias LookupFn = @convention(c) (
    AnyObject, Selector, NSString, Double, Int, Int, Int, Int, Double, NSString?, NSLocale?
) -> Unmanaged<AnyObject>?
private typealias DoubleFn = @convention(c) (AnyObject, Selector) -> Double
private typealias ImageFn = @convention(c) (AnyObject, Selector) -> Unmanaged<CGImage>?

// The method's implementation, not objc_msgSend: a CGRect comes back through memory and Swift calls it correctly.
private func method<T>(_ object: AnyObject, _ name: String, as _: T.Type) -> (T, Selector)? {
    let selector = NSSelectorFromString(name)
    guard let cls = object_getClass(object), class_respondsToSelector(cls, selector),
          let imp = class_getMethodImplementation(cls, selector) else { return nil }
    return (unsafeBitCast(imp, to: T.self), selector)
}

private func rect(_ glyph: AnyObject, _ name: String) -> CGRect {
    guard let value = (glyph as? NSObject)?.value(forKey: name) as? NSValue else { return .zero }
    var result = CGRect.zero
    value.getValue(&result, size: MemoryLayout<CGRect>.size)
    return result
}

private func number(_ glyph: AnyObject, _ name: String) -> CGFloat {
    guard let (fn, selector) = method(glyph, name, as: DoubleFn.self) else { return 0 }
    return CGFloat(fn(glyph, selector))
}

private func catalog(named name: String) -> AnyObject? {
    _ = dlopen("/System/Library/PrivateFrameworks/CoreUI.framework/CoreUI", RTLD_LAZY)
    let selector = NSSelectorFromString("defaultUICatalogForBundle:")
    guard let cls = NSClassFromString("CUICatalog") as AnyObject?,
          let bundle = Bundle(path: "/System/Library/CoreServices/\(name).bundle") else { return nil }
    return cls.perform(selector, with: bundle)?.takeUnretainedValue()
}

// The catalogues of the named images of other bundles (Assets.car), one for each bundle.
private nonisolated(unsafe) var bundleCatalogs: [String: AnyObject] = [:]
private let bundleCatalogLock = NSLock()

private func catalog(of bundle: Bundle) -> AnyObject? {
    bundleCatalogLock.lock()
    defer { bundleCatalogLock.unlock() }
    if let catalog = bundleCatalogs[bundle.bundlePath] { return catalog }
    _ = dlopen("/System/Library/PrivateFrameworks/CoreUI.framework/CoreUI", RTLD_LAZY)
    let selector = NSSelectorFromString("defaultUICatalogForBundle:")
    guard let cls = NSClassFromString("CUICatalog") as AnyObject?,
          let catalog = cls.perform(selector, with: bundle)?.takeUnretainedValue()
    else { return nil }
    bundleCatalogs[bundle.bundlePath] = catalog
    return catalog
}

// Immutable after initialisation.
private nonisolated(unsafe) let publicCatalog = catalog(named: "CoreGlyphs")
private nonisolated(unsafe) let privateCatalog = catalog(named: "CoreGlyphsPrivate")

/// CUIThemeSchemaEffectWeight of the glyphs: 1 (ultra light) ... 4 (regular) ... 9 (black).
private func glyphWeight(_ weight: CGFloat) -> Int {
    let weights: [CGFloat] = [-0.8, -0.6, -0.4, 0, 0.23, 0.3, 0.4, 0.56, 0.62]
    return weights.indices.min { abs(weights[$0] - weight) < abs(weights[$1] - weight) }! + 1
}

// CoreUI gives a gray and alpha bitmap (16 bits a pixel).  pearOS' window server composites only 32 bit layer contents,
// so the layer gets the same pixels in RGBA.
private func rgba(_ image: CGImage) -> CGImage? {
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
          let context = CGContext(
              data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
          )
    else { return nil }
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    return context.makeImage()
}

extension Image.NamedImageProvider {
    /// A symbol of the system or of a bundle's asset catalogue as a template bitmap of the glyph's alignment rectangle,
    /// with the layout metrics of the glyph.  (DesignLibrary keeps the chevrons of pop-up buttons this way.)
    func resolveSystemSymbol(in context: ImageResolutionContext) -> Image.Resolved? {
        let environment = context.environment
        let traits = context.textStyle?.fontTraits(in: environment)
            ?? environment.effectiveSymbolFont.resolveTraits(in: environment)
        let glyphSize = switch environment.imageScale {
        case .small: 1
        case .large: 3
        default: 2
        }
        let scale = environment.displayScale
        let direction = environment.layoutDirection == .rightToLeft ? 4 : 5 // CUILayoutDirection
        for location in [self.location, backupLocation].compactMap({ $0 }) {
            let found: AnyObject? = switch location {
            case .system: publicCatalog
            case .privateSystem: privateCatalog
            case let .bundle(bundle): catalog(of: bundle)
            }
            guard let catalog = found,
                  let (lookup, selector) = method(
                      catalog,
                      "namedVectorGlyphWithName:scaleFactor:deviceIdiom:layoutDirection:glyphSize:glyphWeight:glyphPointSize:appearanceName:locale:",
                      as: LookupFn.self
                  )
            else { continue }
            let glyph: AnyObject? = location.findName(environment.symbolVariants, base: name) { candidate in
                lookup(
                    catalog, selector, candidate as NSString, Double(scale), 0, direction, glyphSize,
                    glyphWeight(traits.weight), Double(traits.pointSize), nil, environment.locale as NSLocale
                )?.takeUnretainedValue()
            }
            guard let glyph,
                  let (imageFn, imageSelector) = method(glyph, "image", as: ImageFn.self),
                  let bitmap = imageFn(glyph, imageSelector)?.takeUnretainedValue(),
                  let image = rgba(bitmap)
            else { continue }

            let alignment = rect(glyph, "alignmentRect")
            let content = rect(glyph, "contentBounds")
            var graphicsImage = GraphicsImage(
                contents: .cgImage(image),
                scale: scale,
                unrotatedPixelSize: CGSize(width: CGFloat(image.width), height: CGFloat(image.height)),
                orientation: .up,
                isTemplate: true
            )
            graphicsImage.allowedDynamicRange = context.effectiveAllowedDynamicRange(for: graphicsImage)
            var resolved = Image.Resolved(image: graphicsImage, decorative: decorative, label: label)
            resolved.layoutMetrics = Image.LayoutMetrics(
                baselineOffset: number(glyph, "baselineOffset"),
                capHeight: number(glyph, "capHeight"),
                contentSize: content.size,
                alignmentOrigin: alignment.origin
            )
            return resolved
        }
        return nil
    }
}
#endif
