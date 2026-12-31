//
//  MaterialEffectContainerTint.swift
//  SwiftUICore

// MARK: - MaterialEffectContainerTintConfiguration

/// The tints of the shapes of a material effect container, by their tags.
@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
public struct MaterialEffectContainerTintConfiguration: Equatable {
    public struct Element: Equatable {
        public var tags: _ShapeSet.Tags
        public var color: Color.ResolvedHDR

        public init(tags: _ShapeSet.Tags, color: Color.ResolvedHDR) {
            self.tags = tags
            self.color = color
        }
    }

    public var elements: [Element]

    public init() {
        elements = []
    }
}

private struct MaterialEffectContainerTintKey: EnvironmentKey {
    static var defaultValue: MaterialEffectContainerTintConfiguration { .init() }
}

@_spi(ForSwiftUIOnly)
@available(SwiftUI_v6_0, *)
extension EnvironmentValues {
    public var materialEffectContainerTintConfiguration: MaterialEffectContainerTintConfiguration {
        get { self[MaterialEffectContainerTintKey.self] }
        set { self[MaterialEffectContainerTintKey.self] = newValue }
    }
}
