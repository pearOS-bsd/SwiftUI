//
//  AnimatableValues.swift
//  SwiftUICore
//
//  Written for pearOS (BSD-2-Clause), from the declaration in Apple's module interface.

/// Any number of animatable values, interpolated together.
@available(SwiftUI_v7_0, *)
@frozen
public struct AnimatableValues<each Value>: VectorArithmetic where repeat each Value: VectorArithmetic {
    public var value: (repeat each Value)

    @inlinable
    public init(_ value: repeat each Value) {
        self.value = (repeat each value)
    }

    @_alwaysEmitIntoClient
    public init(_ valueType: repeat (each Value).Type) {
        value = (repeat (each valueType).zero)
    }

    @_transparent
    public static var zero: AnimatableValues<repeat each Value> {
        .init(repeat (each Value).zero)
    }

    @_transparent
    public static func += (lhs: inout Self, rhs: Self) {
        lhs = Self(repeat each lhs.value + each rhs.value)
    }

    @_transparent
    public static func -= (lhs: inout Self, rhs: Self) {
        lhs = Self(repeat each lhs.value - each rhs.value)
    }

    @_transparent
    public static func + (lhs: Self, rhs: Self) -> Self {
        Self(repeat each lhs.value + each rhs.value)
    }

    @_transparent
    public static func - (lhs: Self, rhs: Self) -> Self {
        Self(repeat each lhs.value - each rhs.value)
    }

    @_transparent
    public mutating func scale(by rhs: Double) {
        value = (repeat (each value).scaled(by: rhs))
    }

    @_transparent
    public var magnitudeSquared: Double {
        var sum = 0.0
        for element in repeat each value {
            sum += element.magnitudeSquared
        }
        return sum
    }

    public static func == (lhs: Self, rhs: Self) -> Bool {
        for pair in repeat (each lhs.value, each rhs.value) {
            if pair.0 != pair.1 {
                return false
            }
        }
        return true
    }
}

@available(SwiftUI_v7_0, *)
extension AnimatableValues: Sendable where repeat each Value: Sendable {}
