//
//  Subview.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

@_spi(ForSwiftUIOnly) public import SwiftUICore

@_spi(DoNotImportVariadicView)
extension Subview {
    @available(*, deprecated, renamed: "containerValues")
    public var traits: TraitValues {
        TraitValues(base: base.traits)
    }
}
