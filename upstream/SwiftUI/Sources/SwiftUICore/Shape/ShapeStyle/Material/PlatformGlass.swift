//
//  PlatformGlass.swift
//  SwiftUICore
//
//  The glass description AppKit and DesignLibrary pass around (`_Glass`) and
//  the definition with which they resolve it (`PlatformGlassDefinition`).

// MARK: - _Glass

@available(SwiftUI_v6_0, *)
public struct _Glass: Equatable, Sendable {
    public struct Variant: Equatable, Sendable {
        /// A step between two variants.
        public struct Mix: Sendable {
            private var fromKind: Kind

            private var toKind: Kind

            public var fraction: Double

            public var from: Variant { Variant(kind: fromKind) }

            public var to: Variant { Variant(kind: toKind) }
        }

        fileprivate enum Kind: Equatable, Sendable {
            case regular, clear, identity, material
        }

        fileprivate var kind: Kind

        public var explicitMaterial: Material?

        public var mix: Mix? { nil }

        fileprivate init(kind: Kind, material: Material? = nil) {
            self.kind = kind
            self.explicitMaterial = material
        }

        public static var regular: Variant { Variant(kind: .regular) }

        public static var clear: Variant { Variant(kind: .clear) }

        public static var identity: Variant { Variant(kind: .identity) }

        public static func == (lhs: Variant, rhs: Variant) -> Bool {
            lhs.kind == rhs.kind
        }
    }

    public struct InteractionState: Equatable, Sendable {
        private var rawValue: UInt8

        public static var idle: InteractionState { .init(rawValue: 0) }

        public static var rollover: InteractionState { .init(rawValue: 1) }

        public static var pressed: InteractionState { .init(rawValue: 2) }

        public static var deeplyPressed: InteractionState { .init(rawValue: 3) }

        public static var disabled: InteractionState { .init(rawValue: 4) }
    }

    public struct ContentEffect: Equatable, Sendable {
        private var rawValue: UInt8

        public static var none: ContentEffect { .init(rawValue: 0) }

        public static var lense: ContentEffect { .init(rawValue: 1) }

        public static var clip: ContentEffect { .init(rawValue: 2) }
    }

    public struct Frost: Equatable, Sendable {
        private var rawValue: UInt8

        public static var automatic: Frost { .init(rawValue: 0) }

        public static var none: Frost { .init(rawValue: 1) }

        public static var reduced: Frost { .init(rawValue: 2) }
    }

    public struct Diffusion: Equatable, Sendable {
        private var rawValue: UInt8

        public static var automatic: Diffusion { .init(rawValue: 0) }

        public static var increased: Diffusion { .init(rawValue: 1) }
    }

    /// What a platform definition makes of a glass.
    public struct Resolved: Sendable {
        public var material: Material

        public init(material: Material) {
            self.material = material
        }
    }

    public var variant: Variant

    public var interaction: InteractionState?

    public var contentEffect: ContentEffect

    public var tintColor: Color?

    private init(variant: Variant) {
        self.variant = variant
        self.contentEffect = .none
    }

    public static var regular: _Glass { _Glass(variant: .regular) }

    public static var clear: _Glass { _Glass(variant: .clear) }

    public static func explicit(_ material: Material) -> _Glass {
        _Glass(variant: Variant(kind: .material, material: material))
    }

    public func tintColor(_ color: Color?) -> _Glass {
        var copy = self
        copy.tintColor = color
        return copy
    }

    public static func == (lhs: _Glass, rhs: _Glass) -> Bool {
        lhs.variant == rhs.variant && lhs.interaction == rhs.interaction
            && lhs.contentEffect == rhs.contentEffect && lhs.tintColor == rhs.tintColor
    }
}

// MARK: - PlatformGlassDefinition

@available(SwiftUI_v6_0, *)
open class PlatformGlassDefinition: @unchecked Sendable {
    open class var system: PlatformSystemDefinition { .current }

    open class func resolvedGlass(_ glass: _Glass, environment: EnvironmentValues) -> _Glass.Resolved? {
        glass.variant.explicitMaterial.map { _Glass.Resolved(material: $0) }
    }

    public static func setDefinition(_ definition: PlatformGlassDefinition.Type, system: PlatformSystemDefinition) {
        definitions[system] = definition
    }

    public static func `for`(system: PlatformSystemDefinition) -> PlatformGlassDefinition.Type? {
        definitions[system]
    }

    private nonisolated(unsafe) static var definitions: [PlatformSystemDefinition: PlatformGlassDefinition.Type] = [:]
}
