//
//  PlatformColorDefinition.swift
//  SwiftUICore
//
//  AppKit registers how its colours resolve: a subclass of
//  `PlatformColorDefinition` for `PlatformSystemDefinition.appKit`.

public import Foundation

// MARK: - PlatformSystemDefinition

@available(SwiftUI_v1_0, *)
public struct PlatformSystemDefinition: Hashable, Sendable {
    private var base: UInt8

    public static var uiKit: PlatformSystemDefinition { .init(base: 0) }

    public static var appKit: PlatformSystemDefinition { .init(base: 1) }

    public static var current: PlatformSystemDefinition {
        #if os(macOS)
        .appKit
        #else
        .uiKit
        #endif
    }
}

// MARK: - PlatformColorDefinition

@available(SwiftUI_v1_0, *)
open class PlatformColorDefinition: @unchecked Sendable {
    open class var system: PlatformSystemDefinition { .current }

    open class var deserializationType: any (NSObject & NSSecureCoding).Type {
        _swiftUIBaseClassAbstractMethod()
    }

    open class func resolvedColor(_ color: AnyObject, environment: EnvironmentValues) -> Color.Resolved? {
        nil
    }

    // Apple mangles `Color.ResolvedHDR` as a member of an extension; the
    // packaging script exports this method's descriptor under that name too.
    open class func resolvedHDRColor(_ color: AnyObject, environment: EnvironmentValues) -> Color.ResolvedHDR? {
        resolvedColor(color, environment: environment).map { Color.ResolvedHDR($0) }
    }

    public static func setDefinition(_ definition: PlatformColorDefinition.Type, system: PlatformSystemDefinition) {
        definitions[system] = definition
    }

    public static func `for`(system: PlatformSystemDefinition) -> PlatformColorDefinition.Type? {
        definitions[system]
    }

    private nonisolated(unsafe) static var definitions: [PlatformSystemDefinition: PlatformColorDefinition.Type] = [:]
}

// MARK: - Color.ResolvedHDR

@available(SwiftUI_v1_0, *)
extension Color {
    /// A resolved colour that may be brighter than the standard range.
    public struct ResolvedHDR: Hashable, Sendable {
        public var base: Color.Resolved

        package var _headroom: Float

        public init(_ base: Color.Resolved) {
            self.base = base
            self._headroom = 0
        }

        /// Headroom above standard white, `nil` for a standard range colour.
        public var headroom: Float? {
            get { _headroom > 0 ? _headroom : nil }
            set { _headroom = newValue ?? 0 }
        }
    }
}

// MARK: - Color.ResolvedHDR: animation

@available(SwiftUI_v1_0, *)
extension Color.ResolvedHDR: Animatable {
    public struct _Animatable: VectorArithmetic {
        package var color: Color.Resolved.AnimatableData
        package var headroom: Float

        public static var zero: _Animatable {
            _Animatable(color: .zero, headroom: 0)
        }

        public static func + (lhs: _Animatable, rhs: _Animatable) -> _Animatable {
            _Animatable(color: lhs.color + rhs.color, headroom: lhs.headroom + rhs.headroom)
        }

        public static func - (lhs: _Animatable, rhs: _Animatable) -> _Animatable {
            _Animatable(color: lhs.color - rhs.color, headroom: lhs.headroom - rhs.headroom)
        }

        public static func += (lhs: inout _Animatable, rhs: _Animatable) {
            lhs = lhs + rhs
        }

        public static func -= (lhs: inout _Animatable, rhs: _Animatable) {
            lhs = lhs - rhs
        }

        public mutating func scale(by rhs: Double) {
            color.scale(by: rhs)
            headroom *= Float(rhs)
        }

        public var magnitudeSquared: Double {
            color.magnitudeSquared + Double(headroom * headroom)
        }
    }

    public var animatableData: _Animatable {
        get { _Animatable(color: base.animatableData, headroom: _headroom) }
        set {
            base.animatableData = newValue.color
            _headroom = newValue.headroom
        }
    }
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension Color {
    public func resolveHDR(in environment: EnvironmentValues) -> Color.ResolvedHDR {
        ResolvedHDR(resolve(in: environment))
    }
}
