import SwiftUI
let list: [(String, Color)] = [("primary", .primary), ("secondary", .secondary), ("red", .red), ("orange", .orange), ("yellow", .yellow), ("green", .green), ("mint", .mint), ("teal", .teal), ("cyan", .cyan), ("blue", .blue), ("indigo", .indigo), ("purple", .purple), ("pink", .pink), ("brown", .brown), ("gray", .gray), ("accent", .accentColor)]
for scheme in [ColorScheme.light, .dark] {
    var env = EnvironmentValues()
    env.colorScheme = scheme
    for (n, c) in list {
        let r = c.resolve(in: env)
        print(scheme == .light ? "light" : "dark", n, String(format: "%.3f %.3f %.3f %.3f", r.red, r.green, r.blue, r.opacity))
    }
}
