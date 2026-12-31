//
//  ViewGraphHostUpdate.swift
//  SwiftUICore
//
//  Written for pearOS (BSD-2-Clause).  The update lock and transaction as AppKit uses them around changes to the views
//  it hosts.  In SwiftUICore of macOS 26.7.2 each of these only forwards to the update machinery (docs/SWIFTUICORE.md).

@available(SwiftUI_v6_0, *)
public struct ViewGraphHostUpdate {
    public static var isOwner: Bool {
        Update.isOwner
    }

    public static func lock() {
        Update.lock()
    }

    public static func unlock() {
        Update.unlock()
    }

    public static func begin() {
        Update.begin()
    }

    public static func end() {
        Update.end()
    }

    public static func enqueueAction(_ action: @escaping () -> Void) {
        Update.enqueueAction(action)
    }
}
