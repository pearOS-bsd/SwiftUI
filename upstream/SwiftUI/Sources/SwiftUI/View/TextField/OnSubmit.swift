//
//  OnSubmit.swift
//  SwiftUI
//
//  Audited for 6.5.4
//  Status: WIP
//  ID: 0E11C1CA9904795DCEBDEA817E4B814F (SwiftUI)

@_spi(ForSwiftUIOnly)
import SwiftUICore

// MARK: - SubmitTriggers

// TODO: View.submitScope(_:)
@available(SwiftUI_v3_0, *)
public struct SubmitTriggers: OptionSet, Sendable {
    public let rawValue: Int

    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    public static var text: SubmitTriggers {
        SubmitTriggers(rawValue: 1 << 0)
    }

    public static var search: SubmitTriggers {
        SubmitTriggers(rawValue: 1 << 2)
    }

    static var collection: SubmitTriggers {
        SubmitTriggers(rawValue: 1 << 3)
    }

    static let all: SubmitTriggers = [.text, .search]
}

// MARK: - View + onSubmit

@available(SwiftUI_v3_0, *)
extension View {
    /// Adds an action to run when the user submits a value from a view below this one.
    nonisolated public func onSubmit(of triggers: SubmitTriggers = .text, _ action: @escaping () -> Void) -> some View {
        modifier(OnSubmitModifier(triggers: triggers, action: action))
    }
}

private struct OnSubmitModifier: ViewModifier {
    var triggers: SubmitTriggers
    var action: () -> Void
    @Environment(\.triggerSubmission) private var outer

    func body(content: Content) -> some View {
        let outer = outer
        return content.environment(\.triggerSubmission, TriggerSubmitAction { fired in
            if !triggers.isDisjoint(with: fired) {
                action()
            }
            outer?(fired)
        })
    }
}

// MARK: - TriggerSubmitAction

struct TriggerSubmitAction {
    var onSubmit: (SubmitTriggers) -> Void

    func callAsFunction(_ triggers: SubmitTriggers) {
        onSubmit(triggers)
    }
}

// MARK: - TriggerSubmissionKey

private struct TriggerSubmissionKey: EnvironmentKey {
    static let defaultValue: TriggerSubmitAction? = nil
}

extension EnvironmentValues {
    var triggerSubmission: TriggerSubmitAction? {
        get { self[TriggerSubmissionKey.self] }
        set { self[TriggerSubmissionKey.self] = newValue }
    }
}

// MARK: - SubmitTriggerSource

protocol SubmitTriggerSource {
    var triggerSubmission: TriggerSubmitAction? { get }
    var sourceTriggers: SubmitTriggers { get }
}

extension SubmitTriggerSource {
    @discardableResult
    func updateTriggersIfNeeded() -> Bool {
        guard let triggerSubmission else {
            return false
        }
        let triggers = sourceTriggers
        dispatchUpdate {
            triggerSubmission(triggers)
        }
        return true
    }

    private func dispatchUpdate(_ action: @escaping () -> Void) {
        Update.dispatchImmediately(reason: nil, action)
    }
}
