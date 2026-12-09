import KeyboardShortcuts

extension KeyboardShortcuts.Name {
    /// Opens and closes the panel; ⌃⌥⌘W until the user changes it (`UI-3`, `UI-15`).
    static let togglePanel = Self("togglePanel", initial: .init(.w, modifiers: [.control, .option, .command]))
}
