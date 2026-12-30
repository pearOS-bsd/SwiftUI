//
//  AppWindowsController.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 72F61A03E62F0A97E0761B990CF02152 (SwiftUI)

#if os(macOS)
import OpenAttributeGraphShims
@_spi(ForSwiftUIOnly)
import SwiftUICore

final class AppKitWindow: NSWindow {
    var barConfigurations: [ToolbarPlacement.Role: ToolbarAppearanceConfiguration] = [:]
}

// FIXME
final class WindowController<Content>: NSWindowController, NSWindowDelegate where Content: View {
    init(
        _ hostingVC: NSHostingController<Content>,
        item: SceneList.Item,
        sceneStorageValues: SceneStorageValues = SceneStorageValues()
    ) {
        self.hostingVC = hostingVC
        self.item = item
        self.sceneStorageValues = sceneStorageValues
        super.init(window: nil)
        barAppearanceBridge.defaultTitle = item.title
            ?? Text(verbatim: item.kind == .settings ? "\(currentAppName()) Settings" : currentAppName())
        barAppearanceBridge.lastEnvironment = item.environment
        hostingVC.host.delegate = self
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var windowNibName: NSNib.Name? { "" }

    let hostingVC: NSHostingController<Content>

    let item: SceneList.Item

    let sceneStorageValues: SceneStorageValues

    let barAppearanceBridge = BarAppearanceBridge()

    /// "Toggle Sidebar" comes here when the focus is not in the split view: the window's controller is in the chain.
    @objc func toggleSidebar(_ sender: Any?) {
        window?.contentView.flatMap(SidebarToggle.find)?.toggle?()
    }

    override func loadWindow() {
        let window = AppKitWindow(contentViewController: hostingVC)
        window.delegate = self
        self.window = window
    }

    func window(
        _ window: NSWindow,
        willUseFullScreenPresentationOptions options: NSApplication.PresentationOptions
    ) -> NSApplication.PresentationOptions {
        guard let window = window as? AppKitWindow,
              let configuration = window.barConfigurations[.windowToolbar] else {
            return options
        }
        if configuration.fullScreenVisibility.role == .onHover {
            return options.union(.autoHideToolbar)
        }
        return options.subtracting(.autoHideToolbar)
    }

    func window(_ window: NSWindow, willEncodeRestorableState state: NSCoder) {
        state.encode(item.id.description, forKey: sceneIDKey)
        sceneStorageValues.persistValues(to: state)
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        item.change.shouldClose?.shouldClose() ?? true
    }

    func window(_ window: NSWindow, didDecodeRestorableState state: NSCoder) {
        sceneStorageValues.restoreValues(from: state)
    }

    override func windowDidLoad() {
        super.windowDidLoad()
        // The first preference update can occur before the host has a window.
        Update.ensure {
            let host = hostingVC.host
            updateBarAppearanceBridge(preferences: host.viewGraph.preferenceValues(), host: host)
        }
        if let window {
            item.change.apply(to: window)
            if item.change.showsTitle == false || item.change.hidesTitleBar == true {
                barAppearanceBridge.platformStorage.defaultWindowTitleVisibility = .hidden
            }
            if item.kind == .settings {
                window.styleMask.remove([.resizable, .miniaturizable])
                window.toolbarStyle = .preference
            }
        }
        if let window, let restorable = item.change.restorable {
            window.isRestorable = restorable
        }
        if let identifier = item.change.accessibilityIdentifier {
            window?.setAccessibilityIdentifier(identifier)
        }
        sizeAndPlaceWindow()
    }

    private func sizeAndPlaceWindow() {
        guard let window else {
            return
        }
        let proposal = item.defaultSize.map { _ProposedSize($0) } ?? WindowSizeConstants.defaultProposedSize
        window.setContentSize(hostingVC.host.sizeThatFits(proposal))
        // `.windowResizability(.contentSize)`: the window has the sizes its content can have.
        if item.resizability == .contentSize {
            let minimum = hostingVC.host.sizeThatFits(_ProposedSize(width: 0, height: 0))
            let maximum = hostingVC.host.sizeThatFits(_ProposedSize(width: .infinity, height: .infinity))
            if minimum == maximum {
                window.styleMask.remove(.resizable)
            } else {
                window.contentMinSize = minimum
                window.contentMaxSize = maximum
            }
        }
        placeWindow(window)
    }

    /// `defaultWindowPlacement`: after the window is on screen, which is where AppKit cascades it.
    func applyPlacement() {
        guard let window, let provider = item.change.placement, let screen = NSScreen.main else { return }
        let host = hostingVC.host
        let placement = provider.make(
            WindowLayoutRoot { host.sizeThatFits(_ProposedSize(width: $0.width, height: $0.height)) },
            WindowPlacementContext(defaultDisplay: screen.displayProxy)
        )
        if let size = placement.size {
            window.setContentSize(size)
        }
        if let position = placement.position {
            let top = NSScreen.screens.first?.frame.maxY ?? screen.frame.maxY
            window.setFrameTopLeftPoint(NSPoint(x: position.x, y: top - position.y))
        }
    }

    private func placeWindow(_ window: NSWindow) {
        guard let visibleFrame = NSScreen.main?.visibleFrame else {
            return
        }
        let position = item.defaultPosition ?? .center
        let frame = window.frame
        window.setFrameOrigin(CGPoint(
            x: visibleFrame.minX + (visibleFrame.width - frame.width) * position.x,
            y: visibleFrame.maxY - frame.height - (visibleFrame.height - frame.height) * position.y
        ))
    }
}

// MARK: - WindowController + NSHostingViewDelegate [TBA]

extension WindowController: NSHostingViewDelegate {
    func hostingView<V>(_ hostingView: NSHostingView<V>, didMoveTo window: NSWindow?) where V: View {
        guard let window else { return }
        Update.ensure {
            barAppearanceBridge.addPreferences(to: hostingView.viewGraph)
            barAppearanceBridge.platformStorage.defaultWindowTitleVisibility = window.titleVisibility == .hidden ? .hidden : .visible
            barAppearanceBridge.platformStorage.windowTitleBarIsTransparentByDefault = window.titlebarAppearsTransparent
            barAppearanceBridge.updateAllowedBars([.windowToolbar, .windowToolbarItems], viewGraph: hostingView.viewGraph)
            barAppearanceBridge.didMoveToWindow(updateContext: .init(target: hostingView))
        }
        // TODO: Configure the remaining window bridges.
    }

    func hostingView<V>(_ hostingView: NSHostingView<V>, willUpdate environment: inout EnvironmentValues) where V: View {
        barAppearanceBridge.update(environment: &environment)
    }

    func hostingView<V>(_ hostingView: NSHostingView<V>, didUpdate environment: EnvironmentValues) where V: View {
        // TODO: Handle deferred window dismissal.
    }

    func hostingView<V>(_ hostingView: NSHostingView<V>, didChangePreferences preferences: PreferenceValues) where V: View {
        updateBarAppearanceBridge(preferences: preferences, host: hostingView)
        // TODO: Update the remaining window bridges.
    }

    private func updateBarAppearanceBridge<V>(preferences: PreferenceValues, host: NSHostingView<V>) where V: View {
        barAppearanceBridge.updateAllowedBars([.windowToolbar, .windowToolbarItems], viewGraph: host.viewGraph)
        let updates = barAppearanceBridge.preferencesDidChange(
            preferences,
            updateContext: .init(target: host)
        )
        if updates.rawValue & 0x1 != 0 {
            host.invalidateProperties(.environment)
        }
    }
}

// MARK: - RootEnvironmentModifier [FIXME]

extension View {
    func rootEnvironment(
        sceneBridge: SceneBridge? = nil,
        sceneDelegateBox: AnyFallbackDelegateBox? = nil,
        sceneStorageValues: SceneStorageValues? = nil,
        scenePhase: ScenePhase = .background,
        sceneID: SceneID? = nil
    ) -> some View {
        modifier(RootEnvironmentModifier(
            sceneBridge: sceneBridge,
            sceneDelegateBox: sceneDelegateBox,
            sceneStorageValues: sceneStorageValues,
            scenePhase: scenePhase,
            sceneID: sceneID
        ))
    }
}

private struct RootEnvironmentModifier: PrimitiveViewModifier, _GraphInputsModifier {
    weak var sceneBridge: SceneBridge?
    weak var sceneDelegateBox: AnyFallbackDelegateBox?
    weak var sceneStorageValues: SceneStorageValues?
    var scenePhase: ScenePhase
    var sceneID: SceneID?

    static func _makeInputs(
        modifier: _GraphValue<Self>,
        inputs: inout _GraphInputs
    ) {
        inputs.environment = Attribute(
            Child(
                modifier: modifier.value,
                env: inputs.environment
            )
        )
    }

    struct Child: StatefulRule {
        @Attribute var modifier: RootEnvironmentModifier
        @Attribute var env: EnvironmentValues
        var oldModifier: RootEnvironmentModifier?

        typealias Value = EnvironmentValues

        mutating func updateValue() {
            let (modifier, modifierChanged) = $modifier.changedValue()
            let (environment, environmentChanged) = $env.changedValue()
            let shouldUpdate: Bool
            if environmentChanged {
                shouldUpdate = true
            } else if modifierChanged && oldModifier.map({ compareValues($0, modifier) }) != false {
                shouldUpdate = true
            } else if !hasValue {
                shouldUpdate = true
            } else {
                shouldUpdate = false
            }
            guard shouldUpdate else {
                return
            }
            var result = environment
            result[keyPath: SceneBridge.environmentStore] = modifier.sceneBridge
            result.sceneStorageValues = modifier.sceneStorageValues
            result.scenePhase = modifier.scenePhase
            result.sceneID = modifier.sceneID
            if modifier.scenePhase != .active {
                result.redactionReasons.formUnion(.privacy)
            }
            modifier.sceneDelegateBox?.addDelegate(to: &result)
            AppGraph.delegateBox?.addDelegate(to: &result)
            value = result
            oldModifier = modifier
        }
    }
}

private let sceneIDKey = "org.pearos.SwiftUI.sceneID"
#endif
