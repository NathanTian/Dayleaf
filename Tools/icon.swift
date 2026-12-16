import AppKit

let directory = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSColor {
  NSColor(srgbRed: r, green: g, blue: b, alpha: 1)
}
func draw(_ n: Int) -> Data {
  let bitmap = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8, samplesPerPixel: 4,
    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
  let transform = NSAffineTransform()
  transform.scale(by: CGFloat(n) / 1024)
  transform.concat()
  let base = NSBezierPath(
    roundedRect: NSRect(x: 94, y: 94, width: 836, height: 836), xRadius: 192, yRadius: 192)
  NSGraphicsContext.saveGraphicsState()
  let shadow = NSShadow()
  shadow.shadowColor = .black.withAlphaComponent(0.26)
  shadow.shadowOffset = NSSize(width: 0, height: -16)
  shadow.shadowBlurRadius = 28
  shadow.set()
  NSColor.white.setFill()
  base.fill()
  NSGraphicsContext.restoreGraphicsState()
  NSGradient(starting: color(0.97, 0.99, 0.93), ending: color(0.8, 0.93, 0.86))!.draw(
    in: base, angle: -75)
  NSGraphicsContext.saveGraphicsState()
  base.addClip()
  NSGradient(starting: color(0.01, 0.45, 0.37), ending: color(0.14, 0.78, 0.59))!.draw(
    in: NSRect(x: 90, y: 665, width: 845, height: 270), angle: 30)
  NSGraphicsContext.restoreGraphicsState()
  for x in [298, 660] {
    let slot = NSBezierPath(
      roundedRect: NSRect(x: x, y: 750, width: 66, height: 132), xRadius: 33, yRadius: 33)
    color(0.01, 0.35, 0.29).setFill()
    slot.fill()
    NSColor.white.withAlphaComponent(0.94).setFill()
    NSBezierPath(
      roundedRect: NSRect(x: x + 8, y: 764, width: 50, height: 116), xRadius: 25, yRadius: 25
    ).fill()
  }
  let leaf = NSBezierPath()
  leaf.move(to: NSPoint(x: 330, y: 300))
  leaf.curve(
    to: NSPoint(x: 739, y: 569), controlPoint1: NSPoint(x: 279, y: 539),
    controlPoint2: NSPoint(x: 521, y: 529))
  leaf.curve(
    to: NSPoint(x: 355, y: 275), controlPoint1: NSPoint(x: 718, y: 322),
    controlPoint2: NSPoint(x: 554, y: 185))
  leaf.line(to: NSPoint(x: 272, y: 195))
  leaf.line(to: NSPoint(x: 244, y: 227))
  leaf.close()
  NSGradient(starting: color(0, 0.41, 0.34), ending: color(0.1, 0.70, 0.46))!.draw(
    in: leaf, angle: 55)
  let vein = NSBezierPath()
  vein.move(to: NSPoint(x: 315, y: 273))
  vein.curve(
    to: NSPoint(x: 631, y: 486), controlPoint1: NSPoint(x: 392, y: 369),
    controlPoint2: NSPoint(x: 512, y: 440))
  vein.curve(
    to: NSPoint(x: 341, y: 248), controlPoint1: NSPoint(x: 509, y: 415),
    controlPoint2: NSPoint(x: 433, y: 358))
  color(0.89, 0.96, 0.90).setFill()
  vein.fill()
  NSGraphicsContext.restoreGraphicsState()
  return bitmap.representation(using: .png, properties: [:])!
}
for s in [16, 32, 128, 256, 512] {
  for factor in [1, 2] {
    let name = "icon_\(s)x\(s)" + (factor == 2 ? "@2x" : "") + ".png"
    try draw(s * factor).write(to: directory.appendingPathComponent(name))
  }
}
