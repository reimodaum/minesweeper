import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    private let preferences = Preferences()
    private var window: NSWindow!
    private var gameView: GameView!

    func applicationDidFinishLaunching(_ notification: Notification) {
        gameView = GameView(difficulty: preferences.difficulty, marksEnabled: preferences.marksEnabled)
        gameView.onWin = { [weak self] difficulty, seconds in
            self?.handleWin(difficulty: difficulty, seconds: seconds)
        }

        window = NSWindow(
            contentRect: NSRect(origin: .zero, size: gameView.preferredSize),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Minesweeper"
        window.contentView = gameView
        window.isReleasedWhenClosed = false
        window.setFrameAutosaveName("MinesweeperWindow")
        if !window.setFrameUsingName("MinesweeperWindow") {
            window.center()
        }
        resizeWindowToFitBoard()
        window.makeKeyAndOrderFront(nil)

        NSApp.mainMenu = MainMenu.build(target: self)
        NSApp.activate()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
        true
    }

    // MARK: - Menu actions

    @objc func newGame(_ sender: Any?) {
        gameView.newGame()
    }

    @objc func selectDifficulty(_ sender: NSMenuItem) {
        guard let identifier = sender.representedObject as? String,
              let level = DifficultyLevel(rawValue: identifier) else { return }
        switch level {
        case .beginner: start(.beginner)
        case .intermediate: start(.intermediate)
        case .expert: start(.expert)
        case .custom: promptCustomDifficulty()
        }
    }

    @objc func toggleMarks(_ sender: NSMenuItem) {
        gameView.marksEnabled.toggle()
        preferences.marksEnabled = gameView.marksEnabled
    }

    @objc func showBestTimes(_ sender: Any?) {
        let lines = [DifficultyLevel.beginner, .intermediate, .expert].map { level in
            let time = preferences.bestTime(for: level).map { "\($0) seconds" } ?? "—"
            return "\(level.title): \(time)"
        }
        let alert = NSAlert()
        alert.messageText = "Fastest Mine Sweepers"
        alert.informativeText = lines.joined(separator: "\n")
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Reset Scores")
        alert.beginSheetModal(for: window) { [weak self] response in
            if response == .alertSecondButtonReturn {
                self?.preferences.resetBestTimes()
            }
        }
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        switch menuItem.action {
        case #selector(selectDifficulty(_:)):
            let current = gameView.minefield.difficulty.level.rawValue
            menuItem.state = (menuItem.representedObject as? String) == current ? .on : .off
        case #selector(toggleMarks(_:)):
            menuItem.state = gameView.marksEnabled ? .on : .off
        default:
            break
        }
        return true
    }

    // MARK: - Private

    private func start(_ difficulty: Difficulty) {
        preferences.difficulty = difficulty
        gameView.newGame(difficulty: difficulty)
        resizeWindowToFitBoard()
    }

    private func resizeWindowToFitBoard() {
        var frame = window.frameRect(forContentRect: NSRect(origin: .zero, size: gameView.preferredSize))
        frame.origin = NSPoint(x: window.frame.minX, y: window.frame.maxY - frame.height)
        if let visible = (window.screen ?? NSScreen.main)?.visibleFrame {
            frame.origin.x = min(max(frame.minX, visible.minX), visible.maxX - frame.width)
            frame.origin.y = min(max(frame.minY, visible.minY), visible.maxY - frame.height)
        }
        window.setFrame(frame, display: true)
    }

    private func promptCustomDifficulty() {
        let current = gameView.minefield.difficulty
        let form = CustomDifficultyForm(difficulty: current)
        let alert = NSAlert()
        alert.messageText = "Custom Field"
        alert.informativeText = """
            Height \(Difficulty.rowRange.lowerBound)–\(Difficulty.rowRange.upperBound), \
            width \(Difficulty.columnRange.lowerBound)–\(Difficulty.columnRange.upperBound), \
            mines \(Difficulty.minimumMines) to (height − 1) × (width − 1).
            """
        alert.accessoryView = form.view
        alert.addButton(withTitle: "OK")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = form.firstField
        alert.beginSheetModal(for: window) { [weak self] response in
            guard response == .alertFirstButtonReturn else { return }
            self?.start(form.difficulty)
        }
    }

    private func handleWin(difficulty: Difficulty, seconds: Int) {
        guard preferences.recordTime(seconds, for: difficulty.level) else { return }
        let alert = NSAlert()
        alert.messageText = "New Best Time!"
        alert.informativeText = "You cleared \(difficulty.level.title) in \(seconds) seconds."
        alert.beginSheetModal(for: window)
    }
}
