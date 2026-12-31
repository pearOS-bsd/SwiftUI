//
//  MaterialProvider.swift
//  SwiftUICore
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 4075E3A4E56336DD739D990E781CBB12 (SwiftUICore)
//
//  The member signatures are those of Apple's exports: DesignLibrary conforms to
//  these protocols and builds these layers.

package import OpenCoreGraphicsShims

#if os(macOS) || os(iOS)
public import QuartzCore

// MARK: - MaterialProvider

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public protocol MaterialProvider: Hashable {
    func resolveLayers(in context: Material.Context) -> [Material.Layer]

    func resolveForegroundStyle(level: Int, in context: Material.Context) -> Material.ForegroundStyle?

    func resolveBackgroundStyle(level: Int, in context: Material.Context) -> Material.ForegroundStyle?

    func resolveAdaptiveColor(_ color: Color.ResolvedHDR, in context: Material.Context) -> Material.ForegroundStyle

    func foregroundEnvironment(_ environment: inout EnvironmentValues, for material: Material)
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension MaterialProvider {
    public func resolveForegroundStyle(level: Int, in context: Material.Context) -> Material.ForegroundStyle? {
        nil
    }

    public func resolveBackgroundStyle(level: Int, in context: Material.Context) -> Material.ForegroundStyle? {
        nil
    }

    public func resolveAdaptiveColor(_ color: Color.ResolvedHDR, in context: Material.Context) -> Material.ForegroundStyle {
        .color(color.base)
    }

    public func foregroundEnvironment(_ environment: inout EnvironmentValues, for material: Material) {}
}

// MARK: - StatefulMaterialProvider

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public protocol StatefulMaterialProvider: Hashable {
    associatedtype Provider: MaterialProvider

    associatedtype State: Equatable

    static var initialState: State { get }

    func updateState(_ state: inout State, in context: inout Material.StatefulContext)

    func resolveProvider(_ state: State) -> Provider
}

/// Resolves a stateful provider from its initial state each time: the state is
/// not yet kept between two resolutions.
private struct ResolvingStatefulProvider<Base>: MaterialProvider where Base: StatefulMaterialProvider {
    var base: Base

    private func provider(_ context: Material.Context) -> Base.Provider {
        var state = Base.initialState
        var stateContext = Material.StatefulContext(environment: context.environment)
        base.updateState(&state, in: &stateContext)
        return base.resolveProvider(state)
    }

    func resolveLayers(in context: Material.Context) -> [Material.Layer] {
        provider(context).resolveLayers(in: context)
    }

    func resolveForegroundStyle(level: Int, in context: Material.Context) -> Material.ForegroundStyle? {
        provider(context).resolveForegroundStyle(level: level, in: context)
    }

    func resolveBackgroundStyle(level: Int, in context: Material.Context) -> Material.ForegroundStyle? {
        provider(context).resolveBackgroundStyle(level: level, in: context)
    }

    func resolveAdaptiveColor(_ color: Color.ResolvedHDR, in context: Material.Context) -> Material.ForegroundStyle {
        provider(context).resolveAdaptiveColor(color, in: context)
    }
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension Material {
    public init<P>(provider: P) where P: MaterialProvider {
        self.init(.provider(MaterialProviderBox(provider)))
    }

    public init<P>(provider: P) where P: MaterialProvider, P: Animatable {
        self.init(.provider(MaterialProviderBox(provider)))
    }

    public init<P>(statefulProvider: P) where P: StatefulMaterialProvider {
        self.init(.provider(MaterialProviderBox(ResolvingStatefulProvider(base: statefulProvider))))
    }

    public init<P>(statefulProvider: P) where P: StatefulMaterialProvider, P.Provider: Animatable {
        self.init(.provider(MaterialProviderBox(ResolvingStatefulProvider(base: statefulProvider))))
    }

    /// The provider of a material made from one.
    public var provider: MaterialProviderBoxBase? {
        if case let .provider(box) = id { box } else { nil }
    }

    public func provider<P>(ofType type: P.Type) -> P? where P: MaterialProvider {
        (provider as? MaterialProviderBox<P>)?.provider
    }
}

// MARK: - Material.Context

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension Material {
    public enum Substrate: Hashable {
        case graphicsContext
        case archive
        case caLayer
    }

    public struct ShapeMetrics {
        public var minimumDistance: CGFloat
        public var minimumDistanceOfLargestArea: CGFloat

        public init() {
            minimumDistance = 0
            minimumDistanceOfLargestArea = 0
        }
    }

    public struct Context {
        public var environment: EnvironmentValues
        public var role: ShapeRole?
        public var shapeMetrics: ShapeMetrics?
        public var shapeDimensions: ClosedRange<CGFloat>?
        public var substrate: Substrate?

        public init(environment: EnvironmentValues) {
            self.environment = environment
        }
    }

    public struct StatefulContext {
        public var environment: EnvironmentValues
        public var backdropLuminance: Float?
        public var contentTransaction: Transaction
        public var materialTransaction: Transaction

        public init(environment: EnvironmentValues) {
            self.environment = environment
            contentTransaction = Transaction()
            materialTransaction = Transaction()
        }
    }
}

// MARK: - CAFilterProvider

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public protocol CAFilterContext {
    func sdfSublayerName(at index: Int) -> String
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public protocol CAFilterProvider: Equatable {
    var isIdentity: Bool { get }

    var sdfBackdropMargin: CGFloat { get }

    var affectsDomainOfDefinition: Bool { get }

    func resolve<C>(in context: C) -> AnyObject where C: CAFilterContext
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public protocol _Material_CustomFillProvider: Equatable {
    func makeCALayer() -> CALayer?

    func updateCALayer(_ layer: CALayer)

    func draw(in context: inout GraphicsContext, bounds: CGRect)
}

private func isEqualValue<T>(_ lhs: T, _ rhs: any Equatable) -> Bool where T: Equatable {
    lhs == rhs as? T
}

// MARK: - Material.Layer

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension Material {
    public struct Layer: Equatable {
        public var contents: Contents

        private var _opacity: Float = 1

        private var _blendMode: GraphicsBlendMode = .normal

        private init(_ contents: Contents) {
            self.contents = contents
        }

        public enum Contents: Equatable {
            case color(Color.Resolved)
            case backdrop(Backdrop)
            case chameleon(Chameleon)
            case glass(Glass)
            case sdfLayer(SDFLayer)

            public struct Backdrop: Equatable {
                public var scale: CGFloat
                public var color: Color.Resolved
                public var filters: [Filter]

                public var hdrColor: Color.ResolvedHDR { .init(color) }
            }

            public struct Chameleon: Equatable {
                public var fallbackColor: Color.Resolved
                public var filters: [Filter]
            }
        }

        public struct Glass: Equatable {
            public var lightAngle: Angle
            public var filters: [Filter]
            public var strength: CGFloat
            public var thickness: CGFloat

            public init() {
                lightAngle = .zero
                filters = []
                strength = 1
                thickness = 0
            }
        }

        public static func color(_ color: Color.Resolved) -> Layer {
            Layer(.color(color))
        }

        public static func backdrop(scale: CGFloat, color: Color.Resolved, filters: [Filter]) -> Layer {
            Layer(.backdrop(.init(scale: scale, color: color, filters: filters)))
        }

        public static func chameleon(fallbackColor: Color.Resolved, filters: [Filter]) -> Layer {
            Layer(.chameleon(.init(fallbackColor: fallbackColor, filters: filters)))
        }

        public static func glass(_ glass: Glass) -> Layer {
            Layer(.glass(glass))
        }

        public static func sdf(_ layer: SDFLayer) -> Layer {
            Layer(.sdfLayer(layer))
        }

        public func opacity(_ opacity: Double) -> Layer {
            var result = self
            result._opacity = Float(opacity)
            return result
        }

        public func blendMode(_ blendMode: BlendMode) -> Layer {
            var result = self
            result._blendMode = GraphicsBlendMode(blendMode)
            return result
        }

        public var opacity: Double {
            Double(_opacity)
        }

        public var blendMode: GraphicsContext.BlendMode? {
            guard case let .blendMode(mode) = _blendMode else { return nil }
            return mode
        }

        public var compositingFilter: Any? {
            _blendMode.filter(compositingGroup: false)
        }

        fileprivate struct Wrapper: MaterialLayer {
            var layer: Layer

            var content: DisplayList.Content.Value {
                switch layer.contents {
                case let .color(color):
                    .color(color)
                case let .backdrop(backdrop):
                    .backdrop(BackdropEffect(
                        scale: Float(backdrop.scale),
                        color: backdrop.color,
                        filters: backdrop.filters.compactMap(\.graphicsFilter)
                    ))
                case let .chameleon(chameleon):
                    .chameleonColor(fallback: chameleon.fallbackColor, filters: chameleon.filters.compactMap(\.graphicsFilter))
                case let .sdfLayer(layer):
                    Material.Layer.distanceFieldContent(layer)
                // The older glass layers are not drawn yet.
                case .glass:
                    .color(Color.Resolved(linearRed: 0, linearGreen: 0, linearBlue: 0, opacity: 0))
                }
            }

            var opacity: Float {
                layer._opacity
            }

            var blendMode: GraphicsBlendMode {
                layer._blendMode
            }
        }
    }

    public struct Layers: Hashable {
        package var layers: [Layer]

        public init(_ layers: [Layer]) {
            self.layers = layers
        }

        public func hash(into hasher: inout Hasher) {
            hasher.combine(layers.count)
        }

        package func visit<V: MaterialLayerVisitor>(_ visitor: inout V) {
            for layer in layers {
                visitor.visit(layer: Layer.Wrapper(layer: layer))
            }
        }
    }
}

@available(SwiftUI_v6_0, *)
extension Material.Layer {
    fileprivate static func distanceFieldContent(_ layer: SDFLayer) -> DisplayList.Content.Value {
        #if canImport(QuartzCore) && canImport(ObjectiveC)
        .platformLayer(SDFLayerFactory(root: layer, cornerRadius: 0))
        #else
        .color(Color.Resolved(linearRed: 0, linearGreen: 0, linearBlue: 0, opacity: 0))
        #endif
    }
}

// MARK: - Material.Layer.Filter

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension Material.Layer {
    public struct Filter: Equatable {
        public var contents: Contents

        private init(_ contents: Contents) {
            self.contents = contents
        }

        public enum Contents: Equatable {
            case averageColor(AverageColor)
            case brightness(Brightness)
            case colorCurves(ColorCurves)
            case saturation(Saturation)
            case colorMatrix(ColorMatrix)
            case gaussianBlur(GaussianBlur)
            case luminanceCurve(LuminanceCurve)
            case variableBlur(VariableBlur)
            case displacementMap(DisplacementMap)
            case edrGainMultiply(EDRGainMultiply)
            case glassBackground(GlassBackground)
            case chromaticAberrationMap(ChromaticAberrationMap)
            case caFilter(any CAFilterProvider)

            public static func == (lhs: Contents, rhs: Contents) -> Bool {
                switch (lhs, rhs) {
                case (.averageColor, .averageColor): true
                case let (.brightness(a), .brightness(b)): a == b
                case let (.colorCurves(a), .colorCurves(b)): a == b
                case let (.saturation(a), .saturation(b)): a == b
                case let (.colorMatrix(a), .colorMatrix(b)): a == b
                case let (.gaussianBlur(a), .gaussianBlur(b)): a == b
                case let (.luminanceCurve(a), .luminanceCurve(b)): a == b
                case let (.variableBlur(a), .variableBlur(b)): a == b
                case let (.displacementMap(a), .displacementMap(b)): a == b
                case let (.edrGainMultiply(a), .edrGainMultiply(b)): a == b
                case let (.glassBackground(a), .glassBackground(b)): a == b
                case let (.chromaticAberrationMap(a), .chromaticAberrationMap(b)): a == b
                case let (.caFilter(a), .caFilter(b)): isEqualValue(a, b)
                default: false
                }
            }

            public struct AverageColor: Equatable {}

            public struct Brightness: Equatable {
                public var amount: Double
            }

            public struct Saturation: Equatable {
                public var amount: Double
            }

            public struct ColorCurves: Equatable {
                public var redCurve: SIMD4<Float>
                public var greenCurve: SIMD4<Float>
                public var blueCurve: SIMD4<Float>
                public var opacityCurve: SIMD4<Float>
            }

            public struct ColorMatrix: Equatable {
                public var matrix: _ColorMatrix
                public var isPremultiplied: Bool
            }

            public struct GaussianBlur: Equatable {
                public var radius: CGFloat
                public var isOpaque: Bool
                public var isDithered: Bool
            }

            public struct LuminanceCurve: Equatable {
                public var curve: SIMD4<Float>
                public var amount: Double
            }

            public struct VariableBlur: Equatable {
                public var radius: CGFloat
                public var isOpaque: Bool
                public var isDithered: Bool
                public var mask: Mask?

                public enum Mask: Equatable {
                    case layerIndex(Int)
                    case cgImage(CGImage)
                }
            }

            public struct DisplacementMap: Equatable {
                public var amount: CGFloat
                public var mask: Mask?

                public enum Mask: Equatable {
                    case layerIndex(Int)
                }
            }

            public struct EDRGainMultiply: Equatable {
                public var amount: Float
                public var scale: Float
                public var isAdaptive: Bool
                public var allowsGroup: Bool
            }

            public struct GlassBackground: Equatable {
                public var margin: CGFloat
                public var mask: Mask?

                public enum Mask: Equatable {
                    case layerIndex(Int)
                }
            }

            public struct ChromaticAberrationMap: Equatable {
                public var amount: CGFloat
                public var mask: Mask?

                public enum Mask: Equatable {
                    case layerIndex(Int)
                }
            }
        }

        public static var averageColor: Filter {
            Filter(.averageColor(.init()))
        }

        public static func brightness(amount: Double) -> Filter {
            Filter(.brightness(.init(amount: amount)))
        }

        public static func saturation(amount: Double) -> Filter {
            Filter(.saturation(.init(amount: amount)))
        }

        public static func colorCurves(red: SIMD4<Float>, green: SIMD4<Float>, blue: SIMD4<Float>, alpha: SIMD4<Float>) -> Filter {
            Filter(.colorCurves(.init(redCurve: red, greenCurve: green, blueCurve: blue, opacityCurve: alpha)))
        }

        public static func colorMatrix(_ matrix: _ColorMatrix, isPremultiplied: Bool) -> Filter {
            Filter(.colorMatrix(.init(matrix: matrix, isPremultiplied: isPremultiplied)))
        }

        public static func gaussianBlur(radius: CGFloat, isOpaque: Bool, isDithered: Bool) -> Filter {
            Filter(.gaussianBlur(.init(radius: radius, isOpaque: isOpaque, isDithered: isDithered)))
        }

        public static func luminanceCurve(_ curve: SIMD4<Float>, amount: Double) -> Filter {
            Filter(.luminanceCurve(.init(curve: curve, amount: amount)))
        }

        public static func variableBlur(radius: CGFloat, isOpaque: Bool, isDithered: Bool, mask: CGImage) -> Filter {
            Filter(.variableBlur(.init(radius: radius, isOpaque: isOpaque, isDithered: isDithered, mask: .cgImage(mask))))
        }

        public static func variableBlur(radius: CGFloat, isOpaque: Bool, isDithered: Bool, maskLayerIndex: UInt) -> Filter {
            Filter(.variableBlur(.init(radius: radius, isOpaque: isOpaque, isDithered: isDithered, mask: .layerIndex(Int(maskLayerIndex)))))
        }

        public static func displacementMap(amount: CGFloat, maskLayerIndex: UInt) -> Filter {
            Filter(.displacementMap(.init(amount: amount, mask: .layerIndex(Int(maskLayerIndex)))))
        }

        public static func edrGainMultiply(_ amount: Float, scale: Float, isAdaptive: Bool, allowsGroup: Bool) -> Filter {
            Filter(.edrGainMultiply(.init(amount: amount, scale: scale, isAdaptive: isAdaptive, allowsGroup: allowsGroup)))
        }

        public static func glassBackground(margin: CGFloat, maskLayerIndex: UInt) -> Filter {
            Filter(.glassBackground(.init(margin: margin, mask: .layerIndex(Int(maskLayerIndex)))))
        }

        public static func chromaticAberrationMap(amount: CGFloat, maskLayerIndex: UInt) -> Filter {
            Filter(.chromaticAberrationMap(.init(amount: amount, mask: .layerIndex(Int(maskLayerIndex)))))
        }

        public static func caFilter<P>(provider: P) -> Filter where P: CAFilterProvider {
            Filter(.caFilter(provider))
        }

        /// The filter the display list draws, for the kinds it has.
        fileprivate var graphicsFilter: GraphicsFilter? {
            func curve(_ v: SIMD4<Float>) -> (Float, Float, Float, Float) {
                (v.x, v.y, v.z, v.w)
            }
            switch contents {
            case .averageColor:
                return .averageColor
            case let .brightness(value):
                return .brightness(value.amount)
            case let .saturation(value):
                return .saturation(value.amount)
            case let .colorCurves(value):
                return .colorCurves(.init(
                    redCurve: .init(curve(value.redCurve)),
                    greenCurve: .init(curve(value.greenCurve)),
                    blueCurve: .init(curve(value.blueCurve)),
                    opacityCurve: .init(curve(value.opacityCurve))
                ))
            case let .colorMatrix(value):
                return .colorMatrix(value.matrix, premultiplied: value.isPremultiplied)
            case let .gaussianBlur(value):
                return .blur(.init(radius: value.radius, isOpaque: value.isOpaque, dither: value.isDithered))
            case let .luminanceCurve(value):
                return .luminanceCurve(.init(curve: .init(curve(value.curve)), amount: Float(value.amount)))
            case let .variableBlur(value):
                guard case let .cgImage(mask) = value.mask else { return nil }
                let image = GraphicsImage(
                    contents: .cgImage(mask),
                    scale: 1,
                    unrotatedPixelSize: CGSize(width: mask.width, height: mask.height),
                    orientation: .up,
                    isTemplate: false
                )
                return .variableBlur(.init(radius: value.radius, isOpaque: value.isOpaque, dither: value.isDithered, mask: .image(image)))
            case .displacementMap, .edrGainMultiply, .glassBackground, .chromaticAberrationMap, .caFilter:
                return nil
            }
        }
    }
}

// MARK: - Material.Layer.SDFLayer

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension Material.Layer {
    public struct SDFLayer: Equatable {
        public var contents: Contents
        public var options: Options = []
        public var ovalizationAmount: Float = 0

        private init(_ contents: Contents) {
            self.contents = contents
        }

        public struct Options: OptionSet {
            public let rawValue: UInt32

            public init(rawValue: UInt32) {
                self.rawValue = rawValue
            }

            public static var _mergeElements: Options { .init(rawValue: 1 << 0) }

            public static var _ovalizeRoundedRectGradients: Options { .init(rawValue: 1 << 1) }
        }

        public indirect enum Contents: Equatable {
            case fill(Fill)
            case stroke(Stroke)
            case shadow(Shadow)
            case gradient(Gradient)
            case glassHighlight(GlassHighlight)
            case glassDisplacement(GlassDisplacement)
            case glassKeyFillHighlight(GlassKeyFillHighlight)
            case mask(Mask)
            case group(Group)
            case outputSDF(OutputSDF)
            case customFill(CustomFill)

            public struct Fill: Equatable {
                public var color: Color.Resolved
                public var hdrColor: Color.ResolvedHDR
                public var inset: CGFloat
            }

            public struct Stroke: Equatable {
                public var color: Color.Resolved
                public var hdrColor: Color.ResolvedHDR
                public var inset: CGFloat
                public var lineWidth: CGFloat
            }

            public struct Shadow: Equatable {
                public var color: Color.Resolved
                public var hdrColor: Color.ResolvedHDR
                public var inset: CGFloat
                public var radius: CGFloat
                public var offset: CGSize
                public var isKnockout: Bool
                public var isInverted: Bool
            }

            public struct Gradient: Equatable {
                public var colors: [Color.Resolved]
                public var distances: [CGFloat]
                public var interpolations: [SIMD4<Float>]
            }

            public struct GlassHighlight: Equatable {
                public var color: Color.Resolved
                public var hdrColor: Color.ResolvedHDR
                public var inset: CGFloat
                public var height: CGFloat
                public var angle: Angle
                public var appliesDisplayAngle: Bool
                public var curvature: CGFloat
                public var spread: Angle
                public var amount: CGFloat
            }

            public struct GlassDisplacement: Equatable {
                public var inset: CGFloat
                public var height: CGFloat
                public var curvature: CGFloat
                public var angle: Angle
                public var maskInset: CGFloat
            }

            public struct GlassKeyFillHighlight: Equatable {
                public var fillAmount: CGFloat
                public var fillHeight: CGFloat
                public var fillSpread: Angle
                public var fillAngle: Angle
                public var fillColor: Color.ResolvedHDR
                public var keyAmount: CGFloat
                public var keyHeight: CGFloat
                public var keySpread: Angle
                public var keyAngle: Angle
                public var keyColor: Color.ResolvedHDR
                public var curvature: CGFloat
                public var inset: CGFloat
                public var appliesDisplayAngle: Bool

                public init() {
                    let clear = Color.ResolvedHDR(Color.Resolved(linearRed: 0, linearGreen: 0, linearBlue: 0, opacity: 0))
                    fillAmount = 0
                    fillHeight = 0
                    fillSpread = .zero
                    fillAngle = .zero
                    fillColor = clear
                    keyAmount = 0
                    keyHeight = 0
                    keySpread = .zero
                    keyAngle = .zero
                    keyColor = clear
                    curvature = 0
                    inset = 0
                    appliesDisplayAngle = false
                }
            }

            public struct Mask: Equatable {
                public var content: SDFLayer
                public var mask: SDFLayer
            }

            public struct Group: Equatable {
                public var type: GroupType
                public var layers: [GroupLayer]
                public var filters: [Filter]
            }

            public struct OutputSDF: Equatable {
                public var inset: CGFloat
                public var range: ClosedRange<CGFloat>
            }

            public struct CustomFill: Equatable {
                public var provider: any _Material_CustomFillProvider

                public static func == (lhs: CustomFill, rhs: CustomFill) -> Bool {
                    isEqualValue(lhs.provider, rhs.provider)
                }
            }
        }

        public enum GroupType: Equatable {
            case content
            case backdrop
            case passThrough
            case compositing
            case scaledBackdrop(Float)
            case backdropLayer(BackdropLayer)
        }

        public struct BackdropLayer: Equatable {
            public var scale: Float
            public var updateRate: Double
            public var captureOnly: Bool
            public var inverseMeshed: Bool
            public var tracksLuminance: Bool
            public var allowsWindowServerAware: Bool

            public init() {
                scale = 1
                updateRate = 0
                captureOnly = false
                inverseMeshed = false
                tracksLuminance = false
                allowsWindowServerAware = true
            }
        }

        public struct GroupLayer: Equatable {
            public var layer: SDFLayer
            public var blend: Blend
            public var opacity: Float
            public var options: Options = []
            public var shapeFilter = _ShapeSet.Filter(value: .init(rawValue: 0), mask: .init(rawValue: 0))
            public var maxColorComponent: Float = 1
            public var gain: Float = 1

            public init(_ layer: SDFLayer, blend: Blend, opacity: Float) {
                self.layer = layer
                self.blend = blend
                self.opacity = opacity
            }

            public enum Blend: Equatable {
                case mode(GraphicsContext.BlendMode)
                case colorMatrix(_ColorMatrix)
                case backdropAwareColorMatrix(_ColorMatrix)
            }

            // Frozen as Apple's: its callers take it in a register.
            @frozen public struct Options: OptionSet {
                public let rawValue: UInt32

                public init(rawValue: UInt32) {
                    self.rawValue = rawValue
                }

                public static var preservesHue: Options { .init(rawValue: 1 << 0) }

                public static var allowsHitTesting: Options { .init(rawValue: 1 << 1) }

                public static var hitTestsAsOpaque: Options { .init(rawValue: 1 << 2) }

                public static var ignoresHitTesting: Options { .init(rawValue: 1 << 3) }

                public static var disallowsHitTesting: Options { .init(rawValue: 1 << 4) }
            }
        }

        public static func color(_ color: Color.Resolved, inset: CGFloat) -> SDFLayer {
            SDFLayer(.fill(.init(color: color, hdrColor: .init(color), inset: inset)))
        }

        public static func color_v2(_ color: Color.ResolvedHDR, inset: CGFloat) -> SDFLayer {
            SDFLayer(.fill(.init(color: color.base, hdrColor: color, inset: inset)))
        }

        public static func stroke(inset: CGFloat, color: Color.Resolved, lineWidth: CGFloat) -> SDFLayer {
            SDFLayer(.stroke(.init(color: color, hdrColor: .init(color), inset: inset, lineWidth: lineWidth)))
        }

        public static func stroke_v2(inset: CGFloat, color: Color.ResolvedHDR, lineWidth: CGFloat) -> SDFLayer {
            SDFLayer(.stroke(.init(color: color.base, hdrColor: color, inset: inset, lineWidth: lineWidth)))
        }

        public static func innerStroke(inset: CGFloat, color: Color.Resolved, lineWidth: CGFloat) -> SDFLayer {
            stroke(inset: inset, color: color, lineWidth: lineWidth)
        }

        public static func outerStroke(inset: CGFloat, color: Color.Resolved, lineWidth: CGFloat) -> SDFLayer {
            stroke(inset: inset - lineWidth, color: color, lineWidth: lineWidth)
        }

        public static func shadow(inset: CGFloat, color: Color.Resolved, radius: CGFloat, offset: CGSize, knockout: Bool, inverted: Bool) -> SDFLayer {
            SDFLayer(.shadow(.init(color: color, hdrColor: .init(color), inset: inset, radius: radius, offset: offset, isKnockout: knockout, isInverted: inverted)))
        }

        public static func shadow_v2(inset: CGFloat, color: Color.ResolvedHDR, radius: CGFloat, offset: CGSize, knockout: Bool, inverted: Bool) -> SDFLayer {
            SDFLayer(.shadow(.init(color: color.base, hdrColor: color, inset: inset, radius: radius, offset: offset, isKnockout: knockout, isInverted: inverted)))
        }

        public static func gradient(colors: [Color.Resolved], distances: [CGFloat], interpolations: [SIMD4<Float>]) -> SDFLayer {
            SDFLayer(.gradient(.init(colors: colors, distances: distances, interpolations: interpolations)))
        }

        public static func glassHighlight(color: Color.Resolved, height: CGFloat, angle: Angle, curvature: CGFloat, spread: Angle, amount: CGFloat) -> SDFLayer {
            glassHighlight(color: color, height: height, angle: angle, appliesDisplayAngle: false, curvature: curvature, spread: spread, amount: amount)
        }

        public static func glassHighlight(color: Color.Resolved, height: CGFloat, angle: Angle, appliesDisplayAngle: Bool, curvature: CGFloat, spread: Angle, amount: CGFloat) -> SDFLayer {
            SDFLayer(.glassHighlight(.init(color: color, hdrColor: .init(color), inset: 0, height: height, angle: angle, appliesDisplayAngle: appliesDisplayAngle, curvature: curvature, spread: spread, amount: amount)))
        }

        public static func glassHighlight_v2(inset: CGFloat, color: Color.ResolvedHDR, height: CGFloat, angle: Angle, appliesDisplayAngle: Bool, curvature: CGFloat, spread: Angle, amount: CGFloat) -> SDFLayer {
            SDFLayer(.glassHighlight(.init(color: color.base, hdrColor: color, inset: inset, height: height, angle: angle, appliesDisplayAngle: appliesDisplayAngle, curvature: curvature, spread: spread, amount: amount)))
        }

        public static func glassDisplacement(inset: CGFloat, height: CGFloat, curvature: CGFloat, angle: Angle, maskInset: CGFloat) -> SDFLayer {
            SDFLayer(.glassDisplacement(.init(inset: inset, height: height, curvature: curvature, angle: angle, maskInset: maskInset)))
        }

        public static func glassKeyFillHighlight(_ highlight: Contents.GlassKeyFillHighlight) -> SDFLayer {
            SDFLayer(.glassKeyFillHighlight(highlight))
        }

        public func mask(_ mask: SDFLayer) -> SDFLayer {
            SDFLayer(.mask(.init(content: self, mask: mask)))
        }

        public static func group(type: GroupType, layers: [GroupLayer], filters: [Filter]) -> SDFLayer {
            SDFLayer(.group(.init(type: type, layers: layers, filters: filters)))
        }

        public static func outputSDF(inset: CGFloat, range: ClosedRange<CGFloat>) -> SDFLayer {
            SDFLayer(.outputSDF(.init(inset: inset, range: range)))
        }

        public static func customFill(_ provider: any _Material_CustomFillProvider) -> SDFLayer {
            SDFLayer(.customFill(.init(provider: provider)))
        }
    }
}

// MARK: - Material.ForegroundStyle

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension Material {
    public struct ForegroundStyle: Equatable {
        public var contents: Contents

        private init(_ contents: Contents) {
            self.contents = contents
        }

        public enum Contents: Equatable {
            case color(Color.Resolved, GraphicsContext.BlendMode)
            case colorMatrix(_ColorMatrix)
            case vibrantColorMatrix(VibrantColorMatrix)
            case backdropAwareColorMatrix(_ColorMatrix)

            public struct VibrantColorMatrix: Equatable {
                public var matrix: _ColorMatrix
                public var backdropAware: Bool
                public var maxColorComponent: Float
                public var preservesHue: Bool
            }
        }

        public static func color(_ color: Color.Resolved) -> ForegroundStyle {
            ForegroundStyle(.color(color, .normal))
        }

        public static func color(_ color: Color.Resolved, blendMode: BlendMode) -> ForegroundStyle {
            ForegroundStyle(.color(color, .init(blendMode)))
        }

        public static func color(_ color: Color.Resolved, graphicsBlendMode: GraphicsContext.BlendMode) -> ForegroundStyle {
            ForegroundStyle(.color(color, graphicsBlendMode))
        }

        public static func colorMatrix(_ matrix: _ColorMatrix) -> ForegroundStyle {
            ForegroundStyle(.colorMatrix(matrix))
        }

        public static func colorMatrix(_ matrix: _ColorMatrix, backdropAware: Bool) -> ForegroundStyle {
            ForegroundStyle(backdropAware ? .backdropAwareColorMatrix(matrix) : .colorMatrix(matrix))
        }

        public static func colorMatrix(_ matrix: _ColorMatrix, backdropAware: Bool, maxColorComponent: Float, preservesHue: Bool) -> ForegroundStyle {
            ForegroundStyle(.vibrantColorMatrix(.init(matrix: matrix, backdropAware: backdropAware, maxColorComponent: maxColorComponent, preservesHue: preservesHue)))
        }

        fileprivate var color: Color.Resolved? {
            if case let .color(color, _) = contents { color } else { nil }
        }

        fileprivate var matrix: _ColorMatrix? {
            switch contents {
            case .color: nil
            case let .colorMatrix(matrix), let .backdropAwareColorMatrix(matrix): matrix
            case let .vibrantColorMatrix(vibrant): vibrant.matrix
            }
        }
    }
}

// MARK: - MaterialProviderBoxBase

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public class MaterialProviderBoxBase: Hashable {
    package init() {}

    package func resolveLayers(in context: Material.Context) -> Material.Layers {
        _swiftUIBaseClassAbstractMethod()
    }

    package func applyForegroundStyle(to shape: inout _ShapeStyle_Shape) {
        _swiftUIBaseClassAbstractMethod()
    }

    package func isEqual(to other: MaterialProviderBoxBase) -> Bool {
        _swiftUIBaseClassAbstractMethod()
    }

    public func hash(into hasher: inout Hasher) {
        _swiftUIBaseClassAbstractMethod()
    }

    public var hashValue: Int {
        var hasher = Hasher()
        hash(into: &hasher)
        return hasher.finalize()
    }

    public static func == (lhs: MaterialProviderBoxBase, rhs: MaterialProviderBoxBase) -> Bool {
        lhs.isEqual(to: rhs)
    }
}

// MARK: - MaterialProviderBox

private final class MaterialProviderBox<P: MaterialProvider>: MaterialProviderBoxBase {
    let provider: P

    init(_ provider: P) {
        self.provider = provider
        super.init()
    }

    override func resolveLayers(in context: Material.Context) -> Material.Layers {
        Material.Layers(provider.resolveLayers(in: context))
    }

    override func applyForegroundStyle(to shape: inout _ShapeStyle_Shape) {
        guard !shape.activeRecursiveStyles.contains(.materialProvider) else {
            SystemColorsStyle()._apply(to: &shape)
            return
        }
        let activeStyles = shape.activeRecursiveStyles
        shape.activeRecursiveStyles.insert(.materialProvider)
        defer { shape.activeRecursiveStyles = activeStyles }
        var context = Material.Context(environment: shape.environment)
        context.role = shape.role
        switch shape.operation {
        case let .prepareText(level):
            guard let style = provider.resolveForegroundStyle(level: level, in: context) else {
                SystemColorsStyle()._apply(to: &shape)
                return
            }
            if case let .color(color, .normal) = style.contents {
                shape.result = .preparedText(.foregroundColor(Color(color)))
            } else {
                shape.result = .preparedText(.foregroundKeyColor)
            }
        case let .fallbackColor(level):
            guard let style = provider.resolveForegroundStyle(level: level, in: context) else {
                SystemColorsStyle()._apply(to: &shape)
                return
            }
            if let color = style.color {
                shape.result = .color(Color(color))
            }
        case let .resolveStyle(name, levels):
            guard name == .foreground else {
                SystemColorsStyle()._apply(to: &shape)
                return
            }
            for level in levels {
                guard let foreground = provider.resolveForegroundStyle(level: level, in: context) else {
                    shape.operation = .resolveStyle(name: name, levels: level ..< level + 1)
                    SystemColorsStyle()._apply(to: &shape)
                    continue
                }
                var style = shape.stylePack[name, level]
                if let color = foreground.color {
                    style.fill = .color(color)
                    if case let .color(_, mode) = foreground.contents, mode != .normal {
                        style.applyBlend(.blendMode(mode))
                    }
                } else if let matrix = foreground.matrix {
                    style.fill = .vibrantMatrix(matrix)
                }
                shape.stylePack[name, level] = style
            }
        default:
            break
        }
    }

    override func isEqual(to other: MaterialProviderBoxBase) -> Bool {
        guard let other = other as? MaterialProviderBox<P> else { return false }
        return provider == other.provider
    }

    override func hash(into hasher: inout Hasher) {
        provider.hash(into: &hasher)
    }
}
#endif
