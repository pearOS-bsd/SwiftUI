//
//  ListMenuPickerStyle.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: WIP

import SwiftUICore

// MARK: - ListMenuPickerStyle

struct ListMenuPickerStyle: PickerStyle {
    static func _makeView<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewInputs
    ) -> _ViewOutputs where SelectionValue: Hashable {
        _swiftUIUnimplementedFailure()
    }

    static func _makeViewList<SelectionValue>(
        value: _GraphValue<_PickerValue<Self, SelectionValue>>,
        inputs: _ViewListInputs
    ) -> _ViewListOutputs where SelectionValue: Hashable {
        _swiftUIUnimplementedFailure()
    }
}
