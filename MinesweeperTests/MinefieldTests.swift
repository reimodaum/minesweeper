import Testing
@testable import Minesweeper

struct MinefieldTests {
    private static let small = Difficulty(rows: 3, columns: 3, mines: 1)

    private func position(_ row: Int, _ column: Int) -> Position {
        Position(row: row, column: column)
    }

    @Test func firstRevealIsAlwaysSafeAndOpensArea() {
        for _ in 0..<200 {
            var field = Minefield(difficulty: .expert)
            let start = position(Int.random(in: 0..<16), Int.random(in: 0..<30))

            field.reveal(start)

            #expect(field.status == .playing)
            #expect(field[start].cover == .revealed)
            #expect(field[start].adjacentMines == 0)
            #expect(field.cells.count(where: \.isMine) == Difficulty.expert.mines)
        }
    }

    @Test func revealingEmptyCellFloodsRegion() {
        var field = Minefield(difficulty: Difficulty(rows: 9, columns: 9, mines: 1), minePositions: [position(8, 8)])

        field.reveal(position(0, 0))

        #expect(field.status == .won)
        #expect(field.cells.count { $0.cover == .revealed } == 80)
        #expect(field[position(8, 8)].cover == .flagged)
        #expect(field.remainingMineCount == 0)
    }

    @Test func revealingMineLoses() {
        var field = Minefield(difficulty: Self.small, minePositions: [position(1, 1)])

        field.reveal(position(1, 1))

        assertLost(field, explodedAt: position(1, 1))
    }

    @Test func flaggedCellCannotBeRevealed() {
        var field = Minefield(difficulty: Self.small, minePositions: [position(1, 1)])

        field.toggleMark(position(1, 1))
        field.reveal(position(1, 1))

        #expect(field.status == .ready)
        #expect(field[position(1, 1)].cover == .flagged)
        #expect(field.remainingMineCount == 0)
    }

    @Test func toggleMarkCyclesWithoutQuestionMarks() {
        var field = Minefield(difficulty: Self.small, minePositions: [position(1, 1)])
        let target = position(0, 0)

        field.toggleMark(target)
        #expect(field[target].cover == .flagged)
        field.toggleMark(target)
        #expect(field[target].cover == .hidden)
        #expect(field.flagCount == 0)
    }

    @Test func toggleMarkCyclesWithQuestionMarks() {
        var field = Minefield(difficulty: Self.small, minePositions: [position(1, 1)], marksEnabled: true)
        let target = position(0, 0)

        field.toggleMark(target)
        field.toggleMark(target)
        #expect(field[target].cover == .questioned)
        #expect(field.flagCount == 0)

        field.toggleMark(target)
        #expect(field[target].cover == .hidden)
    }

    @Test func chordOpensNeighborsWhenFlagsMatch() {
        let difficulty = Difficulty(rows: 3, columns: 3, mines: 2)
        var field = Minefield(difficulty: difficulty, minePositions: [position(0, 0), position(2, 2)])
        field.reveal(position(1, 1))
        field.toggleMark(position(0, 0))
        field.toggleMark(position(2, 2))

        field.chord(position(1, 1))

        #expect(field.status == .won)
    }

    @Test func chordDoesNothingWhenFlagsDoNotMatch() {
        let difficulty = Difficulty(rows: 3, columns: 3, mines: 2)
        var field = Minefield(difficulty: difficulty, minePositions: [position(0, 0), position(2, 2)])
        field.reveal(position(1, 1))
        field.toggleMark(position(0, 0))

        field.chord(position(1, 1))

        #expect(field.status == .playing)
        #expect(field.cells.count { $0.cover == .revealed } == 1)
    }

    @Test func chordWithWrongFlagLoses() {
        let difficulty = Difficulty(rows: 3, columns: 3, mines: 1)
        var field = Minefield(difficulty: difficulty, minePositions: [position(0, 0)])
        field.reveal(position(1, 1))
        field.toggleMark(position(0, 1))

        field.chord(position(1, 1))

        assertLost(field, explodedAt: position(0, 0))
    }

    @Test func actionsAreIgnoredAfterGameOver() {
        var field = Minefield(difficulty: Self.small, minePositions: [position(1, 1)])
        field.reveal(position(1, 1))

        field.reveal(position(0, 0))
        field.toggleMark(position(0, 1))

        #expect(field[position(0, 0)].cover == .hidden)
        #expect(field[position(0, 1)].cover == .hidden)
    }

    @Test(arguments: [
        (Difficulty.beginner, DifficultyLevel.beginner),
        (Difficulty.intermediate, DifficultyLevel.intermediate),
        (Difficulty.expert, DifficultyLevel.expert),
        (Difficulty(rows: 10, columns: 10, mines: 10), DifficultyLevel.custom),
    ])
    func difficultyLevel(difficulty: Difficulty, level: DifficultyLevel) {
        #expect(difficulty.level == level)
    }

    @Test func customDifficultyIsClamped() {
        let difficulty = Difficulty.custom(rows: 100, columns: 1, mines: 10_000)

        #expect(difficulty == Difficulty(rows: 24, columns: 9, mines: 23 * 8))
    }

    private func assertLost(_ field: Minefield, explodedAt expected: Position) {
        #expect(field.status == .lost)
        #expect(field.explodedPosition == expected)
        #expect(field[expected].cover == .revealed)
    }
}
