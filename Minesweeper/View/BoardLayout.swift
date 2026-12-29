import AppKit

struct BoardLayout {
    static let cellSize: CGFloat = 24
    static let margin: CGFloat = 12
    static let spacing: CGFloat = 9
    static let outerBevel: CGFloat = 3
    static let headerBevel: CGFloat = 2
    static let boardBevel: CGFloat = 3
    static let headerHeight: CGFloat = 52
    static let ledSize = NSSize(width: 66, height: 38)
    static let faceSize = NSSize(width: 38, height: 38)
    static let ledInset: CGFloat = 8

    let rows: Int
    let columns: Int

    init(difficulty: Difficulty) {
        rows = difficulty.rows
        columns = difficulty.columns
    }

    var size: NSSize {
        NSSize(
            width: Self.margin * 2 + boardFrameRect.width,
            height: boardFrameRect.maxY + Self.margin
        )
    }

    var headerRect: NSRect {
        NSRect(x: Self.margin, y: Self.margin, width: boardFrameRect.width, height: Self.headerHeight)
    }

    var boardFrameRect: NSRect {
        NSRect(
            x: Self.margin,
            y: Self.margin + Self.headerHeight + Self.spacing,
            width: CGFloat(columns) * Self.cellSize + Self.boardBevel * 2,
            height: CGFloat(rows) * Self.cellSize + Self.boardBevel * 2
        )
    }

    var gridRect: NSRect {
        boardFrameRect.insetBy(dx: Self.boardBevel, dy: Self.boardBevel)
    }

    var mineCounterRect: NSRect {
        let header = headerRect
        return NSRect(
            origin: NSPoint(x: header.minX + Self.ledInset, y: header.midY - Self.ledSize.height / 2),
            size: Self.ledSize
        )
    }

    var timerRect: NSRect {
        let header = headerRect
        return NSRect(
            origin: NSPoint(x: header.maxX - Self.ledInset - Self.ledSize.width, y: header.midY - Self.ledSize.height / 2),
            size: Self.ledSize
        )
    }

    var faceRect: NSRect {
        let header = headerRect
        return NSRect(
            origin: NSPoint(x: (header.midX - Self.faceSize.width / 2).rounded(), y: header.midY - Self.faceSize.height / 2),
            size: Self.faceSize
        )
    }

    func rect(for position: Position) -> NSRect {
        NSRect(
            x: gridRect.minX + CGFloat(position.column) * Self.cellSize,
            y: gridRect.minY + CGFloat(position.row) * Self.cellSize,
            width: Self.cellSize,
            height: Self.cellSize
        )
    }

    func position(at point: NSPoint) -> Position? {
        guard gridRect.contains(point) else { return nil }
        let column = Int((point.x - gridRect.minX) / Self.cellSize)
        let row = Int((point.y - gridRect.minY) / Self.cellSize)
        guard (0..<rows).contains(row), (0..<columns).contains(column) else { return nil }
        return Position(row: row, column: column)
    }
}
