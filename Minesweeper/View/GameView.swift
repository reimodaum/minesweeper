import AppKit

final class GameView: NSView {
    var onWin: ((Difficulty, Int) -> Void)?

    private(set) var minefield: Minefield
    private var layout: BoardLayout
    private var timer: Timer?
    private var startUptime: TimeInterval?
    private var finalSeconds = 0

    private var pointer: NSPoint?
    private var leftDown = false
    private var rightDown = false
    private var middleDown = false
    private var chording = false
    private var suppressLeftRelease = false
    private var controlClicking = false
    private var trackingFace = false

    convenience init(difficulty: Difficulty, marksEnabled: Bool) {
        self.init(minefield: Minefield(difficulty: difficulty, marksEnabled: marksEnabled))
    }

    init(minefield: Minefield) {
        self.minefield = minefield
        layout = BoardLayout(difficulty: minefield.difficulty)
        super.init(frame: NSRect(origin: .zero, size: layout.size))
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override var isFlipped: Bool { true }

    override func viewWillMove(toWindow newWindow: NSWindow?) {
        if let window {
            NotificationCenter.default.removeObserver(self, name: NSWindow.didResignKeyNotification, object: window)
        }
        if let newWindow {
            NotificationCenter.default.addObserver(
                self, selector: #selector(windowDidResignKey), name: NSWindow.didResignKeyNotification, object: newWindow
            )
        } else {
            stopTimer()
        }
    }

    var preferredSize: NSSize { layout.size }

    var marksEnabled: Bool {
        get { minefield.marksEnabled }
        set { minefield.marksEnabled = newValue }
    }

    func newGame(difficulty: Difficulty? = nil) {
        stopTimer()
        startUptime = nil
        finalSeconds = 0
        chording = false
        trackingFace = false
        suppressLeftRelease = leftDown
        let difficulty = difficulty ?? minefield.difficulty
        minefield = Minefield(difficulty: difficulty, marksEnabled: minefield.marksEnabled)
        layout = BoardLayout(difficulty: difficulty)
        needsDisplay = true
    }

    // MARK: - Drawing

    override func draw(_ dirtyRect: NSRect) {
        Palette.surface.setFill()
        bounds.fill()
        ClassicDrawing.bevel(bounds, width: BoardLayout.outerBevel, raised: true)

        ClassicDrawing.bevel(layout.headerRect, width: BoardLayout.headerBevel, raised: false)
        ClassicDrawing.ledCounter(minefield.remainingMineCount, in: layout.mineCounterRect)
        ClassicDrawing.ledCounter(displayedSeconds, in: layout.timerRect)
        ClassicDrawing.face(faceExpression, in: layout.faceRect, pressed: isFacePressed)

        ClassicDrawing.bevel(layout.boardFrameRect, width: BoardLayout.boardBevel, raised: false)
        let pressed = pressedCells
        for row in 0..<minefield.rows {
            for column in 0..<minefield.columns {
                let position = Position(row: row, column: column)
                let rect = layout.rect(for: position)
                guard rect.intersects(dirtyRect) else { continue }
                drawCell(at: position, in: rect, pressed: pressed.contains(position))
            }
        }
    }

    private func drawCell(at position: Position, in rect: NSRect, pressed: Bool) {
        let cell = minefield[position]
        let gameLost = minefield.status == .lost

        if cell.cover == .revealed {
            let exploded = position == minefield.explodedPosition
            ClassicDrawing.openCell(rect, background: exploded ? Palette.explosion : Palette.surface)
            if cell.isMine {
                ClassicDrawing.mine(in: rect)
            } else if cell.adjacentMines > 0 {
                ClassicDrawing.glyph("\(cell.adjacentMines)", color: Palette.number(cell.adjacentMines), in: rect)
            }
        } else if gameLost && cell.isMine && cell.cover != .flagged {
            ClassicDrawing.openCell(rect)
            ClassicDrawing.mine(in: rect)
        } else if gameLost && cell.cover == .flagged && !cell.isMine {
            ClassicDrawing.openCell(rect)
            ClassicDrawing.mine(in: rect)
            ClassicDrawing.cross(in: rect)
        } else if pressed {
            ClassicDrawing.openCell(rect)
            if cell.cover == .questioned {
                ClassicDrawing.glyph("?", color: Palette.ink, in: rect)
            }
        } else {
            ClassicDrawing.hiddenCell(rect)
            switch cell.cover {
            case .flagged: ClassicDrawing.flag(in: rect)
            case .questioned: ClassicDrawing.glyph("?", color: Palette.ink, in: rect)
            case .hidden, .revealed: break
            }
        }
    }

    private var pressedCells: Set<Position> {
        guard minefield.status.isActive, !trackingFace, !controlClicking,
              let pointer, let hovered = layout.position(at: pointer) else { return [] }
        if chording {
            return Set(([hovered] + minefield.neighbors(of: hovered)).filter { minefield[$0].cover.isOpenable })
        }
        if leftDown && !suppressLeftRelease && minefield[hovered].cover.isOpenable {
            return [hovered]
        }
        return []
    }

    private var isFacePressed: Bool {
        trackingFace && pointer.map(layout.faceRect.contains) == true
    }

    private var faceExpression: FaceExpression {
        switch minefield.status {
        case .won: return .cool
        case .lost: return .dead
        case .ready, .playing:
            let pressingBoard = (leftDown && !trackingFace && !controlClicking && !suppressLeftRelease) || chording
            return pressingBoard ? .surprised : .smiling
        }
    }

    private var displayedSeconds: Int {
        switch minefield.status {
        case .ready: 0
        case .playing: displayedSecondsWhilePlaying
        case .won, .lost: finalSeconds
        }
    }

    // MARK: - Mouse handling

    override func mouseDown(with event: NSEvent) {
        pointer = location(of: event)
        suppressLeftRelease = false
        if event.modifierFlags.contains(.control) {
            controlClicking = true
            secondaryPress()
            return
        }
        leftDown = true
        if !rightDown && !middleDown, let pointer, layout.faceRect.contains(pointer) {
            trackingFace = true
        } else if rightDown || middleDown || event.modifierFlags.contains(.option) {
            chording = true
        }
        needsDisplay = true
    }

    override func mouseDragged(with event: NSEvent) {
        track(event)
    }

    override func mouseUp(with event: NSEvent) {
        pointer = location(of: event)
        if controlClicking {
            controlClicking = false
            needsDisplay = true
            return
        }
        guard leftDown else { return }
        leftDown = false
        if trackingFace {
            trackingFace = false
            if let pointer, layout.faceRect.contains(pointer) {
                newGame()
            }
        } else if chording {
            finishChord()
        } else if suppressLeftRelease {
            suppressLeftRelease = false
        } else if let position = hoveredPosition {
            perform { $0.reveal(position) }
        }
        needsDisplay = true
    }

    override func rightMouseDown(with event: NSEvent) {
        pointer = location(of: event)
        rightDown = true
        if leftDown && !trackingFace && !controlClicking {
            chording = true
            needsDisplay = true
        } else if !leftDown && !middleDown && !controlClicking {
            secondaryPress()
        }
    }

    override func rightMouseDragged(with event: NSEvent) {
        track(event)
    }

    override func rightMouseUp(with event: NSEvent) {
        pointer = location(of: event)
        rightDown = false
        if chording && !middleDown {
            finishChord()
        }
        needsDisplay = true
    }

    override func otherMouseDown(with event: NSEvent) {
        guard event.buttonNumber == 2 else { return }
        pointer = location(of: event)
        middleDown = true
        if !trackingFace {
            chording = true
        }
        needsDisplay = true
    }

    override func otherMouseDragged(with event: NSEvent) {
        track(event)
    }

    override func otherMouseUp(with event: NSEvent) {
        guard event.buttonNumber == 2 else { return }
        pointer = location(of: event)
        middleDown = false
        if chording {
            finishChord()
        }
        needsDisplay = true
    }

    private var hoveredPosition: Position? {
        pointer.flatMap(layout.position(at:))
    }

    private func location(of event: NSEvent) -> NSPoint {
        convert(event.locationInWindow, from: nil)
    }

    private func track(_ event: NSEvent) {
        pointer = location(of: event)
        needsDisplay = true
    }

    private func secondaryPress() {
        if let position = hoveredPosition {
            perform { $0.toggleMark(position) }
        }
        needsDisplay = true
    }

    private func finishChord() {
        chording = false
        suppressLeftRelease = leftDown
        if let position = hoveredPosition {
            perform { $0.chord(position) }
        }
    }

    @objc private func windowDidResignKey(_ notification: Notification) {
        resetMouseState()
        needsDisplay = true
    }

    private func resetMouseState() {
        leftDown = false
        rightDown = false
        middleDown = false
        chording = false
        suppressLeftRelease = false
        controlClicking = false
        trackingFace = false
    }

    // MARK: - Game state

    private func perform(_ action: (inout Minefield) -> Void) {
        let previousStatus = minefield.status
        action(&minefield)
        guard minefield.status != previousStatus else { return }

        switch minefield.status {
        case .playing:
            startUptime = ProcessInfo.processInfo.systemUptime
            startTimer()
        case .won, .lost:
            finalSeconds = previousStatus == .ready ? 1 : displayedSecondsWhilePlaying
            stopTimer()
            if minefield.status == .won {
                let difficulty = minefield.difficulty
                let seconds = finalSeconds
                DispatchQueue.main.async { [weak self] in
                    self?.onWin?(difficulty, seconds)
                }
            }
        case .ready:
            break
        }
    }

    private var displayedSecondsWhilePlaying: Int {
        let now = ProcessInfo.processInfo.systemUptime
        return min(999, Int(now - (startUptime ?? now)) + 1)
    }

    private func startTimer() {
        stopTimer()
        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] timer in
            guard let self else {
                timer.invalidate()
                return
            }
            MainActor.assumeIsolated {
                self.setNeedsDisplay(self.layout.timerRect)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
