//
//  AnyShape.swift
//  SwiftUICore
//
//  A type-erased shape, and the set of shapes a material effect draws in.

public import Foundation

// MARK: - AnyShape

@usableFromInline
class AnyShapeStorageBase: @unchecked Sendable {
    func path(in rect: CGRect) -> Path { preconditionFailure("abstract") }
    func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { preconditionFailure("abstract") }
    var animatableData: _AnyAnimatableData {
        get { preconditionFailure("abstract") }
        set { preconditionFailure("abstract") }
    }
    func copy() -> AnyShapeStorageBase { preconditionFailure("abstract") }
}

private final class AnyShapeStorage<S: Shape>: AnyShapeStorageBase, @unchecked Sendable {
    var shape: S

    init(_ shape: S) {
        self.shape = shape
    }

    override func path(in rect: CGRect) -> Path {
        shape.path(in: rect)
    }

    override func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        shape.sizeThatFits(proposal)
    }

    override var animatableData: _AnyAnimatableData {
        get { _AnyAnimatableData(shape) }
        set {
            newValue.update(&shape)
        }
    }

    override func copy() -> AnyShapeStorageBase {
        AnyShapeStorage(shape)
    }
}

/// A shape that hides the type of the shape it draws.
@frozen
@available(SwiftUI_v4_0, *)
public struct AnyShape: Shape {
    @usableFromInline
    var storage: AnyShapeStorageBase

    public init<S>(_ shape: S) where S: Shape {
        storage = AnyShapeStorage(shape)
    }

    nonisolated public func path(in rect: CGRect) -> Path {
        storage.path(in: rect)
    }

    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        storage.sizeThatFits(proposal)
    }

    public var animatableData: _AnyAnimatableData {
        get { storage.animatableData }
        set {
            let copy = storage.copy()
            copy.animatableData = newValue
            storage = copy
        }
    }
}

// MARK: - _ShapeSet

/// Shapes that merge when they are closer than `smoothness`.
@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public struct _ShapeSet {
    // AppKit passes it in a register.
    @frozen public struct Tags: OptionSet, Sendable {
        public var rawValue: UInt

        public init(rawValue: UInt) {
            self.rawValue = rawValue
        }
    }

    /// The elements whose tags, under `mask`, are `value`.
    @frozen public struct Filter: Equatable, Sendable {
        public var value: Tags
        public var mask: Tags

        package init(value: Tags, mask: Tags) {
            self.value = value
            self.mask = mask
        }
    }

    public struct Element {
        public var shape: AnyShape
        public var tags: Tags
        public var id: Int

        public init<S>(_ shape: S, tags: Tags) where S: Shape {
            self.shape = AnyShape(shape)
            self.tags = tags
            self.id = 0
        }
    }

    public var elements: [Element]
    public var smoothness: CGFloat

    public init(elements: [Element], smoothness: CGFloat) {
        // An element without an identity of its own takes its place in the set.
        self.elements = elements.enumerated().map { index, element in
            var element = element
            element.id = index
            return element
        }
        self.smoothness = smoothness
    }

    public var shapes: [AnyShape] {
        elements.map(\.shape)
    }
}
