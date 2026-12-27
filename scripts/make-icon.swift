// Draws the app icon into an .iconset directory (all required sizes): the keys C, D and E, with C lit like a held key.
// Usage: swift scripts/make-icon.swift <output.iconset>
import AppKit
import SwiftUI

let output = URL(fileURLWithPath: CommandLine.arguments[1])
let space = CGColorSpace(name: CGColorSpace.sRGB)!

// Coordinates are in a 1024-point canvas with y up. macOS icon grid: 824-point artwork with continuous corners.
let art = CGRect(x: 100, y: 100, width: 824, height: 824)
let outline = RoundedRectangle(cornerRadius: 185.4, style: .continuous).path(in: art).cgPath

func color(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: space, components: [CGFloat(hex >> 16 & 255) / 255, CGFloat(hex >> 8 & 255) / 255,
                                            CGFloat(hex & 255) / 255, alpha])!
}

func rounded(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
    CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
}

/// Shadows ignore the context's scale, so it's applied here.
func setShadow(_ c: CGContext, down: CGFloat, blur: CGFloat, alpha: CGFloat) {
    let scale = c.ctm.a
    c.setShadow(offset: CGSize(width: 0, height: -down * scale), blur: blur * scale, color: color(0, alpha))
}

func drawKeys(_ c: CGContext) {
    // The gaps between the keys.
    c.setFillColor(color(0x15171D))
    c.fill(art)

    let width = art.width / 3
    for i in 0..<3 {
        // Runs past the artwork's edges; 12 points between keys.
        let left = art.minX + CGFloat(i) * width + (i == 0 ? 0 : 6)
        let right = art.minX + CGFloat(i + 1) * width - (i == 2 ? 0 : 6)
        c.saveGState()
        c.clip(to: CGRect(x: left, y: 0, width: right - left, height: 1024))
        let colors = i == 0 ? [color(0x5AA9FF), color(0x1F5BE6)] : [color(0xFFFFFF), color(0xE3E6EC)]
        c.drawLinearGradient(CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil)!,
                             start: CGPoint(x: 0, y: art.maxY), end: CGPoint(x: 0, y: art.minY), options: [])
        c.restoreGState()
    }

    // C sharp sits a little left of its gap and D sharp a little right, as on a real keyboard.
    for (gap, shift) in [(1, -14), (2, 14)] as [(CGFloat, CGFloat)] {
        let key = CGRect(x: art.minX + gap * width - 75 + shift, y: 430, width: 150, height: 594)
        c.saveGState()
        setShadow(c, down: 8, blur: 20, alpha: 0.4)
        c.setFillColor(color(0x15171D))
        c.addPath(rounded(key, 24))
        c.fillPath()
        c.restoreGState()
        // The top face.
        c.setFillColor(color(0x343844))
        c.addPath(rounded(CGRect(x: key.minX + 16, y: 462, width: key.width - 32, height: 594), 16))
        c.fillPath()
    }
}

func render(pixels: Int) -> Data {
    let c = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
    setShadow(c, down: 10, blur: 20, alpha: 0.3)
    c.beginTransparencyLayer(auxiliaryInfo: nil)
    c.addPath(outline)
    c.clip()
    drawKeys(c)
    c.endTransparencyLayer()
    return NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
}

for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let suffix = scale == 2 ? "@2x" : ""
        let file = output.appendingPathComponent("icon_\(points)x\(points)\(suffix).png")
        try render(pixels: points * scale).write(to: file)
    }
}
