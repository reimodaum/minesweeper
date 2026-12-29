enum DifficultyLevel: String, CaseIterable, Codable, Sendable {
    case beginner, intermediate, expert, custom

    var title: String {
        switch self {
        case .beginner: "Beginner"
        case .intermediate: "Intermediate"
        case .expert: "Expert"
        case .custom: "Custom"
        }
    }
}

struct Difficulty: Codable, Hashable, Sendable {
    static let rowRange = 9...24
    static let columnRange = 9...30
    static let minimumMines = 10

    static let beginner = Difficulty(rows: 9, columns: 9, mines: 10)
    static let intermediate = Difficulty(rows: 16, columns: 16, mines: 40)
    static let expert = Difficulty(rows: 16, columns: 30, mines: 99)

    let rows: Int
    let columns: Int
    let mines: Int

    var cellCount: Int { rows * columns }

    var level: DifficultyLevel {
        if self == .beginner { return .beginner }
        if self == .intermediate { return .intermediate }
        if self == .expert { return .expert }
        return .custom
    }

    var normalized: Difficulty {
        .custom(rows: rows, columns: columns, mines: mines)
    }

    static func custom(rows: Int, columns: Int, mines: Int) -> Difficulty {
        let clampedRows = rows.clamped(to: rowRange)
        let clampedColumns = columns.clamped(to: columnRange)
        let maximumMines = (clampedRows - 1) * (clampedColumns - 1)
        return Difficulty(
            rows: clampedRows,
            columns: clampedColumns,
            mines: mines.clamped(to: minimumMines...maximumMines)
        )
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
