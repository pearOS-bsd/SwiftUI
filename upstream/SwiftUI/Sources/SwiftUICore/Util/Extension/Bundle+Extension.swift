//
//  Bundle+Extension.swift
//  SwiftUICore

package import Foundation

/* SwiftUI Addition Begin */

extension Bundle {
    @inline(__always)
    package static var swiftUI: Bundle? {
        if let bundle = Bundle(identifier: "org.pearos.SwiftUI") {
            return bundle
        }
        #if canImport(Darwin) && !SWIFTUI_XCFRAMEWORK_BUILD
        let candidates = [
            Bundle.main.resourceURL,
            Bundle.swiftUICore.resourceURL,
            Bundle.main.bundleURL,
            Bundle.swiftUICore.bundleURL.deletingLastPathComponent(),
        ]
        for candidate in candidates {
            if let url = candidate?.appendingPathComponent("SwiftUI_SwiftUI.bundle"),
               let bundle = Bundle(url: url) {
                return bundle
            }
        }
        #endif
        return nil
    }
}

/* SwiftUI Addition End */
