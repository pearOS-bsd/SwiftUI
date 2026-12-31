//
//  AppKitAppDelegate.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: CD9513E1DBF2FF41775224EE6D5A7974 (SwiftUI)

#if os(macOS)
@_spi(ForSwiftUIOnly)
import SwiftUICore

class AppDelegate: NSResponder, NSApplicationDelegate {
    var graph: AppGraph
//    var windowsController: AppWindowsController
    private var sceneListVersion: DisplayList.Version = .init()
    private var commandsListVersion: DisplayList.Version = .init()
    private var appDelegate: NSApplicationDelegate? = nil
//    private var menuBarExtrasController: AppMenuBarExtrasController = .init()
//    private var dialogController: AppModalDialogsController = .init()
//    private var badgeSeed: VersionSeedTracker<BadgePreferenceKey> = .init(.invalid)
    var isFinishedLaunching: Bool = false
    var shouldPresentInitialWindowOnLauncher: Bool = true

    init(appGraph: AppGraph) {
        graph = appGraph
        // windowsController
        // SceneNavigationStrategy_Mac.shared
        let delegate: NSApplicationDelegate?
        if let box = AppGraph.delegateBox,
           let appDelegate = box.delegate as? NSApplicationDelegate {
            delegate = appDelegate
        } else {
            delegate = nil
        }
        appDelegate = delegate
        NSMenu._setAlwaysCallDelegateBeforeSidebandUpdaters(true)
        NSMenu._setAlwaysInstallWindowTabItems(true)
        NSDocumentController._setUsingModernDocuments(true)
        super.init()
    }

    required init?(coder: NSCoder) {
        preconditionFailure("Decoding not supported")
    }

    override func responds(to aSelector: Selector!) -> Bool {
        let canDelegateRespond = appDelegate?.responds(to: aSelector) ?? false
        let canSelfRespond = AppDelegate.instancesRespond(to: aSelector)
        return canDelegateRespond || canSelfRespond
    }

    override func forwardingTarget(for aSelector: Selector!) -> Any? {
        appDelegate
    }

    func applicationWillFinishLaunching(_ notification: Notification) {
        // The application's own delegate hears it too; only what we do not implement is forwarded by itself.
        appDelegate?.applicationWillFinishLaunching?(notification)
        Update.begin()
        defer { Update.end() }
        // FIXME
        makeMainMenu(updateImmediately: true)
        commandsListVersion = (graph.rootCommandsList ?? CommandsList(items: [])).version
        graph.addObserver(self)
        // The first scene that is not hidden at launch is the primary one.  When every scene is hidden, the first one
        // still gets its window, which is not put on screen: its content runs, and `openWindow` shows that window
        // (System Settings starts so).
        let items = graph.rootSceneList?.items.filter { $0.kind != .settings } ?? []
        if let item = items.first(where: { $0.defaultVisibility != .hidden }) {
            makeWindow(item)
        } else if let item = items.first {
            makeWindow(item, shown: false)
        }
    }

    /// The windows the scenes have open.
    private var windows: [(id: SceneID, value: AnyHashable?, controller: NSWindowController)] = []

    /// The window of a hidden scene that was not put on screen yet.
    private weak var unshownWindow: NSWindow?

    private func makeWindow(_ item: SceneList.Item, value: AnyHashable? = nil, shown: Bool = true) {
        let sizingOptions: NSHostingSizingOptions = item.resizability == .contentSize
            ? [.minSize, .maxSize]
            : (_SemanticFeature_v4.isEnabled ? .minSize : .standardBounds)
        let maximumFrameLength: CGFloat? = sizingOptions.contains(.maxSize) ? nil : .infinity
        let sceneStorageValues = SceneStorageValues()
        let hostingVC = NSHostingController(
            rootView: item.value.view
                .environment(\.presentedWindowValue, value)
                .rootEnvironment(sceneStorageValues: sceneStorageValues)
                .frame(maxWidth: maximumFrameLength, maxHeight: maximumFrameLength)
        )
        hostingVC.sizingOptions = sizingOptions
        hostingVC.host.frame.size = item.defaultSize ?? WindowSizeConstants.defaultProposedSize.fixingUnspecifiedDimensions()
        /* SwiftUI Addition Begin */
        if let rendererConfiguration = graph.rendererConfiguration {
            hostingVC._rendererConfiguration = rendererConfiguration
        }
        /* SwiftUI Addition End */
        let windowVC = WindowController(hostingVC, item: item, sceneStorageValues: sceneStorageValues)
        windows.append((item.id, value, windowVC))
        if item.cascadeBehavior == .never { windowVC.shouldCascadeWindows = false }
        if shown {
            windowVC.showWindow(nil)
        } else {
            unshownWindow = windowVC.window
        }
        windowVC.applyPlacement()
    }

    private func forgetClosedWindows() {
        windows.removeAll { entry in
            guard let window = entry.controller.window else { return true }
            return !(window.isVisible || window.isMiniaturized || window === unshownWindow)
        }
    }

    private func show(_ window: NSWindow) {
        if window === unshownWindow {
            unshownWindow = nil
        }
        window.deminiaturize(nil)
        window.makeKeyAndOrderFront(nil)
    }

    /// `openWindow(value:)`: the window that presents the value comes forward, or the group gets a new one.
    func openWindow(id: String?, value: AnyHashable, type: Any.Type) -> Bool {
        guard let item = graph.rootSceneList?.items.first(where: { item in
            guard case let .windowGroup(configuration) = item.value,
                  let presented = configuration.presentationDataType, presented == type else { return false }
            return id == nil || item.id == .string(id!)
        }) else { return false }
        forgetClosedWindows()
        if let window = windows.first(where: { $0.id == item.id && $0.value == value })?.controller.window {
            show(window)
            return true
        }
        Update.ensure {
            makeWindow(item, value: value)
        }
        return true
    }

    func openSettings() {
        guard let item = graph.rootSceneList?.items.first(where: { $0.kind == .settings }) else { return }
        forgetClosedWindows()
        if let window = windows.first(where: { $0.id == item.id })?.controller.window {
            show(window)
            return
        }
        Update.ensure {
            makeWindow(item)
        }
    }

    /// `dismissWindow(id:)`: closes the windows of the scene.
    func dismissWindow(id: String) {
        for entry in windows where entry.id == .string(id) {
            entry.controller.window?.performClose(nil)
        }
    }

    /// `openWindow(id:)`: a `Window` scene has one window, which comes to the front; a window group gets a new one.
    func openWindow(id: String) -> Bool {
        guard let item = graph.rootSceneList?.items.first(where: { $0.id == .string(id) }) else { return false }
        forgetClosedWindows()
        if let window = windows.first(where: { $0.id == item.id })?.controller.window,
           item.kind == .singleWindow || window === unshownWindow {
            show(window)
            return true
        }
        Update.ensure {
            makeWindow(item)
        }
        return true
    }

    private func makeMainMenu(updateImmediately: Bool) {
        let list = graph.rootCommandsList ?? CommandsList(items: [])
        var resolved = _ResolvedCommands()
        list.resolveOperations(into: &resolved)
        var environment = graph.environment
        environment.configureForRoot()
        environment.configureForPlatform(traitCollection: nil)
        let items = resolved.mainMenuItems(env: environment)
        AppKitMainMenuItem.updateMainMenu(
            to: items,
            environment: environment,
            focusedValues: graph.focusedValues,
            focusStore: graph.focusStore,
            updateImmediately: updateImmediately
        )
    }
}

extension AppDelegate: AppGraphObserver {
    nonisolated func scenesDidChange(phaseChanged: Bool) {
        MainActor.assumeIsolated {
            Update.begin()
            defer { Update.end() }
            var shouldUpdateMenus = graph.updatePreferences()
            let commandsList = graph.rootCommandsList ?? CommandsList(items: [])
            if commandsListVersion != commandsList.version {
                commandsListVersion = commandsList.version
                shouldUpdateMenus = true
            }
            if shouldUpdateMenus {
                makeMainMenu(updateImmediately: false)
            }
        }
    }

    nonisolated func commandsDidChange() {
        _swiftUIEmptyStub()
    }
}

// MARK: - App Utils

func currentAppName() -> String {
    if let name = Bundle.main.localizedValue(for: "CFBundleDisplayName") {
        return name
    } else if let name = Bundle.main.localizedValue(for: "CFBundleName") {
        return name
    } else {
        return ProcessInfo.processInfo.processName
    }
}

extension Bundle {
    fileprivate func localizedValue(for key: String) -> String? {
        if let localizedInfoDictionary,
           let value = localizedInfoDictionary[key] as? String {
            return value
        } else if let infoDictionary,
                  let value = infoDictionary[key] as? String {
            return value
        } else {
            return nil
        }
    }
}

#endif
