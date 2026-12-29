#!/usr/bin/env swift
// Renders the app icon into Minesweeper/Assets.xcassets/AppIcon.appiconset.
// Usage: swift scripts/generate-icon.swift

import AppKit

let canvas: CGFloat = 1024
let outputDirectory = URL(fileURLWithPath: "Minesweeper/Assets.xcassets/AppIcon.appiconset", isDirectory: true)

func color(_ hex: UInt32, alpha: CGFloat = 1) -> NSColor {
    NSColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

func drawBeveledTile(_ rect: NSRect, radius: CGFloat, bevel: CGFloat, raised: Bool, fill: NSColor) {
    let outline = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
    NSGraphicsContext.saveGraphicsState()
    outline.addClip()

    (raised ? color(0x808080) : NSColor.white).setFill()
    rect.fill()

    let highlight = NSBezierPath()
    highlight.move(to: NSPoint(x: rect.minX, y: rect.minY))
    highlight.line(to: NSPoint(x: rect.minX, y: rect.maxY))
    highlight.line(to: NSPoint(x: rect.maxX, y: rect.maxY))
    highlight.close()
    (raised ? NSColor.white : color(0x808080)).setFill()
    highlight.fill()

    let inner = rect.insetBy(dx: bevel, dy: bevel)
    fill.setFill()
    NSBezierPath(roundedRect: inner, xRadius: max(radius - bevel, 0), yRadius: max(radius - bevel, 0)).fill()
    NSGraphicsContext.restoreGraphicsState()
}

func drawMine(center: NSPoint, radius: CGFloat) {
    let spike = radius * 1.5
    let diagonal = radius * 1.08
    let spikes = NSBezierPath()
    spikes.lineWidth = radius * 0.2
    spikes.lineCapStyle = .round
    spikes.move(to: NSPoint(x: center.x - spike, y: center.y))
    spikes.line(to: NSPoint(x: center.x + spike, y: center.y))
    spikes.move(to: NSPoint(x: center.x, y: center.y - spike))
    spikes.line(to: NSPoint(x: center.x, y: center.y + spike))
    spikes.move(to: NSPoint(x: center.x - diagonal, y: center.y - diagonal))
    spikes.line(to: NSPoint(x: center.x + diagonal, y: center.y + diagonal))
    spikes.move(to: NSPoint(x: center.x - diagonal, y: center.y + diagonal))
    spikes.line(to: NSPoint(x: center.x + diagonal, y: center.y - diagonal))
    NSColor.black.setStroke()
    spikes.stroke()

    NSColor.black.setFill()
    NSBezierPath(ovalIn: NSRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)).fill()

    let shine = radius * 0.42
    NSColor.white.setFill()
    NSBezierPath(
        roundedRect: NSRect(x: center.x - radius * 0.58, y: center.y + radius * 0.16, width: shine, height: shine),
        xRadius: shine * 0.2,
        yRadius: shine * 0.2
    ).fill()
}

func renderIcon() -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(canvas), pixelsHigh: Int(canvas),
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    let radius: CGFloat = 185

    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = color(0x000000, alpha: 0.35)
    shadow.shadowOffset = NSSize(width: 0, height: -12)
    shadow.shadowBlurRadius = 24
    shadow.set()
    color(0xC0C0C0).setFill()
    NSBezierPath(roundedRect: body, xRadius: radius, yRadius: radius).fill()
    NSGraphicsContext.restoreGraphicsState()

    drawBeveledTile(body, radius: radius, bevel: 34, raised: true, fill: color(0xC0C0C0))

    let board = body.insetBy(dx: 92, dy: 92)
    drawBeveledTile(board, radius: 40, bevel: 18, raised: false, fill: color(0xC0C0C0))

    let exploded = board.insetBy(dx: 18, dy: 18)
    color(0xFF0000).setFill()
    NSBezierPath(roundedRect: exploded, xRadius: 22, yRadius: 22).fill()
    drawMine(center: NSPoint(x: exploded.midX, y: exploded.midY), radius: 150)


    NSGraphicsContext.restoreGraphicsState()
    return rep
}

func resized(_ source: NSBitmapImageRep, to pixels: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    NSGraphicsContext.saveGraphicsState()
    let context = NSGraphicsContext(bitmapImageRep: rep)!
    context.imageInterpolation = .high
    NSGraphicsContext.current = context
    source.draw(in: NSRect(x: 0, y: 0, width: pixels, height: pixels))
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let master = renderIcon()
try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)

var images: [[String: String]] = []
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let filename = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try resized(master, to: pixels).write(to: outputDirectory.appendingPathComponent(filename))
        images.append(["idiom": "mac", "size": "\(points)x\(points)", "scale": "\(scale)x", "filename": filename])
    }
}

let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
let json = try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
try json.write(to: outputDirectory.appendingPathComponent("Contents.json"))
print("Wrote \(images.count) icon images to \(outputDirectory.path)")
