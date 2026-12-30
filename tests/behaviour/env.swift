// EnvironmentValues keys: what a view inside a window reads, by default and under modifiers.  Same program on Apple's
// SwiftUI and, unchanged, on ours; the outputs are compared (run.sh).
import AppKit
import SwiftUI

struct Dump: View {
    let tag: String
    @Environment(\.self) var all
    var body: some View {
        let _ = dump()
        Color.clear.frame(width: 1, height: 1)
    }

    func dump() {
        var lines: [String] = []
        func p(_ k: String, _ v: Any?) { lines.append("\(tag) \(k): \(v.map { "\($0)" } ?? "nil")") }
        let e = all
        p("colorScheme", e.colorScheme)
        p("colorSchemeContrast", e.colorSchemeContrast)
        p("displayScale>=1", e.displayScale >= 1)
        p("pixelLength*displayScale", e.pixelLength * e.displayScale)
        p("font", e.font)
        p("locale", e.locale.identifier)
        p("calendar", e.calendar.identifier)
        p("timeZone", e.timeZone.identifier)
        p("layoutDirection", e.layoutDirection)
        p("layoutDirectionBehavior-default", e.multilineTextAlignment)
        p("lineLimit", e.lineLimit)
        p("lineSpacing", e.lineSpacing)
        p("minimumScaleFactor", e.minimumScaleFactor)
        p("truncationMode", e.truncationMode)
        p("allowsTightening", e.allowsTightening)
        p("textCase", e.textCase)
        p("isEnabled", e.isEnabled)
        p("isFocused", e.isFocused)
        p("isPresented", e.isPresented)
        p("controlSize", e.controlSize)
        p("controlActiveState", e.controlActiveState)
        p("imageScale", e.imageScale)
        p("symbolRenderingMode", e.symbolRenderingMode)
        p("legibilityWeight", e.legibilityWeight)
        p("dynamicTypeSize", e.dynamicTypeSize)
        p("sizeCategory", e.sizeCategory)
        p("horizontalSizeClass", e.horizontalSizeClass)
        p("verticalSizeClass", e.verticalSizeClass)
        p("scenePhase", e.scenePhase)
        p("reduceMotion", e.accessibilityReduceMotion)
        p("reduceTransparency", e.accessibilityReduceTransparency)
        p("differentiateWithoutColor", e.accessibilityDifferentiateWithoutColor)
        p("invertColors", e.accessibilityInvertColors)
        p("showButtonShapes", e.accessibilityShowButtonShapes)
        p("voiceOver", e.accessibilityVoiceOverEnabled)
        p("switchControl", e.accessibilitySwitchControlEnabled)
        p("defaultMinListRowHeight", e.defaultMinListRowHeight)
        p("headerProminence", e.headerProminence)
        p("autocorrectionDisabled", e.autocorrectionDisabled)
        p("isLuminanceReduced", e.isLuminanceReduced)
        p("redactionReasons", e.redactionReasons.rawValue)
        p("supportsMultipleWindows", e.supportsMultipleWindows)
        p("supportsImagePlayground-skip", 0)
        p("labelsVisibility", e.labelsVisibility)
        p("isTabBarShowingSections-skip", 0)
        p("presentationMode", e.presentationMode.wrappedValue.isPresented)
        p("editMode-skip", 0)
        p("undoManager", e.undoManager != nil)
        p("openURL", type(of: e.openURL))
        p("dismiss", type(of: e.dismiss))
        p("openWindow", type(of: e.openWindow))
        p("dismissWindow", type(of: e.dismissWindow))
        p("openSettings", type(of: e.openSettings))
        p("openDocument", type(of: e.openDocument))
        p("newDocument", type(of: e.newDocument))
        p("refresh", e.refresh != nil)
        p("dismissSearch", type(of: e.dismissSearch))
        p("isSearching", e.isSearching)
        p("materialActiveAppearance", e.materialActiveAppearance)
        p("appearsActive", e.appearsActive)
        p("springLoadingBehavior", e.springLoadingBehavior)
        p("menuOrder", e.menuOrder)
        p("menuIndicatorVisibility", e.menuIndicatorVisibility)
        p("isScrollEnabled", e.isScrollEnabled)
        p("scrollDismissesKeyboardMode", e.scrollDismissesKeyboardMode)
        p("verticalScrollIndicatorVisibility", e.verticalScrollIndicatorVisibility)
        p("horizontalScrollBounceBehavior", e.horizontalScrollBounceBehavior)
        p("contentTransition-skip", 0)
        p("searchSuggestionsPlacement", e.searchSuggestionsPlacement)
        p("buttonRepeatBehavior", e.buttonRepeatBehavior)
        p("keyboardShortcut", e.keyboardShortcut)
        p("typeSelect-skip", 0)
        lines.forEach { print($0) }
    }
}

setvbuf(stdout, nil, _IONBF, 0)
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
app.appearance = NSAppearance(named: .aqua)
let root = VStack {
    Dump(tag: "plain")
    Dump(tag: "modified")
        .disabled(true)
        .controlSize(.large)
        .imageScale(.small)
        .font(.title)
        .lineLimit(3)
        .environment(\.layoutDirection, .rightToLeft)
}
let window = NSWindow(contentRect: NSRect(x: 100, y: 100, width: 100, height: 100), styleMask: [.titled], backing: .buffered, defer: false)
window.contentView = NSHostingView(rootView: root)
window.orderFrontRegardless()
DispatchQueue.main.asyncAfter(deadline: .now() + 1) { exit(0) }
app.run()
