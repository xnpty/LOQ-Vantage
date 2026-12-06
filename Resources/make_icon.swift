import AppKit
import CoreGraphics
import Foundation

// Renders a macOS Tahoe Liquid Glass squircle icon for LOQ Vantage
func renderIcon(size: Int) -> Data? {
    let s = CGFloat(size)
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    guard let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }

    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)

    let inset = s * 0.08
    let rect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let radius = rect.width * 0.225
    let squircle = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)

    // Drop shadow base
    ctx.saveGState()
    ctx.addPath(squircle)
    ctx.clip()

    // Clean monochrome Apple Pro graphite backdrop
    let bgColors = [
        CGColor(red: 0.16, green: 0.17, blue: 0.19, alpha: 1.0),
        CGColor(red: 0.09, green: 0.10, blue: 0.11, alpha: 1.0)
    ] as CFArray
    if let grad = CGGradient(colorsSpace: colorSpace, colors: bgColors, locations: [0.0, 1.0]) {
        ctx.drawLinearGradient(grad, start: CGPoint(x: 0, y: s), end: CGPoint(x: 0, y: 0), options: [])
    }

    // Subtle top ambient sheen
    let sheen = [
        CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.14),
        CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 0.0)
    ] as CFArray
    if let g1 = CGGradient(colorsSpace: colorSpace, colors: sheen, locations: [0, 1]) {
        ctx.drawRadialGradient(g1, startCenter: CGPoint(x: s * 0.5, y: s * 0.88), startRadius: 0, endCenter: CGPoint(x: s * 0.5, y: s * 0.88), endRadius: s * 0.62, options: [])
    }

    // Lenovo LOQ / Legion iconic split-ring "O" emblem (two precision opposing arcs)
    let center = CGPoint(x: s * 0.5, y: s * 0.5)
    let outerR = s * 0.285
    let innerR = s * 0.168
    let gapRad: CGFloat = 0.24 // crisp diagonal separation gap (like LOQ/Legion O)
    let tilt: CGFloat = .pi * 0.25 // 45-degree iconic Legion/LOQ split axis

    func makeArcSegment(startAngle: CGFloat, endAngle: CGFloat) -> CGMutablePath {
        let p = CGMutablePath()
        p.addArc(center: center, radius: outerR, startAngle: startAngle, endAngle: endAngle, clockwise: false)
        p.addArc(center: center, radius: innerR, startAngle: endAngle, endAngle: startAngle, clockwise: true)
        p.closeSubpath()
        return p
    }

    // Upper-left luminous half of the "O"
    let topLeftArc = makeArcSegment(startAngle: tilt + gapRad, endAngle: tilt + .pi - gapRad)
    // Lower-right brushed titanium half of the "O"
    let bottomRightArc = makeArcSegment(startAngle: tilt + .pi + gapRad, endAngle: tilt + .pi * 2 - gapRad)

    // Soft elevation shadow under both halves
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.016), blur: s * 0.036, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.48))
    ctx.addPath(topLeftArc)
    ctx.addPath(bottomRightArc)
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.fillPath()
    ctx.restoreGState()

    // Upper-left arc: crisp luminous white-silver gradient
    ctx.saveGState()
    ctx.addPath(topLeftArc)
    ctx.clip()
    let leftGradColors = [
        CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
        CGColor(red: 0.85, green: 0.88, blue: 0.92, alpha: 1.0)
    ] as CFArray
    if let lg = CGGradient(colorsSpace: colorSpace, colors: leftGradColors, locations: [0, 1]) {
        ctx.drawLinearGradient(lg, start: CGPoint(x: s * 0.22, y: s * 0.78), end: CGPoint(x: s * 0.65, y: s * 0.35), options: [])
    }
    ctx.restoreGState()

    // Lower-right arc: refined brushed titanium silver
    ctx.saveGState()
    ctx.addPath(bottomRightArc)
    ctx.clip()
    let rightGradColors = [
        CGColor(red: 0.84, green: 0.87, blue: 0.91, alpha: 0.96),
        CGColor(red: 0.56, green: 0.60, blue: 0.67, alpha: 0.96)
    ] as CFArray
    if let rg = CGGradient(colorsSpace: colorSpace, colors: rightGradColors, locations: [0, 1]) {
        ctx.drawLinearGradient(rg, start: CGPoint(x: s * 0.35, y: s * 0.65), end: CGPoint(x: s * 0.78, y: s * 0.22), options: [])
    }
    ctx.restoreGState()

    // Tahoe Liquid Glass top specular gloss highlight
    let glossRect = CGRect(x: rect.minX, y: rect.midY, width: rect.width, height: rect.height * 0.5)
    let glossColors = [
        CGColor(red: 1, green: 1, blue: 1, alpha: 0.18),
        CGColor(red: 1, green: 1, blue: 1, alpha: 0.0)
    ] as CFArray
    if let gg = CGGradient(colorsSpace: colorSpace, colors: glossColors, locations: [0, 1]) {
        ctx.drawLinearGradient(gg, start: CGPoint(x: glossRect.midX, y: rect.maxY), end: CGPoint(x: glossRect.midX, y: rect.midY), options: [])
    }

    ctx.restoreGState()

    // Crisp outer glass bevel border
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.32))
    ctx.setLineWidth(max(1.0, s * 0.012))
    ctx.addPath(squircle)
    ctx.strokePath()

    guard let cgImg = ctx.makeImage() else { return nil }
    let rep = NSBitmapImageRep(cgImage: cgImg)
    return rep.representation(using: .png, properties: [:])
}

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: make_icon.swift <out.icns>\n", stderr)
    exit(1)
}
let outURL = URL(fileURLWithPath: CommandLine.arguments[1])

// Standard Apple ICNS PNG chunks (100% spec-compliant, no iconutil XPC needed)
let chunks: [(String, Int)] = [
    ("icp4", 16),
    ("icp5", 32),
    ("icp6", 64),
    ("ic07", 128),
    ("ic08", 256),
    ("ic09", 512),
    ("ic10", 1024),
    ("ic11", 32),
    ("ic12", 64),
    ("ic13", 256),
    ("ic14", 512)
]

var body = Data()
for (ostype, px) in chunks {
    guard let png = renderIcon(size: px) else { continue }
    let tagData = ostype.data(using: .ascii)!
    var chunkLen = UInt32(8 + png.count).bigEndian
    body.append(tagData)
    withUnsafeBytes(of: &chunkLen) { body.append(contentsOf: $0) }
    body.append(png)
}

var icns = Data("icns".utf8)
var totalLen = UInt32(8 + body.count).bigEndian
withUnsafeBytes(of: &totalLen) { icns.append(contentsOf: $0) }
icns.append(body)

try icns.write(to: outURL)
print("Generated AppIcon.icns (\(icns.count) bytes) at \(outURL.path)")
