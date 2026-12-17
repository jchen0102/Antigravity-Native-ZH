import AppKit

// Original artwork. All sizes, including the README preview, are rendered locally.
func rgb(_ hex: Int) -> NSColor {
  NSColor(
    srgbRed: CGFloat(hex >> 16) / 255,
    green: CGFloat((hex >> 8) & 255) / 255,
    blue: CGFloat(hex & 255) / 255, alpha: 1)
}
for size in [16, 32, 128, 256, 512] {
  for factor in [1, 2] {
    let pixels = size * factor
    let bitmap = NSBitmapImageRep(
      bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
      bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
      colorSpaceName: .deviceRGB,
      bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    let gc = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.current = gc
    let ctx = gc.cgContext
    let scale = CGFloat(pixels) / 1024
    ctx.scaleBy(x: scale, y: scale)
    let tile = NSBezierPath(
      roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
      xRadius: 190, yRadius: 190)
    ctx.saveGState()
    ctx.setShadow(
      offset: CGSize(width: 0, height: -14), blur: 24,
      color: NSColor.black.withAlphaComponent(0.2).cgColor)
    rgb(0x0B2632).setFill()
    tile.fill()
    ctx.restoreGState()
    NSGradient(colors: [rgb(0x126975), rgb(0x092432)])!.draw(in: tile, angle: -62)
    // The lighter vertical stroke keeps 中 legible at small sizes.
    let ring = NSBezierPath(
      roundedRect: NSRect(x: 272, y: 394, width: 480, height: 260),
      xRadius: 58, yRadius: 58)
    ring.lineWidth = 74
    rgb(0xE6FFFA).setStroke()
    ring.stroke()
    let stem = NSBezierPath()
    stem.move(to: NSPoint(x: 512, y: 248))
    stem.line(to: NSPoint(x: 512, y: 795))
    stem.lineWidth = 78
    stem.lineCapStyle = .round
    rgb(0x6EF2C8).setStroke()
    stem.stroke()
    let dot = NSBezierPath(ovalIn: NSRect(x: 710, y: 720, width: 98, height: 98))
    rgb(0xFFD083).setFill()
    dot.fill()
    gc.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()
    let name = "icon_\(size)x\(size)" + (factor == 1 ? "" : "@2x") + ".png"
    try bitmap.representation(using: .png, properties: [:])!.write(
      to: URL(fileURLWithPath: "build/Chinese.iconset/" + name))
  }
}
