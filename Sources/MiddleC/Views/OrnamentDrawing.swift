import MiddleCCore
import SwiftUI

extension NotationDrawing {
    /// The signs for ornaments. Our own paths, as few fonts have them.
    static func draw(_ ornament: Ornament, at center: CGPoint, s: CGFloat, color: Color = .primary, in context: inout GraphicsContext) {
        switch ornament {
        case .trill:
            context.draw(Text(verbatim: "tr").font(.system(size: 2 * s, weight: .bold, design: .serif).italic()).foregroundStyle(color), at: center)
        case .mordent, .upperMordent:
            // Thick strokes down to the right, joined by thin ones.
            let step = 0.62 * s, height = 0.42 * s, left = center.x - 2 * step
            context.stroke(Path { path in
                path.move(to: CGPoint(x: left - 0.3 * s, y: center.y + height * 0.5))
                for index in 0..<4 {
                    let x = left + CGFloat(index) * step
                    path.addLine(to: CGPoint(x: x + (index == 0 ? 0 : 0.1 * s), y: center.y + (index.isMultiple(of: 2) ? -height : height)))
                }
                path.addLine(to: CGPoint(x: left + 3.6 * step, y: center.y - height * 0.6))
            }, with: .color(color), style: StrokeStyle(lineWidth: 0.26 * s, lineJoin: .miter))
            guard ornament == .mordent else { return }
            context.fill(Path(CGRect(x: center.x - 0.42 * s, y: center.y - 0.95 * s, width: max(1, 0.15 * s), height: 1.9 * s)), with: .color(color))
        case .turn:
            context.stroke(Path { path in
                let w = 1.05 * s, h = 0.55 * s
                path.move(to: CGPoint(x: center.x - 0.45 * w, y: center.y + 0.1 * h))
                path.addCurve(to: CGPoint(x: center.x - 0.65 * w, y: center.y - h), control1: CGPoint(x: center.x - 1.3 * w, y: center.y + 0.6 * h), control2: CGPoint(x: center.x - 1.25 * w, y: center.y - h))
                path.addCurve(to: CGPoint(x: center.x + 0.65 * w, y: center.y + h), control1: CGPoint(x: center.x, y: center.y - h), control2: CGPoint(x: center.x, y: center.y + h))
                path.addCurve(to: CGPoint(x: center.x + 0.45 * w, y: center.y - 0.1 * h), control1: CGPoint(x: center.x + 1.25 * w, y: center.y + h), control2: CGPoint(x: center.x + 1.3 * w, y: center.y - 0.6 * h))
            }, with: .color(color), style: StrokeStyle(lineWidth: 0.24 * s, lineCap: .round))
        }
    }
}
