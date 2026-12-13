import AppKit

let size = NSSize(width: 672, height: 350)
let scale = CommandLine.arguments.dropFirst(2).first.flatMap(Double.init) ?? 1
let image = NSImage(size: NSSize(width: size.width * scale, height: size.height * scale))
image.lockFocus()
NSGraphicsContext.current?.cgContext.scaleBy(x: scale, y: scale)

func color(_ hex: UInt32) -> NSColor {
    NSColor(srgbRed: Double((hex >> 16) & 255) / 255,
            green: Double((hex >> 8) & 255) / 255,
            blue: Double(hex & 255) / 255, alpha: 1)
}

func text(_ string: String, font: NSFont, color: NSColor, centerX: CGFloat, y: CGFloat) {
    let line = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color])
    line.draw(at: NSPoint(x: centerX - line.size().width / 2, y: y))
}

let glow = NSGradient(colors: [color(0xF9FCFC), color(0xE3F4F0), color(0xF3FAF8)])!
glow.draw(in: NSRect(origin: .zero, size: size), angle: 90)
let heights: [CGFloat] = [120, 230, 360, 260, 440, 300, 200, 330, 150]
color(0x087B71).setFill()
for (index, height) in heights.enumerated() {
    let h = height / 440 * 22
    NSBezierPath(roundedRect: NSRect(x: 249 + CGFloat(index) * 4.6, y: 298 - h / 2, width: 2.7, height: h),
                 xRadius: 1.35, yRadius: 1.35).fill()
}
text("mSOUND", font: .systemFont(ofSize: 31, weight: .bold), color: color(0x162F33), centerX: 364, y: 279)
text("将 mSOUND 拖入 Applications 文件夹", font: .systemFont(ofSize: 15, weight: .semibold),
     color: color(0x214245), centerX: 336, y: 227)
text("Drag mSOUND into Applications to install", font: .systemFont(ofSize: 12.5, weight: .medium),
     color: color(0x496567), centerX: 336, y: 205)

let arrow = NSBezierPath()
arrow.move(to: NSPoint(x: 275, y: 118))
arrow.line(to: NSPoint(x: 399, y: 118))
arrow.move(to: NSPoint(x: 386, y: 130))
arrow.line(to: NSPoint(x: 399, y: 118))
arrow.line(to: NSPoint(x: 386, y: 106))
arrow.lineWidth = 3
arrow.lineCapStyle = .round
arrow.lineJoinStyle = .round
color(0x178575).setStroke()
arrow.stroke()

image.unlockFocus()
guard let tiff = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff),
      let png = bitmap.representation(using: .png, properties: [:]) else { fatalError("Couldn’t render installer art") }
try png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
