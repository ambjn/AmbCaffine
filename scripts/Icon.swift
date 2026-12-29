import AppKit

// Draw at each pixel density to keep the steam and rim crisp even in Finder lists.
func chunk(_ type: String, _ payload: Data) -> Data {
    var length = UInt32(payload.count + 8).bigEndian
    return Data(type.utf8) + withUnsafeBytes(of: &length) { Data($0) } + payload
}

var contents = Data()
let types = ["icp4", "ic11", "icp5", "ic12", "ic07", "ic13", "ic08", "ic14", "ic09", "ic10"]
var index = 0
for points in [16, 32, 128, 256, 512] {
    for scale in 1...2 {
        let size = points * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.scaleBy(x: CGFloat(size)/1024, y: CGFloat(size)/1024)
        let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824),
                                xRadius: 192, yRadius: 192)
        NSGradient(starting: NSColor(srgbRed: 0.08, green: 0.66, blue: 0.59, alpha: 1),
                   ending: NSColor(srgbRed: 0, green: 0.30, blue: 0.30, alpha: 1))!
            .draw(in: tile, angle: -90)
        NSColor.white.set()
        let handle = NSBezierPath(ovalIn: NSRect(x: 565, y: 401, width: 171, height: 132))
        handle.lineWidth = 42
        handle.stroke()
        let cup = NSBezierPath()
        cup.move(to: NSPoint(x: 290, y: 553))
        cup.line(to: NSPoint(x: 670, y: 553))
        cup.curve(to: NSPoint(x: 480, y: 318), controlPoint1: NSPoint(x: 670, y: 386),
                  controlPoint2: NSPoint(x: 582, y: 318))
        cup.curve(to: NSPoint(x: 290, y: 553), controlPoint1: NSPoint(x: 377, y: 318),
                  controlPoint2: NSPoint(x: 290, y: 386))
        cup.fill()
        NSBezierPath(roundedRect: NSRect(x: 244, y: 279, width: 496, height: 47),
                     xRadius: 24, yRadius: 24).fill()
        for x: CGFloat in [392, 482, 572] {
            let steam = NSBezierPath()
            steam.move(to: NSPoint(x: x, y: 625))
            steam.curve(to: NSPoint(x: x, y: x == 482 ? 775 : 736),
                        controlPoint1: NSPoint(x: x + 42, y: 678),
                        controlPoint2: NSPoint(x: x - 42, y: 684))
            steam.lineWidth = 36
            steam.lineCapStyle = .round
            steam.stroke()
        }
        NSGraphicsContext.restoreGraphicsState()
        contents += chunk(types[index], bitmap.representation(using: .png, properties: [:])!)
        index += 1
    }
}
try chunk("icns", contents).write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
