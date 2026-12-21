// Redraws Resources/LeafQL.icns and Resources/dmg-background.tiff.
// Run from the repository root: swift scripts/artwork.swift
import AppKit

let work = URL(fileURLWithPath: ".build/artwork")
let iconset = work.appendingPathComponent("LeafQL.iconset")
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

func color(_ hex: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: 1)
}

func png(_ size: NSSize, scale: CGFloat, to url: URL, draw: () -> Void) throws {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale),
                               pixelsHigh: Int(size.height * scale), bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try rep.representation(using: .png, properties: [:])!.write(to: url)
}

func run(_ tool: String, _ arguments: [String]) throws {
    let process = try Process.run(URL(fileURLWithPath: tool), arguments: arguments)
    process.waitUntilExit()
    precondition(process.terminationStatus == 0, tool)
}

// Drawn on a 1024-point canvas with the standard macOS icon margin.
func icon() {
    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
    shadow.shadowOffset = NSSize(width: 0, height: -10)
    shadow.shadowBlurRadius = 22
    shadow.set()
    color(0x24705D).setFill()
    tile.fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGradient(starting: color(0x1B5949), ending: color(0x3A9A80))!.draw(in: tile, angle: 90)

    let turn = NSAffineTransform()
    turn.translateX(by: 512, yBy: 512)
    turn.rotate(byDegrees: -38)
    turn.concat()
    let leaf = NSBezierPath()
    leaf.move(to: NSPoint(x: 0, y: 345))
    leaf.curve(to: NSPoint(x: 0, y: -265), controlPoint1: NSPoint(x: 265, y: 175), controlPoint2: NSPoint(x: 265, y: -165))
    leaf.curve(to: NSPoint(x: 0, y: 345), controlPoint1: NSPoint(x: -265, y: -165), controlPoint2: NSPoint(x: -265, y: 175))
    color(0xFAF8F1).setFill()
    leaf.fill()

    let stem = NSBezierPath()
    stem.lineWidth = 30
    stem.lineCapStyle = .round
    stem.move(to: NSPoint(x: 0, y: -262))
    stem.line(to: NSPoint(x: 0, y: -350))
    color(0xFAF8F1).setStroke()
    stem.stroke()

    let veins = NSBezierPath()
    veins.lineWidth = 26
    veins.lineCapStyle = .round
    veins.lineJoinStyle = .round
    veins.move(to: NSPoint(x: 0, y: -262))
    veins.line(to: NSPoint(x: 0, y: 205))
    for (y, reach) in [(-150.0, 105.0), (-25.0, 118.0), (100.0, 82.0)] {
        veins.move(to: NSPoint(x: -reach, y: y + reach * 0.75))
        veins.line(to: NSPoint(x: 0, y: y))
        veins.line(to: NSPoint(x: reach, y: y + reach * 0.75))
    }
    color(0x2C806A).setStroke()
    veins.stroke()
}

for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try png(NSSize(width: points, height: points), scale: CGFloat(scale), to: iconset.appendingPathComponent(name)) {
            let fit = NSAffineTransform()
            fit.scale(by: CGFloat(points) / 1024)
            fit.concat()
            icon()
        }
    }
}
try run("/usr/bin/iconutil", ["-c", "icns", iconset.path, "-o", "Resources/LeafQL.icns"])

// The disk image window is 600 × 480 points. Icons sit at y = 165 from the top.
func background() {
    color(0xF3F1EA).setFill()
    NSRect(x: 0, y: 0, width: 600, height: 480).fill()
    func line(_ text: String, _ size: CGFloat, _ weight: NSFont.Weight, _ ink: Int, top: CGFloat) {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let string = NSAttributedString(string: text, attributes: [
            .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color(ink), .paragraphStyle: style])
        string.draw(in: NSRect(x: 20, y: 480 - top - size * 1.4, width: 560, height: size * 1.4))
    }
    line("Drag LeafQL into Applications, then open it once", 17, .semibold, 0x302F2C, top: 34)
    let arrow = NSBezierPath()
    arrow.lineWidth = 5
    arrow.lineCapStyle = .round
    arrow.lineJoinStyle = .round
    arrow.move(to: NSPoint(x: 265, y: 315))
    arrow.line(to: NSPoint(x: 335, y: 315))
    arrow.move(to: NSPoint(x: 315, y: 335))
    arrow.line(to: NSPoint(x: 335, y: 315))
    arrow.line(to: NSPoint(x: 315, y: 295))
    color(0x24705D).setStroke()
    arrow.stroke()
    color(0xDAD6CA).setFill()
    NSRect(x: 40, y: 205, width: 520, height: 1).fill()
    func note(_ text: String, _ size: CGFloat, _ weight: NSFont.Weight, _ ink: Int, top: CGFloat) {
        NSAttributedString(string: text, attributes: [
            .font: NSFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color(ink)])
            .draw(at: NSPoint(x: 215, y: 480 - top - size * 1.4))
    }
    note("“LeafQL” Not Opened? That’s expected.", 15, .semibold, 0x302F2C, top: 300)
    note("1.  Click Done, not Move to Trash", 13, .regular, 0x302F2C, top: 330)
    note("2.  System Settings → Privacy & Security", 13, .regular, 0x302F2C, top: 353)
    note("3.  Scroll down, click Open Anyway", 13, .regular, 0x302F2C, top: 376)
    note("Double-click Install Guide for pictures.", 12, .regular, 0x5C5A55, top: 405)
}
let backgrounds = [1, 2].map { work.appendingPathComponent("background@\($0)x.png") }
for (index, url) in backgrounds.enumerated() {
    try png(NSSize(width: 600, height: 480), scale: CGFloat(index + 1), to: url, draw: background)
}
try run("/usr/bin/tiffutil", ["-cathidpicheck"] + backgrounds.map(\.path) + ["-out", "Resources/dmg-background.tiff"])
