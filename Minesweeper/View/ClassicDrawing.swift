import AppKit

@MainActor
enum Palette {
    static let surface = NSColor(hex: 0xC0C0C0)
    static let shadow = NSColor(hex: 0x808080)
    static let highlight = NSColor.white
    static let ink = NSColor.black
    static let explosion = NSColor(hex: 0xFF0000)
    static let ledOn = NSColor(hex: 0xFF0000)
    static let ledOff = NSColor(hex: 0x4A0000)
    static let smiley = NSColor(hex: 0xFFFF00)
    static let flag = NSColor(hex: 0xFF0000)

    static func number(_ value: Int) -> NSColor {
        switch value {
        case 1: NSColor(hex: 0x0000FF)
        case 2: NSColor(hex: 0x008000)
        case 3: NSColor(hex: 0xFF0000)
        case 4: NSColor(hex: 0x000080)
        case 5: NSColor(hex: 0x800000)
        case 6: NSColor(hex: 0x008080)
        case 7: NSColor(hex: 0x000000)
        default: NSColor(hex: 0x808080)
        }
    }
}

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

enum FaceExpression {
    case smiling, surprised, dead, cool
}

@MainActor
enum ClassicDrawing {
    private static let glyphFont = NSFont.systemFont(ofSize: BoardLayout.cellSize * 0.7, weight: .black)

    static func bevel(_ rect: NSRect, width: CGFloat, raised: Bool) {
        let topLeft = NSBezierPath()
        topLeft.move(to: NSPoint(x: rect.minX, y: rect.minY))
        topLeft.line(to: NSPoint(x: rect.maxX, y: rect.minY))
        topLeft.line(to: NSPoint(x: rect.maxX - width, y: rect.minY + width))
        topLeft.line(to: NSPoint(x: rect.minX + width, y: rect.minY + width))
        topLeft.line(to: NSPoint(x: rect.minX + width, y: rect.maxY - width))
        topLeft.line(to: NSPoint(x: rect.minX, y: rect.maxY))
        topLeft.close()

        let bottomRight = NSBezierPath()
        bottomRight.move(to: NSPoint(x: rect.maxX, y: rect.maxY))
        bottomRight.line(to: NSPoint(x: rect.minX, y: rect.maxY))
        bottomRight.line(to: NSPoint(x: rect.minX + width, y: rect.maxY - width))
        bottomRight.line(to: NSPoint(x: rect.maxX - width, y: rect.maxY - width))
        bottomRight.line(to: NSPoint(x: rect.maxX - width, y: rect.minY + width))
        bottomRight.line(to: NSPoint(x: rect.maxX, y: rect.minY))
        bottomRight.close()

        (raised ? Palette.highlight : Palette.shadow).setFill()
        topLeft.fill()
        (raised ? Palette.shadow : Palette.highlight).setFill()
        bottomRight.fill()
    }

    static func hiddenCell(_ rect: NSRect) {
        Palette.surface.setFill()
        rect.fill()
        bevel(rect, width: 3, raised: true)
    }

    static func openCell(_ rect: NSRect, background: NSColor = Palette.surface) {
        background.setFill()
        rect.fill()
        Palette.shadow.setFill()
        NSRect(x: rect.minX, y: rect.minY, width: rect.width, height: 1).fill()
        NSRect(x: rect.minX, y: rect.minY, width: 1, height: rect.height).fill()
    }

    static func glyph(_ text: String, color: NSColor, in rect: NSRect) {
        let string = NSAttributedString(string: text, attributes: [.font: glyphFont, .foregroundColor: color])
        let size = string.size()
        string.draw(at: NSPoint(x: rect.midX - size.width / 2 + 0.5, y: rect.midY - size.height / 2 + 0.5))
    }

    static func mine(in rect: NSRect) {
        let center = NSPoint(x: rect.midX + 0.5, y: rect.midY + 0.5)
        let radius = rect.width * 0.26
        let spike = radius * 1.5
        let diagonal = radius * 1.05

        Palette.ink.setStroke()
        let spikes = NSBezierPath()
        spikes.lineWidth = 2
        spikes.move(to: NSPoint(x: center.x - spike, y: center.y))
        spikes.line(to: NSPoint(x: center.x + spike, y: center.y))
        spikes.move(to: NSPoint(x: center.x, y: center.y - spike))
        spikes.line(to: NSPoint(x: center.x, y: center.y + spike))
        spikes.move(to: NSPoint(x: center.x - diagonal, y: center.y - diagonal))
        spikes.line(to: NSPoint(x: center.x + diagonal, y: center.y + diagonal))
        spikes.move(to: NSPoint(x: center.x - diagonal, y: center.y + diagonal))
        spikes.line(to: NSPoint(x: center.x + diagonal, y: center.y - diagonal))
        spikes.stroke()

        Palette.ink.setFill()
        NSBezierPath(ovalIn: NSRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)).fill()

        Palette.highlight.setFill()
        let shine = radius * 0.45
        NSRect(x: center.x - radius * 0.55, y: center.y - radius * 0.55, width: shine, height: shine).fill()
    }

    static func cross(in rect: NSRect) {
        let inset = rect.insetBy(dx: rect.width * 0.18, dy: rect.height * 0.18)
        let path = NSBezierPath()
        path.lineWidth = 2.5
        path.move(to: NSPoint(x: inset.minX, y: inset.minY))
        path.line(to: NSPoint(x: inset.maxX, y: inset.maxY))
        path.move(to: NSPoint(x: inset.minX, y: inset.maxY))
        path.line(to: NSPoint(x: inset.maxX, y: inset.minY))
        Palette.explosion.setStroke()
        path.stroke()
    }

    static func flag(in rect: NSRect) {
        let size = rect.width
        let poleX = rect.midX + 1
        let top = rect.minY + size * 0.18
        let flagBottom = rect.minY + size * 0.52

        Palette.flag.setFill()
        let banner = NSBezierPath()
        banner.move(to: NSPoint(x: poleX, y: top))
        banner.line(to: NSPoint(x: poleX, y: flagBottom))
        banner.line(to: NSPoint(x: rect.minX + size * 0.22, y: (top + flagBottom) / 2))
        banner.close()
        banner.fill()

        Palette.ink.setFill()
        NSRect(x: poleX - 1, y: top, width: 2, height: size * 0.56).fill()
        NSRect(x: rect.midX - size * 0.14, y: rect.minY + size * 0.68, width: size * 0.32, height: 2).fill()
        NSRect(x: rect.midX - size * 0.26, y: rect.minY + size * 0.72, width: size * 0.56, height: 3).fill()
    }

    static func ledCounter(_ value: Int, in rect: NSRect) {
        Palette.ink.setFill()
        rect.fill()
        bevel(rect, width: 1, raised: false)

        let clamped = value.clamped(to: -99...999)
        let digits: [Int?] = clamped < 0
            ? [nil, -clamped / 10, -clamped % 10]
            : [clamped / 100, clamped / 10 % 10, clamped % 10]

        let inner = rect.insetBy(dx: 3, dy: 3)
        let digitWidth = inner.width / 3
        for (offset, digit) in digits.enumerated() {
            let digitRect = NSRect(
                x: inner.minX + CGFloat(offset) * digitWidth,
                y: inner.minY,
                width: digitWidth,
                height: inner.height
            ).insetBy(dx: 2.5, dy: 1)
            sevenSegment(digit, in: digitRect)
        }
    }

    static func face(_ expression: FaceExpression, in rect: NSRect, pressed: Bool) {
        Palette.surface.setFill()
        rect.fill()
        Palette.shadow.setStroke()
        NSBezierPath(rect: rect.insetBy(dx: 0.5, dy: 0.5)).stroke()
        let button = rect.insetBy(dx: 1, dy: 1)
        if pressed {
            Palette.shadow.setFill()
            NSRect(x: button.minX, y: button.minY, width: button.width, height: 1).fill()
            NSRect(x: button.minX, y: button.minY, width: 1, height: button.height).fill()
        } else {
            bevel(button, width: 3, raised: true)
        }

        let shift: CGFloat = pressed ? 1 : 0
        let center = NSPoint(x: rect.midX + shift, y: rect.midY + shift)
        let radius: CGFloat = 12.5

        let head = NSBezierPath(ovalIn: NSRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        Palette.smiley.setFill()
        head.fill()
        Palette.ink.setStroke()
        head.lineWidth = 1.5
        head.stroke()

        Palette.ink.setFill()
        Palette.ink.setStroke()
        switch expression {
        case .smiling:
            eyes(around: center)
            mouth(around: center, smiling: true)
        case .surprised:
            eyes(around: center)
            let mouth = NSBezierPath(ovalIn: NSRect(x: center.x - 3, y: center.y + 3, width: 6, height: 6))
            mouth.lineWidth = 1.5
            mouth.stroke()
        case .dead:
            let path = NSBezierPath()
            path.lineWidth = 1.5
            for eyeX in [center.x - 5, center.x + 5] {
                path.move(to: NSPoint(x: eyeX - 2.5, y: center.y - 6))
                path.line(to: NSPoint(x: eyeX + 2.5, y: center.y - 1))
                path.move(to: NSPoint(x: eyeX - 2.5, y: center.y - 1))
                path.line(to: NSPoint(x: eyeX + 2.5, y: center.y - 6))
            }
            path.stroke()
            mouth(around: center, smiling: false)
        case .cool:
            let glasses = NSBezierPath()
            glasses.appendRoundedRect(NSRect(x: center.x - 9, y: center.y - 6.5, width: 8, height: 5.5), xRadius: 2, yRadius: 2)
            glasses.appendRoundedRect(NSRect(x: center.x + 1, y: center.y - 6.5, width: 8, height: 5.5), xRadius: 2, yRadius: 2)
            glasses.fill()
            let frame = NSBezierPath()
            frame.lineWidth = 1.5
            frame.move(to: NSPoint(x: center.x - 12, y: center.y - 3))
            frame.line(to: NSPoint(x: center.x + 12, y: center.y - 3))
            frame.stroke()
            mouth(around: center, smiling: true)
        }
    }

    private static func eyes(around center: NSPoint) {
        for eyeX in [center.x - 4.5, center.x + 4.5] {
            NSBezierPath(ovalIn: NSRect(x: eyeX - 1.8, y: center.y - 5.5, width: 3.6, height: 3.6)).fill()
        }
    }

    private static func mouth(around center: NSPoint, smiling: Bool) {
        let path = NSBezierPath()
        path.lineWidth = 1.5
        let edgeY = smiling ? center.y + 3 : center.y + 8
        let controlY = smiling ? center.y + 9 : center.y + 3
        path.move(to: NSPoint(x: center.x - 6, y: edgeY))
        path.curve(
            to: NSPoint(x: center.x + 6, y: edgeY),
            controlPoint1: NSPoint(x: center.x - 3, y: controlY),
            controlPoint2: NSPoint(x: center.x + 3, y: controlY)
        )
        path.stroke()
    }

    private enum Segment: CaseIterable {
        case top, upperRight, lowerRight, bottom, lowerLeft, upperLeft, middle
    }

    private static func segments(for digit: Int?) -> Set<Segment> {
        switch digit {
        case nil: [.middle]
        case 0: [.top, .upperRight, .lowerRight, .bottom, .lowerLeft, .upperLeft]
        case 1: [.upperRight, .lowerRight]
        case 2: [.top, .upperRight, .middle, .lowerLeft, .bottom]
        case 3: [.top, .upperRight, .middle, .lowerRight, .bottom]
        case 4: [.upperLeft, .middle, .upperRight, .lowerRight]
        case 5: [.top, .upperLeft, .middle, .lowerRight, .bottom]
        case 6: [.top, .upperLeft, .middle, .lowerLeft, .lowerRight, .bottom]
        case 7: [.top, .upperRight, .lowerRight]
        case 8: Set(Segment.allCases)
        default: [.top, .upperRight, .lowerRight, .bottom, .upperLeft, .middle]
        }
    }

    private static func sevenSegment(_ digit: Int?, in rect: NSRect) {
        let thickness: CGFloat = 3.5
        let gap: CGFloat = 1
        let left = rect.minX + thickness / 2
        let right = rect.maxX - thickness / 2
        let top = rect.minY + thickness / 2
        let middle = rect.midY
        let bottom = rect.maxY - thickness / 2
        let lit = segments(for: digit)

        for segment in Segment.allCases {
            let path = switch segment {
            case .top: horizontalSegment(y: top, from: left + gap, to: right - gap, thickness: thickness)
            case .middle: horizontalSegment(y: middle, from: left + gap, to: right - gap, thickness: thickness)
            case .bottom: horizontalSegment(y: bottom, from: left + gap, to: right - gap, thickness: thickness)
            case .upperLeft: verticalSegment(x: left, from: top + gap, to: middle - gap, thickness: thickness)
            case .upperRight: verticalSegment(x: right, from: top + gap, to: middle - gap, thickness: thickness)
            case .lowerLeft: verticalSegment(x: left, from: middle + gap, to: bottom - gap, thickness: thickness)
            case .lowerRight: verticalSegment(x: right, from: middle + gap, to: bottom - gap, thickness: thickness)
            }
            (lit.contains(segment) ? Palette.ledOn : Palette.ledOff).setFill()
            path.fill()
        }
    }

    private static func horizontalSegment(y: CGFloat, from startX: CGFloat, to endX: CGFloat, thickness: CGFloat) -> NSBezierPath {
        let half = thickness / 2
        let path = NSBezierPath()
        path.move(to: NSPoint(x: startX, y: y))
        path.line(to: NSPoint(x: startX + half, y: y - half))
        path.line(to: NSPoint(x: endX - half, y: y - half))
        path.line(to: NSPoint(x: endX, y: y))
        path.line(to: NSPoint(x: endX - half, y: y + half))
        path.line(to: NSPoint(x: startX + half, y: y + half))
        path.close()
        return path
    }

    private static func verticalSegment(x: CGFloat, from startY: CGFloat, to endY: CGFloat, thickness: CGFloat) -> NSBezierPath {
        let half = thickness / 2
        let path = NSBezierPath()
        path.move(to: NSPoint(x: x, y: startY))
        path.line(to: NSPoint(x: x + half, y: startY + half))
        path.line(to: NSPoint(x: x + half, y: endY - half))
        path.line(to: NSPoint(x: x, y: endY))
        path.line(to: NSPoint(x: x - half, y: endY - half))
        path.line(to: NSPoint(x: x - half, y: startY + half))
        path.close()
        return path
    }
}
