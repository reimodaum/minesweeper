struct Position: Hashable, Sendable {
    let row: Int
    let column: Int
}

enum CellCover: Sendable {
    case hidden, flagged, questioned, revealed

    var isOpenable: Bool { self == .hidden || self == .questioned }
}

struct Cell: Sendable {
    var isMine = false
    var adjacentMines = 0
    var cover = CellCover.hidden
}

enum GameStatus: Sendable {
    case ready, playing, won, lost

    var isActive: Bool { self == .ready || self == .playing }
}

struct Minefield: Sendable {
    let difficulty: Difficulty
    var marksEnabled: Bool

    private(set) var cells: [Cell]
    private(set) var status = GameStatus.ready
    private(set) var flagCount = 0
    private(set) var explodedPosition: Position?
    private var revealedSafeCount = 0
    private var minesPlaced = false

    init(difficulty: Difficulty, marksEnabled: Bool = false) {
        precondition(difficulty.mines < difficulty.cellCount, "At least one cell must be safe")
        self.difficulty = difficulty
        self.marksEnabled = marksEnabled
        cells = Array(repeating: Cell(), count: difficulty.cellCount)
    }

    init(difficulty: Difficulty, minePositions: Set<Position>, marksEnabled: Bool = false) {
        precondition(minePositions.count == difficulty.mines, "Mine positions must match the difficulty mine count")
        self.init(difficulty: difficulty, marksEnabled: marksEnabled)
        layMines(at: minePositions)
    }

    var rows: Int { difficulty.rows }
    var columns: Int { difficulty.columns }
    var remainingMineCount: Int { difficulty.mines - flagCount }

    subscript(position: Position) -> Cell { cells[index(of: position)] }

    func contains(_ position: Position) -> Bool {
        (0..<rows).contains(position.row) && (0..<columns).contains(position.column)
    }

    func neighbors(of position: Position) -> [Position] {
        (-1...1).flatMap { rowOffset in
            (-1...1).compactMap { columnOffset -> Position? in
                guard rowOffset != 0 || columnOffset != 0 else { return nil }
                let neighbor = Position(row: position.row + rowOffset, column: position.column + columnOffset)
                return contains(neighbor) ? neighbor : nil
            }
        }
    }

    mutating func reveal(_ position: Position) {
        guard status.isActive, contains(position), self[position].cover.isOpenable else { return }
        if !minesPlaced {
            placeRandomMines(avoiding: position)
        }
        status = .playing
        if self[position].isMine {
            explode(at: position)
        } else {
            floodReveal(from: position)
            checkForWin()
        }
    }

    mutating func toggleMark(_ position: Position) {
        guard status.isActive, contains(position) else { return }
        let index = index(of: position)
        switch cells[index].cover {
        case .hidden:
            cells[index].cover = .flagged
            flagCount += 1
        case .flagged:
            cells[index].cover = marksEnabled ? .questioned : .hidden
            flagCount -= 1
        case .questioned:
            cells[index].cover = .hidden
        case .revealed:
            break
        }
    }

    func canChord(at position: Position) -> Bool {
        guard status == .playing, contains(position) else { return false }
        let cell = self[position]
        guard cell.cover == .revealed, cell.adjacentMines > 0 else { return false }
        return neighbors(of: position).count { self[$0].cover == .flagged } == cell.adjacentMines
    }

    mutating func chord(_ position: Position) {
        guard canChord(at: position) else { return }
        let openable = neighbors(of: position).filter { self[$0].cover.isOpenable }
        if let mine = openable.first(where: { self[$0].isMine }) {
            explode(at: mine)
            return
        }
        openable.forEach { floodReveal(from: $0) }
        checkForWin()
    }

    private func index(of position: Position) -> Int {
        position.row * columns + position.column
    }

    private mutating func placeRandomMines(avoiding firstClick: Position) {
        let allPositions = (0..<rows).flatMap { row in (0..<columns).map { Position(row: row, column: $0) } }
        let safeZone = Set(neighbors(of: firstClick) + [firstClick])
        let preferred = allPositions.filter { !safeZone.contains($0) }
        let candidates = preferred.count >= difficulty.mines ? preferred : allPositions.filter { $0 != firstClick }
        layMines(at: Set(candidates.shuffled().prefix(difficulty.mines)))
    }

    private mutating func layMines(at positions: Set<Position>) {
        for position in positions {
            cells[index(of: position)].isMine = true
        }
        for row in 0..<rows {
            for column in 0..<columns {
                let position = Position(row: row, column: column)
                cells[index(of: position)].adjacentMines = neighbors(of: position).count { self[$0].isMine }
            }
        }
        minesPlaced = true
    }

    private mutating func floodReveal(from start: Position) {
        var pending = [start]
        while let position = pending.popLast() {
            let index = index(of: position)
            guard cells[index].cover.isOpenable, !cells[index].isMine else { continue }
            cells[index].cover = .revealed
            revealedSafeCount += 1
            if cells[index].adjacentMines == 0 {
                pending.append(contentsOf: neighbors(of: position))
            }
        }
    }

    private mutating func explode(at position: Position) {
        cells[index(of: position)].cover = .revealed
        explodedPosition = position
        status = .lost
    }

    private mutating func checkForWin() {
        guard revealedSafeCount == difficulty.cellCount - difficulty.mines else { return }
        status = .won
        for index in cells.indices where cells[index].isMine {
            cells[index].cover = .flagged
        }
        flagCount = difficulty.mines
    }
}
