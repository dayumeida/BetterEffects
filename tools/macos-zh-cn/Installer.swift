import AppKit

// Finder places the two 128-point icons at (180, 168) and (480, 168).
// Render the drag target UI in logical points with separate 1x and 2x representations.
let chip = CommandLine.arguments.contains("--intel") ? "Intel Mac" : "Apple Silicon"
let white = NSColor.white
func rgb(_ r: Int, _ g: Int, _ b: Int) -> NSColor {
    NSColor(srgbRed: CGFloat(r)/255, green: CGFloat(g)/255, blue: CGFloat(b)/255, alpha: 1)
}
func label(_ text: String, _ y: CGFloat, _ size: CGFloat, _ weight: NSFont.Weight,
           _ color: NSColor, kern: CGFloat = 0) {
    let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size, weight: weight),
        .foregroundColor: color, .kern: kern
    ]
    let run = NSAttributedString(string: text, attributes: attributes)
    run.draw(at: NSPoint(x: round((660-run.size().width)/2), y: round(452-y-run.size().height/2)))
}
func render() {
    let canvas = NSRect(x: 0, y: 0, width: 660, height: 452)
    let ink = rgb(17,26,48)
    let blue = rgb(30,81,221)
    NSGradient(starting: rgb(247,250,255), ending: rgb(219,229,251))!.draw(in: canvas, angle: -90)
    label("将 BAE 拖入「应用程序」文件夹", 45, 23, .semibold, ink)
    label("Drag BAE to the Applications folder", 74, 14, .regular, rgb(72,89,123))
    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: 300, y: 284))
    arrow.line(to: NSPoint(x: 360, y: 284))
    arrow.move(to: NSPoint(x: 344, y: 300))
    arrow.line(to: NSPoint(x: 360, y: 284))
    arrow.line(to: NSPoint(x: 344, y: 268))
    arrow.lineWidth = 5
    arrow.lineJoinStyle = .round
    arrow.lineCapStyle = .round
    blue.setStroke()
    arrow.stroke()
    ink.setFill()
    NSRect(x: 0, y: 0, width: 660, height: 159).fill()
    label("BAE   0.2.13     /     \(chip)", 328, 17, .semibold, white)
    label("简体中文    ·    独立分发版    ·    macOS 12 或更高版本", 358, 13, .medium, rgb(192,211,251))
    label("Developer ID    ·    zhong luo    ·    B3W25FX5H5", 390, 12, .regular, rgb(163,188,233), kern: 0.3)
}
for scale in [1, 2] {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 660*scale,
        pixelsHigh: 452*scale, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
        isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    bitmap.size = NSSize(width: 660, height: 452)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    render()
    NSGraphicsContext.restoreGraphicsState()
    let data = bitmap.tiffRepresentation(using: .lzw, factor: 1)!
    try data.write(to: URL(fileURLWithPath: "install-\(scale)x.tiff"))
}
