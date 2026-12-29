//
//  NSHostingMenu.swift
//  SwiftUI
//
//  Written for pearOS (BSD-2-Clause).  `NSHostingMenu`: an NSMenu whose items come from SwiftUI views.  The views are
//  rendered in a hosting view without a window each time the menu is about to be shown.

#if os(macOS)

public import AppKit
@_spi(ForSwiftUIOnly)
import SwiftUICore

@available(macOS 14.4, *)
public class NSHostingMenu<Content>: NSMenu, NSMenuDelegate where Content: View {
    public var rootView: Content {
        didSet { rebuild() }
    }

    public required init(rootView: Content) {
        self.rootView = rootView
        super.init(title: "")
        autoenablesItems = false
        delegate = self
        rebuild()
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func menuNeedsUpdate(_ menu: NSMenu) {
        rebuild()
    }

    private func rebuild() {
        let host = NSHostingView(rootView: HostingMenuReader(content: rootView) { [weak self] list in
            self?.items = list.menuItems
        })
        host.frame = NSRect(x: 0, y: 0, width: 100, height: 100)
        host.layoutSubtreeIfNeeded()
    }
}

private struct HostingMenuReader<Content: View>: View {
    var content: Content
    var found: (PlatformItemList) -> Void

    var body: some View {
        PlatformItemListReader(flags: AllPlatformItemListFlags.self) { list -> Color in
            found(list)
            return Color.clear
        } source: {
            // only this style puts the button's action into the item
            content.buttonStyle(PlatformItemListButtonStyle())
        }
    }
}

#endif
