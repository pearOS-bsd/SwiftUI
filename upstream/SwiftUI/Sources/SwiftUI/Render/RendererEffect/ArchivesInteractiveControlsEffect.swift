//
//  ArchivesInteractiveControlsEffect.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: Complete

import Foundation
import SwiftUICore

struct ArchivesInteractiveControlsEffect: RendererEffect {
    func effectValue(size: CGSize) -> DisplayList.Effect {
        .properties(.archivesInteractiveControls)
    }
}
