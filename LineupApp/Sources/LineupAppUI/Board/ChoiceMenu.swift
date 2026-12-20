import AppKit

/// A system menu of choices, made when it is asked for and opened at the pointer with the chosen one under it, as a
/// pop-up button opens.
@MainActor final class ChoiceMenu: NSObject {
    private let choose: @MainActor (String) -> Void

    private init(choose: @escaping @MainActor (String) -> Void) {
        self.choose = choose
    }

    /// The menu of `choices` with `selected` ticked, each item calling `choose` with its choice, and what holds the
    /// items' action, which the caller keeps for as long as the menu is open.
    static func make(_ choices: [String], selected: String,
                     choose: @escaping @MainActor (String) -> Void) -> (menu: NSMenu, handler: ChoiceMenu) {
        let handler = ChoiceMenu(choose: choose)
        let menu = NSMenu()
        menu.autoenablesItems = false
        for choice in choices {
            let item = NSMenuItem(title: choice, action: #selector(picked(_:)), keyEquivalent: "")
            item.target = handler
            item.representedObject = choice
            item.state = choice == selected ? .on : .off
            menu.addItem(item)
        }
        return (menu, handler)
    }

    /// Opens the menu and waits until a choice is made or it is closed.
    static func show(_ choices: [String], selected: String, choose: @escaping @MainActor (String) -> Void) {
        let made = make(choices, selected: selected, choose: choose)
        withExtendedLifetime(made.handler) {
            _ = made.menu.popUp(positioning: made.menu.items.first { $0.state == .on }, at: NSEvent.mouseLocation, in: nil)
        }
    }

    @objc private func picked(_ item: NSMenuItem) {
        guard let choice = item.representedObject as? String else { return }
        choose(choice)
    }
}
