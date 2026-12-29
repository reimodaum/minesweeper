import AppKit
import Testing
@testable import Minesweeper

@MainActor
struct GameViewMouseTests {
    private let view: GameView
    private let window: NSWindow
    private let layout: BoardLayout

    private static let center = Position(row: 1, column: 1)
    private static let mines: Set<Position> = [Position(row: 0, column: 0), Position(row: 2, column: 2)]

    init() {
        let difficulty = Difficulty(rows: 9, columns: 9, mines: 2)
        view = GameView(minefield: Minefield(difficulty: difficulty, minePositions: Self.mines))
        layout = BoardLayout(difficulty: difficulty)
        window = NSWindow(contentRect: view.frame, styleMask: [.titled], backing: .buffered, defer: true)
        window.contentView = view
    }

    @Test func leftClickReveals() {
        click(.left, at: Self.center)

        #expect(view.minefield[Self.center].cover == .revealed)
    }

    @Test func rightClickTogglesFlag() {
        click(.right, at: Self.center)
        #expect(view.minefield[Self.center].cover == .flagged)

        click(.right, at: Self.center)
        #expect(view.minefield[Self.center].cover == .hidden)
    }

    @Test func controlClickFlagsWithoutRevealing() {
        send(.leftMouseDown, at: Self.center, modifiers: .control)
        send(.leftMouseUp, at: Self.center, modifiers: .control)

        #expect(view.minefield[Self.center].cover == .flagged)
    }

    @Test func middleClickChords() {
        prepareSatisfiedNumber()

        click(.middle, at: Self.center)

        assertNeighborsOpened()
    }

    @Test func leftAndRightTogetherChordAndSuppressReveal() {
        prepareSatisfiedNumber()

        send(.leftMouseDown, at: Self.center)
        send(.rightMouseDown, at: Self.center)
        send(.rightMouseUp, at: Self.center)
        send(.leftMouseUp, at: Self.center)

        assertNeighborsOpened()
        #expect(view.minefield[Self.mines.first!].cover == .flagged)
    }

    @Test func optionClickChords() {
        prepareSatisfiedNumber()

        send(.leftMouseDown, at: Self.center, modifiers: .option)
        send(.leftMouseUp, at: Self.center, modifiers: .option)

        assertNeighborsOpened()
    }

    @Test func releasingOutsideBoardDoesNothing() {
        send(.leftMouseDown, at: Self.center)
        sendRaw(.leftMouseUp, at: NSPoint(x: 1, y: 1))

        #expect(view.minefield.status == .ready)
    }

    @Test func releaseWithoutPressDoesNothing() {
        send(.leftMouseUp, at: Self.center)

        #expect(view.minefield.status == .ready)
    }

    @Test func newGameDuringPressDoesNotRevealOnRelease() {
        send(.leftMouseDown, at: Self.center)
        view.newGame()
        send(.leftMouseUp, at: Self.center)

        #expect(view.minefield.status == .ready)
    }

    @Test func losingKeyWindowClearsStuckButtons() {
        send(.rightMouseDown, at: Position(row: 5, column: 5))
        NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: window)

        click(.left, at: Self.center)

        #expect(view.minefield[Self.center].cover == .revealed)
    }

    @Test func controlClickWithRightPressTogglesFlagOnce() {
        send(.leftMouseDown, at: Self.center, modifiers: .control)
        send(.rightMouseDown, at: Self.center)
        send(.rightMouseUp, at: Self.center)
        send(.leftMouseUp, at: Self.center, modifiers: .control)

        #expect(view.minefield[Self.center].cover == .flagged)
    }

    private enum Button { case left, right, middle }

    private func prepareSatisfiedNumber() {
        click(.left, at: Self.center)
        Self.mines.forEach { click(.right, at: $0) }
        #expect(view.minefield[Self.center].adjacentMines == 2)
    }

    private func assertNeighborsOpened() {
        let safeNeighbors = view.minefield.neighbors(of: Self.center).filter { !Self.mines.contains($0) }
        #expect(safeNeighbors.allSatisfy { view.minefield[$0].cover == .revealed })
        #expect(view.minefield.status != .lost)
    }

    private func click(_ button: Button, at position: Position) {
        switch button {
        case .left:
            send(.leftMouseDown, at: position)
            send(.leftMouseUp, at: position)
        case .right:
            send(.rightMouseDown, at: position)
            send(.rightMouseUp, at: position)
        case .middle:
            send(.otherMouseDown, at: position)
            send(.otherMouseUp, at: position)
        }
    }

    private func send(_ type: NSEvent.EventType, at position: Position, modifiers: NSEvent.ModifierFlags = []) {
        let rect = layout.rect(for: position)
        sendRaw(type, at: NSPoint(x: rect.midX, y: rect.midY), modifiers: modifiers)
    }

    private func sendRaw(_ type: NSEvent.EventType, at viewPoint: NSPoint, modifiers: NSEvent.ModifierFlags = []) {
        let event = mouseEvent(type, at: view.convert(viewPoint, to: nil), modifiers: modifiers)
        switch type {
        case .leftMouseDown: view.mouseDown(with: event)
        case .leftMouseUp: view.mouseUp(with: event)
        case .rightMouseDown: view.rightMouseDown(with: event)
        case .rightMouseUp: view.rightMouseUp(with: event)
        case .otherMouseDown: view.otherMouseDown(with: event)
        case .otherMouseUp: view.otherMouseUp(with: event)
        default: Issue.record("Unsupported event type \(type)")
        }
    }

    private func mouseEvent(_ type: NSEvent.EventType, at windowPoint: NSPoint, modifiers: NSEvent.ModifierFlags) -> NSEvent {
        let event = NSEvent.mouseEvent(
            with: type, location: windowPoint, modifierFlags: modifiers, timestamp: 0,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
        )!
        guard type == .otherMouseDown || type == .otherMouseUp, let cgEvent = event.cgEvent else { return event }
        cgEvent.setIntegerValueField(.mouseEventButtonNumber, value: 2)
        return NSEvent(cgEvent: cgEvent)!
    }
}
