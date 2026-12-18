import MiddleCCore
import SwiftUI

enum StaffKind: Hashable {
    case single(Clef)
    case grand
}

/// Draws a staff (or grand staff) with one note. All measurements are in staff spaces (`s`, the distance
/// between two lines), so the drawing scales to any size.
struct StaffView: View {
    var kind: StaffKind
    var note: PracticeItem?
    var noteColor: Color = .primary
    var naming: OctaveNaming = .scientific

    var body: some View {
        Canvas { context, size in
            StaffRenderer(kind: kind, note: note, noteColor: noteColor).draw(in: &context, size: size)
        }
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let staff = switch kind {
        case .single(let clef): "\(clef.title) staff"
        case .grand: "Grand staff"
        }
        guard let note else { return staff }
        return "\(staff), note on the \(note.clef.title.lowercased()) staff"
    }
}

private struct StaffRenderer {
    let kind: StaffKind
    let note: PracticeItem?
    let noteColor: Color

    /// Spaces between the treble staff's bottom line and the bass staff's top line. Enough room for two
    /// ledger lines on each side without the staves crowding each other.
    static let grandStaffGap: CGFloat = 5

    func draw(in context: inout GraphicsContext, size: CGSize) {
        let isGrand = kind == .grand
        // Height budget in spaces: the staves plus room for ±4 ledger lines and stems.
        let spacesTall: CGFloat = isGrand ? 4 + Self.grandStaffGap + 4 + 9 : 4 + 9
        let s = max(2, min(size.height / spacesTall, size.width / 17))

        let staffWidth = min(size.width - 2 * s, 16 * s)
        let left = (size.width - staffWidth) / 2 + (isGrand ? 0.6 * s : 0)
        let right = left + staffWidth - (isGrand ? 0.6 * s : 0)

        var staves: [(clef: Clef, geometry: StaffGeometry)] = []
        switch kind {
        case .single(let clef):
            staves = [(clef, StaffGeometry(spacing: s, bottomLineY: size.height / 2 + 2 * s))]
        case .grand:
            let top = (size.height - (8 + Self.grandStaffGap) * s) / 2
            staves = [
                (.treble, StaffGeometry(spacing: s, bottomLineY: top + 4 * s)),
                (.bass, StaffGeometry(spacing: s, bottomLineY: top + (8 + Self.grandStaffGap) * s)),
            ]
        }

        let ink = GraphicsContext.Shading.color(.primary)
        let lineWidth = max(1, 0.09 * s)

        for staff in staves {
            var lines = Path()
            for y in staff.geometry.lineYs {
                lines.move(to: CGPoint(x: left, y: y))
                lines.addLine(to: CGPoint(x: right, y: y))
            }
            context.stroke(lines, with: ink, lineWidth: lineWidth)
            context.fill(NotationDrawing.clefPath(staff.clef, geometry: staff.geometry, x: left + 0.5 * s), with: ink)
        }

        if isGrand, let treble = staves.first?.geometry, let bass = staves.last?.geometry {
            // System line joining the staves, and the brace.
            let top = treble.topLineY, bottom = bass.bottomLineY
            var system = Path()
            system.move(to: CGPoint(x: left, y: top))
            system.addLine(to: CGPoint(x: left, y: bottom))
            context.stroke(system, with: ink, lineWidth: max(1, 0.16 * s))
            context.fill(bracePath(in: CGRect(x: left - 1.45 * s, y: top, width: 1.05 * s, height: bottom - top)), with: ink)
        }

        guard let note, let staff = staves.first(where: { $0.clef == note.clef }) else { return }
        let noteX = left + 4.2 * s + (right - left - 4.2 * s) * 0.42
        NotationDrawing.drawNote(position: note.clef.staffPosition(of: note.pitch), accidental: note.pitch.accidental,
                                 geometry: staff.geometry, x: noteX, color: noteColor, in: &context)
    }

    // MARK: Brace

    /// A curly brace drawn as a filled shape between two curves: thin at the tips, thick in the arms.
    private func bracePath(in rect: CGRect) -> Path {
        let (x, y, w, h) = (rect.minX, rect.minY, rect.width, rect.height)
        let mid = y + h / 2
        var path = Path()
        path.move(to: CGPoint(x: x + w, y: y))
        // Upper half, outer edge, to the middle point.
        path.addCurve(to: CGPoint(x: x, y: mid),
                      control1: CGPoint(x: x - 0.1 * w, y: y + 0.15 * h),
                      control2: CGPoint(x: x + 0.9 * w, y: mid - 0.1 * h))
        // Lower half, outer edge, to the bottom tip.
        path.addCurve(to: CGPoint(x: x + w, y: y + h),
                      control1: CGPoint(x: x + 0.9 * w, y: mid + 0.1 * h),
                      control2: CGPoint(x: x - 0.1 * w, y: y + h - 0.15 * h))
        // Back up along the inner edge, which bows less, so the arms have thickness.
        path.addCurve(to: CGPoint(x: x + 0.12 * w, y: mid),
                      control1: CGPoint(x: x + 0.75 * w, y: y + h - 0.12 * h),
                      control2: CGPoint(x: x + 0.95 * w, y: mid + 0.08 * h))
        path.addCurve(to: CGPoint(x: x + w, y: y),
                      control1: CGPoint(x: x + 0.95 * w, y: mid - 0.08 * h),
                      control2: CGPoint(x: x + 0.75 * w, y: y + 0.12 * h))
        path.closeSubpath()
        return path
    }
}

/// Note and clef drawing shared by every staff (practice, lessons). Sizes are in staff spaces.
enum NotationDrawing {
    /// A quarter note (filled head, stem) with its ledger lines and accidental, centred at `x`.
    static func drawNote(position: Int, accidental: Accidental, geometry g: StaffGeometry, x: CGFloat,
                         color: Color, in context: inout GraphicsContext) {
        let s = g.spacing
        let y = g.y(forPosition: position)
        let ink = GraphicsContext.Shading.color(color)

        // Ledger lines in the note's colour: they belong to the note, not the staff.
        let headHalfWidth = 0.7 * s
        var ledgers = Path()
        for line in Clef.ledgerLines(forStaffPosition: position) {
            let ly = g.y(forPosition: line)
            ledgers.move(to: CGPoint(x: x - headHalfWidth - 0.4 * s, y: ly))
            ledgers.addLine(to: CGPoint(x: x + headHalfWidth + 0.4 * s, y: ly))
        }
        context.stroke(ledgers, with: ink, lineWidth: max(1, 0.14 * s))

        // Filled notehead: a tilted ellipse.
        var head = context
        head.translateBy(x: x, y: y)
        head.rotate(by: .degrees(-20))
        head.fill(Path(ellipseIn: CGRect(x: -0.64 * s, y: -0.45 * s, width: 1.28 * s, height: 0.9 * s)), with: ink)

        // Stem: right side going up, left side going down, at least 3.5 spaces long and always reaching
        // the middle line when the note is far outside the staff.
        let direction = StemDirection(staffPosition: position)
        let middleY = g.y(forPosition: 4)
        let stemWidth = max(1, 0.11 * s)
        var stem = Path()
        switch direction {
        case .up:
            let sx = x + 0.6 * s
            stem.move(to: CGPoint(x: sx, y: y - 0.1 * s))
            stem.addLine(to: CGPoint(x: sx, y: min(y - 3.5 * s, middleY)))
        case .down:
            let sx = x - 0.6 * s
            stem.move(to: CGPoint(x: sx, y: y + 0.1 * s))
            stem.addLine(to: CGPoint(x: sx, y: max(y + 3.5 * s, middleY)))
        }
        context.stroke(stem, with: ink, lineWidth: stemWidth)

        // Accidental to the left of the head.
        switch accidental {
        case .natural:
            break
        case .sharp:
            // A sharp is about 2.8 spaces tall, centred on the note.
            let height = 2.8 * s
            let width = MusicGlyph.sharp.width(forHeight: height)
            let origin = CGPoint(x: x - headHalfWidth - 0.35 * s - width, y: y - height / 2)
            context.fill(MusicGlyph.sharp.path(height: height, origin: origin), with: ink)
        case .flat:
            // A flat's bowl sits on the note: the glyph extends about 2 spaces above and half a space below.
            let height = 2.5 * s
            let width = MusicGlyph.flat.width(forHeight: height)
            let origin = CGPoint(x: x - headHalfWidth - 0.3 * s - width, y: y + 0.5 * s - height)
            context.fill(MusicGlyph.flat.path(height: height, origin: origin), with: ink)
        }
    }

    static func clefPath(_ clef: Clef, geometry g: StaffGeometry, x: CGFloat) -> Path {
        switch clef {
        case .treble:
            // Spans from about 1.5 spaces below the staff to 1.75 above; the curl wraps the G line.
            let top = g.y(forPosition: 11.5)
            let bottom = g.y(forPosition: -3)
            return MusicGlyph.trebleClef.path(height: bottom - top, origin: CGPoint(x: x, y: top))
        case .bass:
            // From the top line down to just below the second line; the dots straddle the F line.
            let top = g.y(forPosition: 8.15)
            let bottom = g.y(forPosition: 1.6)
            return MusicGlyph.bassClef.path(height: bottom - top, origin: CGPoint(x: x, y: top))
        }
    }
}
