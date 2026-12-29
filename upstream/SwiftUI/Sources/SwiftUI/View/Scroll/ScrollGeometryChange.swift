//
//  ScrollGeometryChange.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  `View.onScrollGeometryChange` for our ScrollView.  List does not report its
//  geometry.

public import Foundation
@_spi(ForSwiftUIOnly)
public import SwiftUICore

struct ScrollGeometryObserver {
    var changed: (ScrollGeometry) -> Void
}

private struct ScrollGeometryObserversKey: EnvironmentKey {
    static var defaultValue: [ScrollGeometryObserver] { [] }
}

extension EnvironmentValues {
    var scrollGeometryObservers: [ScrollGeometryObserver] {
        get { self[ScrollGeometryObserversKey.self] }
        set { self[ScrollGeometryObserversKey.self] = newValue }
    }
}

private final class LastValue<T> {
    var value: T?
}

private struct ScrollGeometryModifier<T: Equatable>: ViewModifier {
    var transform: (ScrollGeometry) -> T
    var action: (T, T) -> Void
    @State private var last = LastValue<T>()

    func body(content: Content) -> some View {
        content.transformEnvironment(\.scrollGeometryObservers) { observers in
            observers.append(ScrollGeometryObserver { [last, transform, action] geometry in
                let new = transform(geometry)
                let old = last.value
                last.value = new
                if let old, old != new {
                    action(old, new)
                }
            })
        }
    }
}

@available(SwiftUI_v6_0, *)
extension View {
    nonisolated public func onScrollGeometryChange<T>(
        for type: T.Type,
        of transform: @escaping (ScrollGeometry) -> T,
        action: @escaping (_ oldValue: T, _ newValue: T) -> Void
    ) -> some View where T: Equatable {
        modifier(ScrollGeometryModifier(transform: transform, action: action))
    }
}
