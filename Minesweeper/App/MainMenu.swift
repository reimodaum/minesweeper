import AppKit

@MainActor
enum MainMenu {
    static func build(target: AppDelegate) -> NSMenu {
        let mainMenu = NSMenu()
        mainMenu.addItem(submenuItem(applicationMenu()))
        mainMenu.addItem(submenuItem(gameMenu(target: target)))
        mainMenu.addItem(submenuItem(editMenu()))
        let windowMenu = windowMenu()
        mainMenu.addItem(submenuItem(windowMenu))
        NSApp.windowsMenu = windowMenu
        return mainMenu
    }

    private static func submenuItem(_ menu: NSMenu) -> NSMenuItem {
        let item = NSMenuItem()
        item.submenu = menu
        return item
    }

    private static func applicationMenu() -> NSMenu {
        let menu = NSMenu(title: "Minesweeper")
        menu.addItem(withTitle: "About Minesweeper", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Hide Minesweeper", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = menu.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        menu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Minesweeper", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        return menu
    }

    private static func gameMenu(target: AppDelegate) -> NSMenu {
        let menu = NSMenu(title: "Game")

        let newGame = menu.addItem(withTitle: "New", action: #selector(AppDelegate.newGame(_:)), keyEquivalent: "n")
        newGame.target = target
        let newGameF2 = menu.addItem(withTitle: "New", action: #selector(AppDelegate.newGame(_:)), keyEquivalent: functionKey(NSF2FunctionKey))
        newGameF2.keyEquivalentModifierMask = []
        newGameF2.target = target
        newGameF2.isHidden = true
        newGameF2.allowsKeyEquivalentWhenHidden = true

        menu.addItem(.separator())
        for (index, level) in DifficultyLevel.allCases.enumerated() {
            let title = level == .custom ? "Custom…" : level.title
            let item = menu.addItem(withTitle: title, action: #selector(AppDelegate.selectDifficulty(_:)), keyEquivalent: "\(index + 1)")
            item.representedObject = level.rawValue
            item.target = target
        }

        menu.addItem(.separator())
        let marks = menu.addItem(withTitle: "Marks (?)", action: #selector(AppDelegate.toggleMarks(_:)), keyEquivalent: "")
        marks.target = target

        menu.addItem(.separator())
        let bestTimes = menu.addItem(withTitle: "Best Times…", action: #selector(AppDelegate.showBestTimes(_:)), keyEquivalent: "")
        bestTimes.target = target
        return menu
    }

    private static func editMenu() -> NSMenu {
        let menu = NSMenu(title: "Edit")
        menu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        let redo = menu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        menu.addItem(.separator())
        menu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        menu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        menu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        menu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        return menu
    }

    private static func windowMenu() -> NSMenu {
        let menu = NSMenu(title: "Window")
        menu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        menu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        return menu
    }

    private static func functionKey(_ key: Int) -> String {
        String(Character(UnicodeScalar(UInt16(key))!))
    }
}
