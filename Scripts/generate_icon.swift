#!/usr/bin/env swift
import AppKit
import Foundation

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: generate_icon.swift <output_dir.iconset>\n", stderr)
    exit(1)
}

let iconsetPath = CommandLine.arguments[1]
try FileManager.default.createDirectory(atPath: iconsetPath, withIntermediateDirectories: true)

let specs: [(String, Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

func renderIcon(size: Int, compactPadding: Bool = false) -> Data {
    let s = CGFloat(size)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: s, height: s)

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSGraphicsContext.current?.imageInterpolation = .high

    let inset = compactPadding ? s * 0.04 : s * 0.08
    let rect = NSRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let radius = rect.width * 0.23
    let bgPath = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)

    let gradient = NSGradient(colors: [
        NSColor(calibratedRed: 0.08, green: 0.11, blue: 0.19, alpha: 1.0),
        NSColor(calibratedRed: 0.13, green: 0.21, blue: 0.36, alpha: 1.0)
    ])!
    gradient.draw(in: bgPath, angle: -65)

    // Subtle top sheen
    NSGraphicsContext.saveGraphicsState()
    bgPath.addClip()
    let sheenRect = NSRect(x: rect.minX, y: rect.midY, width: rect.width, height: rect.height * 0.5)
    let sheen = NSGradient(colors: [
        NSColor(calibratedWhite: 1.0, alpha: 0.10),
        NSColor(calibratedWhite: 1.0, alpha: 0.0)
    ])!
    sheen.draw(in: sheenRect, angle: -90)
    NSGraphicsContext.restoreGraphicsState()

    // Crisp outer border so icon stays distinct on both light & dark glass toolbars
    NSColor(calibratedWhite: 1.0, alpha: 0.18).setStroke()
    bgPath.lineWidth = max(1.0, s * 0.022)
    bgPath.stroke()

    // Crisp `>` prompt chevron
    let strokeW = max(2.0, s * 0.082)
    let chevron = NSBezierPath()
    chevron.lineCapStyle = .round
    chevron.lineJoinStyle = .round
    chevron.lineWidth = strokeW
    chevron.move(to: NSPoint(x: s * 0.27, y: s * 0.65))
    chevron.line(to: NSPoint(x: s * 0.46, y: s * 0.50))
    chevron.line(to: NSPoint(x: s * 0.27, y: s * 0.35))
    NSColor(calibratedRed: 0.35, green: 0.87, blue: 1.0, alpha: 1.0).setStroke()
    chevron.stroke()

    // Accent cursor bar `_`
    let bar = NSBezierPath()
    bar.lineCapStyle = .round
    bar.lineWidth = strokeW
    bar.move(to: NSPoint(x: s * 0.52, y: s * 0.35))
    bar.line(to: NSPoint(x: s * 0.73, y: s * 0.35))
    NSColor(calibratedRed: 0.52, green: 0.96, blue: 0.71, alpha: 1.0).setStroke()
    bar.stroke()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for (name, px) in specs {
    let data = renderIcon(size: px, compactPadding: false)
    let out = URL(fileURLWithPath: iconsetPath).appendingPathComponent(name)
    try data.write(to: out)
}

// Optional toolbar/menubar PNGs if second argument (resources dir) is passed
if CommandLine.arguments.count >= 3 {
    let resDir = URL(fileURLWithPath: CommandLine.arguments[2])
    try FileManager.default.createDirectory(at: resDir, withIntermediateDirectories: true)
    try renderIcon(size: 22, compactPadding: true).write(to: resDir.appendingPathComponent("ToolbarIcon.png"))
    try renderIcon(size: 44, compactPadding: true).write(to: resDir.appendingPathComponent("ToolbarIcon@2x.png"))
    try renderIcon(size: 18, compactPadding: true).write(to: resDir.appendingPathComponent("MenuBarIcon.png"))
    try renderIcon(size: 36, compactPadding: true).write(to: resDir.appendingPathComponent("MenuBarIcon@2x.png"))
}
