// Controls and containers: one program compiled against Apple's SwiftUI, run on Apple's and, unchanged, on ours
// (run.sh).  Per case: the fitting size, and the pixels of the view in an offscreen window (written as PNG and raw RGBA
// to the directory given as first argument).  A second argument limits the run to the cases whose names contain it.
import AppKit
import SwiftUI

struct Holder<V: View>: View {
    @State var flag = true
    @State var text = "Text"
    @State var value = 0.4
    @State var count = 2
    @State var date = Date(timeIntervalSince1970: 1_700_000_000)
    @State var color = Color.red
    let make: (Binding<Bool>, Binding<String>, Binding<Double>, Binding<Int>) -> V
    var body: some View { make($flag, $text, $value, $count) }
}

func held<V: View>(@ViewBuilder _ make: @escaping (Binding<Bool>, Binding<String>, Binding<Double>, Binding<Int>) -> V) -> AnyView {
    AnyView(Holder(make: make))
}

func v<V: View>(@ViewBuilder _ make: () -> V) -> AnyView { AnyView(make()) }

let cases: [(String, AnyView)] = [
    ("text", v { Text("Hello, world") }),
    ("text-styles", v { VStack { Text("Title").font(.title); Text("Head").font(.headline); Text("Cap").font(.caption) } }),
    ("text-markdown", v { Text("a **bold** and *italic* word") }),
    ("text-lines", v { Text("one two three four five six seven eight nine ten").frame(width: 100) }),
    ("button", v { Button("Button") {} }),
    ("button-bordered", v { Button("Button") {}.buttonStyle(.bordered) }),
    ("button-prominent", v { Button("Button") {}.buttonStyle(.borderedProminent) }),
    ("button-borderless", v { Button("Button") {}.buttonStyle(.borderless) }),
    ("button-plain", v { Button("Button") {}.buttonStyle(.plain) }),
    ("button-link", v { Button("Button") {}.buttonStyle(.link) }),
    ("button-large", v { Button("Button") {}.controlSize(.large) }),
    ("button-small", v { Button("Button") {}.controlSize(.small) }),
    ("button-mini", v { Button("Button") {}.controlSize(.mini) }),
    ("button-disabled", v { Button("Button") {}.disabled(true) }),
    ("toggle", held { flag, _, _, _ in Toggle("Toggle", isOn: flag) }),
    ("toggle-switch", held { flag, _, _, _ in Toggle("Toggle", isOn: flag).toggleStyle(.switch) }),
    ("toggle-button", held { flag, _, _, _ in Toggle("Toggle", isOn: flag).toggleStyle(.button) }),
    ("textfield", held { _, text, _, _ in TextField("name", text: text).frame(width: 150) }),
    ("textfield-plain", held { _, text, _, _ in TextField("name", text: text).textFieldStyle(.plain).frame(width: 150) }),
    ("securefield", held { _, text, _, _ in SecureField("pw", text: text).frame(width: 150) }),
    ("slider", held { _, _, value, _ in Slider(value: value).frame(width: 150) }),
    ("stepper", held { _, _, _, count in Stepper("Count", value: count) }),
    ("picker", held { _, _, _, count in Picker("Pick", selection: count) { Text("One").tag(1); Text("Two").tag(2) } }),
    ("picker-segmented", held { _, _, _, count in Picker("Pick", selection: count) { Text("One").tag(1); Text("Two").tag(2) }.pickerStyle(.segmented) }),
    ("picker-radio", held { _, _, _, count in Picker("Pick", selection: count) { Text("One").tag(1); Text("Two").tag(2) }.pickerStyle(.radioGroup) }),
    ("progress", v { ProgressView(value: 0.4).frame(width: 150) }),
    ("progress-circular", v { ProgressView(value: 0.4).progressViewStyle(.circular) }),
    ("progress-spinner", v { ProgressView() }),
    ("gauge", v { Gauge(value: 0.4) { Text("G") }.frame(width: 150) }),
    ("gauge-circular", v { Gauge(value: 0.4) { Text("G") }.gaugeStyle(.accessoryCircular) }),
    ("datepicker", v { DatePicker("Date", selection: .constant(Date(timeIntervalSince1970: 1_700_000_000))) }),
    ("colorpicker", v { ColorPicker("Color", selection: .constant(Color.red)) }),
    ("menu", v { Menu("Menu") { Button("A") {}; Button("B") {} } }),
    ("link", v { Link("Link", destination: URL(string: "https://example.org")!) }),
    ("label", v { Label("Trash", systemImage: "trash") }),
    ("label-titleonly", v { Label("Trash", systemImage: "trash").labelStyle(.titleOnly) }),
    ("label-icononly", v { Label("Trash", systemImage: "trash").labelStyle(.iconOnly) }),
    ("labeled", v { LabeledContent("Name", value: "Value").frame(width: 200) }),
    ("divider", v { VStack { Text("a"); Divider(); Text("b") }.frame(width: 80) }),
    ("groupbox", v { GroupBox("Box") { Text("inside") } }),
    ("disclosure", v { DisclosureGroup("More") { Text("inside") }.frame(width: 150) }),
    ("disclosure-open", v { DisclosureGroup("More", isExpanded: .constant(true)) { Text("inside") }.frame(width: 150) }),
    ("controlgroup", v { ControlGroup { Button("One") {}; Button("Two") {} } }),
    ("unavailable", v { ContentUnavailableView("Nothing", systemImage: "tray", description: Text("Empty")).frame(width: 250, height: 200) }),
    ("texteditor", held { _, text, _, _ in TextEditor(text: text).frame(width: 120, height: 60) }),
    ("font-title2", v { Text("Nothing").font(.title2) }),
    ("font-title2-bold", v { Text("Nothing").font(.title2.bold()) }),
    ("label-style-font", v { Label("Nothing", systemImage: "tray").labelStyle(BigTitle()) }),
    ("form", held { flag, text, _, _ in Form { TextField("Name", text: text); Toggle("On", isOn: flag) }.frame(width: 250) }),
    ("form-grouped", held { flag, text, _, _ in Form { TextField("Name", text: text); Toggle("On", isOn: flag) }.formStyle(.grouped).frame(width: 300, height: 120) }),
    ("list", v { List { Text("a"); Text("b") }.frame(width: 150, height: 100) }),
    ("section", v { List { Section("Head") { Text("a") } }.frame(width: 150, height: 100) }),
    ("viewthatfits", v { ViewThatFits { Text("a very long label indeed"); Text("short") }.frame(width: 60) }),
    ("timeline", v { TimelineView(.everyMinute) { _ in Text("tick") } }),
    ("canvas", v { Canvas { ctx, size in ctx.fill(Path(ellipseIn: CGRect(origin: .zero, size: size)), with: .color(.blue)); ctx.draw(Text("c"), at: CGPoint(x: size.width / 2, y: size.height / 2)) }.frame(width: 60, height: 40) }),
    ("shapes", v { HStack { Circle().fill(.red); RoundedRectangle(cornerRadius: 8).stroke(.blue, lineWidth: 3); Capsule().fill(.green) }.frame(width: 120, height: 40) }),
    ("gradient", v { Rectangle().fill(LinearGradient(colors: [.red, .blue], startPoint: .leading, endPoint: .trailing)).frame(width: 100, height: 30) }),
    ("color-gradient", v { Rectangle().fill(Color.blue.gradient).frame(width: 40, height: 40) }),
    ("material", v { ZStack { Color.red; Text("m").padding().background(.regularMaterial) }.frame(width: 80, height: 60) }),
    ("shadow", v { Color.white.frame(width: 40, height: 40).shadow(radius: 5).padding(10) }),
    ("blur", v { Text("blur").blur(radius: 2).padding() }),
    ("opacity-rotate", v { Text("turn").rotationEffect(.degrees(30)).opacity(0.5).frame(width: 60, height: 60) }),
    ("scale-offset", v { Text("big").scaleEffect(2).offset(x: 5).frame(width: 60, height: 40) }),
    ("clip", v { Color.blue.frame(width: 40, height: 40).clipShape(Circle()) }),
    ("mask", v { Color.blue.frame(width: 40, height: 40).mask(Text("M").font(.largeTitle)) }),
    ("overlay-border", v { Text("o").padding().overlay(alignment: .topTrailing) { Circle().frame(width: 6, height: 6) }.border(.red, width: 2) }),
    ("cornerradius", v { Text("c").padding().background(.yellow, in: .rect(cornerRadius: 6)) }),
    ("foreground", v { Text("s").foregroundStyle(.secondary) }),
    ("tint", held { flag, _, _, _ in Toggle("t", isOn: flag).toggleStyle(.switch).tint(.orange) }),
    ("badge-list", v { List { Text("a").badge(3) }.frame(width: 150, height: 60) }),
    ("redacted", v { Text("secret").redacted(reason: .placeholder) }),
    ("help", v { Text("h").help("tip") }),
    ("monospaced", v { Text("1234").monospacedDigit().kerning(2).underline().strikethrough() }),
    ("textcase", v { Text("upper").textCase(.uppercase) }),
    ("truncate", v { Text("truncated in the middle somewhere").lineLimit(1).truncationMode(.middle).frame(width: 90) }),
    ("lineSpacing", v { Text("a\nb").lineSpacing(8).multilineTextAlignment(.center) }),
    ("dynamic-text", v { Text(Date(timeIntervalSince1970: 0), style: .date) }),
    ("format-text", v { Text(1234.5, format: .number) }),
    ("image-nsimage", v { Image(nsImage: NSImage(named: NSImage.folderName)!).resizable().frame(width: 32, height: 32) }),
    ("asyncimage", v { AsyncImage(url: nil).frame(width: 40, height: 40) }),
]

struct BigTitle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: 10) {
            configuration.icon
            configuration.title.font(.title2.bold())
        }
    }
}
