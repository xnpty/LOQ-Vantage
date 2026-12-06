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

    // Lenovo Vantage-inspired split-wing geometric "V" emblem
    // Left primary wing (full height diagonal down to sharp apex)
    let leftWing = CGMutablePath()
    leftWing.move(to: CGPoint(x: s * 0.235, y: s * 0.715))
    leftWing.addLine(to: CGPoint(x: s * 0.365, y: s * 0.715))
    leftWing.addLine(to: CGPoint(x: s * 0.540, y: s * 0.270))
    leftWing.addLine(to: CGPoint(x: s * 0.432, y: s * 0.270))
    leftWing.closeSubpath()

    // Right split wing (separated by crisp Lenovo Vantage diagonal gap)
    let rightWing = CGMutablePath()
    rightWing.move(to: CGPoint(x: s * 0.635, y: s * 0.715))
    rightWing.addLine(to: CGPoint(x: s * 0.765, y: s * 0.715))
    rightWing.addLine(to: CGPoint(x: s * 0.618, y: s * 0.360))
    rightWing.addLine(to: CGPoint(x: s * 0.553, y: s * 0.515))
    rightWing.closeSubpath()

    // Soft elevation shadow under both wings
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.016), blur: s * 0.036, color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.48))
    ctx.addPath(leftWing)
    ctx.addPath(rightWing)
    ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
    ctx.fillPath()
    ctx.restoreGState()

    // Left wing: crisp luminous white-silver gradient
    ctx.saveGState()
    ctx.addPath(leftWing)
    ctx.clip()
    let leftGradColors = [
        CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
        CGColor(red: 0.84, green: 0.86, blue: 0.90, alpha: 1.0)
    ] as CFArray
    if let lg = CGGradient(colorsSpace: colorSpace, colors: leftGradColors, locations: [0, 1]) {
        ctx.drawLinearGradient(lg, start: CGPoint(x: s * 0.30, y: s * 0.72), end: CGPoint(x: s * 0.48, y: s * 0.27), options: [])
    }
    ctx.restoreGState()

    // Right split wing: brushed titanium silver (subtle contrast like Vantage logo)
    ctx.saveGState()
    ctx.addPath(rightWing)
    ctx.clip()
    let rightGradColors = [
        CGColor(red: 0.86, green: 0.88, blue: 0.92, alpha: 0.96),
        CGColor(red: 0.56, green: 0.60, blue: 0.67, alpha: 0.96)
    ] as CFArray
    if let rg = CGGradient(colorsSpace: colorSpace, colors: rightGradColors, locations: [0, 1]) {
        ctx.drawLinearGradient(rg, start: CGPoint(x: s * 0.70, y: s * 0.72), end: CGPoint(x: s * 0.58, y: s * 0.36), options: [])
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
