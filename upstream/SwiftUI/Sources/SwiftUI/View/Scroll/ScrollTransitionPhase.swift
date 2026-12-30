//
//  ScrollTransitionPhase.swift
//  SwiftUI
//
//  Added for pearOS (BSD-2-Clause): the phases of a scroll transition, and the class of the preview host.



@available(SwiftUI_v5_0, *)
@frozen
public enum ScrollTransitionPhase {
    case topLeading
    case identity
    case bottomTrailing

    public var isIdentity: Bool { self == .identity }

    public var value: Double {
        switch self {
        case .topLeading: -1
        case .identity: 0
        case .bottomTrailing: 1
        }
    }
}

/// Programs name it for their previews; Xcode's preview host is what would use it.
public final class _PreviewHost {}
