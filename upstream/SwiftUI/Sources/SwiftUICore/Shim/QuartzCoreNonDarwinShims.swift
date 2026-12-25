//
//  QuartzCoreNonDarwinShims.swift
//  SwiftUICore

#if !canImport(QuartzCore)
package import OpenQuartzCoreShims

extension CALayerContentsFormat {
    package static let A8 = CALayerContentsFormat(rawValue: "A8")
}
#endif
