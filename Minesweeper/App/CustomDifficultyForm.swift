import AppKit

@MainActor
final class CustomDifficultyForm {
    let view: NSView
    let firstField: NSTextField
    private let rowsField: NSTextField
    private let columnsField: NSTextField
    private let minesField: NSTextField

    init(difficulty: Difficulty) {
        rowsField = Self.numberField(difficulty.rows)
        columnsField = Self.numberField(difficulty.columns)
        minesField = Self.numberField(difficulty.mines)
        firstField = rowsField

        let grid = NSGridView(views: [
            [NSTextField(labelWithString: "Height:"), rowsField],
            [NSTextField(labelWithString: "Width:"), columnsField],
            [NSTextField(labelWithString: "Mines:"), minesField],
        ])
        grid.rowSpacing = 8
        grid.column(at: 0).xPlacement = .trailing
        grid.frame = NSRect(origin: .zero, size: grid.fittingSize)
        view = grid
    }

    var difficulty: Difficulty {
        .custom(rows: rowsField.integerValue, columns: columnsField.integerValue, mines: minesField.integerValue)
    }

    private static func numberField(_ value: Int) -> NSTextField {
        let field = NSTextField(string: "\(value)")
        let formatter = NumberFormatter()
        formatter.allowsFloats = false
        formatter.minimum = 0
        formatter.maximum = 999
        field.formatter = formatter
        field.widthAnchor.constraint(equalToConstant: 80).isActive = true
        return field
    }
}
