import MiddleCCore
import SwiftUI

enum StaffKind: Hashable {
    case single(Clef)
    case grand
}

/// One note to draw, with its own colour (a chord can show some notes right and others wrong).
struct StaffNote: Hashable {
    var pitch: SpelledPitch
    var color: Color = .primary
}

/// What sits at one horizontal slot: a single note or a chord on one stem, on one staff of the system.
struct StaffEvent: Hashable {
    var clef: Clef
    var notes: [StaffNote]
    /// Colour of the stem and ledger lines.
    var color: Color = .primary

    init(clef: Clef, notes: [StaffNote], color: Color = .primary) {
        self.clef = clef
        self.notes = notes
        self.color = color
    }

    init(_ item: PracticeItem, color: Color = .primary) {
        self.init(clef: item.clef, notes: [StaffNote(pitch: item.pitch, color: color)], color: color)
    }
}

/// Draws a staff (or grand staff) with notes and chords laid out left to right. All measurements are in staff
/// spaces (`s`, the distance between two lines), so the drawing scales to any size. Still no rhythm: every
/// event is a quarter note. `cursor` highlights one event (the one being asked for in a sequence).
struct StaffView: View {
    var kind: StaffKind
    var events: [StaffEvent]
    var cursor: Int?

    init(kind: StaffKind, events: [StaffEvent], cursor: Int? = nil) {
        self.kind = kind
        self.events = events
        self.cursor = cursor
    }

    /// One note, as in Note Identification.
    init(kind: StaffKind, note: PracticeItem?, noteColor: Color = .primary) {
        self.init(kind: kind, events: note.map { [StaffEvent($0, color: noteColor)] } ?? [])
    }

    var body: some View {
        Canvas { context, size in
            StaffRenderer(kind: kind, events: events, cursor: cursor).draw(in: &context, size: size)
        }
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        let staff = switch kind {
        case .single(let clef): "\(clef.title) staff"
        case .grand: "Grand staff"
        }
        switch events.count {
        case 0: return staff
        case 1 where events[0].notes.count == 1:
            return "\(staff), note on the \(events[0].clef.title.lowercased()) staff"
        case 1: return "\(staff), chord of \(events[0].notes.count) notes"
        default: return "\(staff), \(events.count) notes"
        }
    }
}

private struct StaffRenderer {
    let kind: StaffKind
    let events: [StaffEvent]
    let cursor: Int?

    /// Spaces between the treble staff's bottom line and the bass staff's top line. Enough room for two
    /// ledger lines on each side without the staves crowding each other.
    static let grandStaffGap: CGFloat = 5

    func draw(in context: inout GraphicsContext, size: CGSize) {
        let isGrand = kind == .grand
        // Height budget in spaces: the staves plus room for ±4 ledger lines and stems.
        let spacesTall: CGFloat = isGrand ? 4 + Self.grandStaffGap + 4 + 9 : 4 + 9
        let layouts = events.map { event in
            ChordLayout(notes: event.notes.map { (event.clef.staffPosition(of: $0.pitch), $0.pitch.accidental) })
        }
        let extents = layouts.map(NotationDrawing.extents)
        // Staff length in spaces: 16 by default, longer when the events need more room.
        let neededSpaces = Self.leadIn + Self.trail + extents.reduce(0) { $0 + $1.left + $1.right + Self.minGap }
        let staffSpaces = max(16, neededSpaces)
        let s = max(2, min(size.height / spacesTall, size.width / (staffSpaces + 1)))

        let staffWidth = min(size.width - 2 * s, staffSpaces * s)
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

        let xs = Self.eventXs(extents: extents, left: left, right: right, s: s)
        if let cursor, xs.indices.contains(cursor) {
            drawCursor(at: xs[cursor], extent: extents[cursor], staves: staves.map(\.geometry), s: s, in: &context)
        }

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

        for ((event, layout), x) in zip(zip(events, layouts), xs) {
            guard let staff = staves.first(where: { $0.clef == event.clef }) else { continue }
            NotationDrawing.drawChord(layout, geometry: staff.geometry, x: x, color: event.color,
                                      noteColor: { event.notes[$0].color }, in: &context)
        }
    }

    /// Spaces from the staff's left end to where notes may start (clef), and kept free at the right end.
    static let leadIn: CGFloat = 4.2
    static let trail: CGFloat = 0.8
    /// Minimum space between one event's right edge and the next one's leftmost accidental.
    static let minGap: CGFloat = 1.2

    /// Centres of the events. A single note sits where Note Identification always drew it. Several are laid
    /// out by their real widths (accidentals, flipped heads), with the spare room shared out evenly.
    static func eventXs(extents: [NotationDrawing.Extent], left: CGFloat, right: CGFloat, s: CGFloat) -> [CGFloat] {
        let start = left + leadIn * s
        if extents.count == 1 {
            let x = start + (right - start) * 0.42
            return [max(x, start + extents[0].left * s)]
        }
        let needed = extents.reduce(0) { $0 + ($1.left + $1.right + minGap) * s }
        let share = extents.isEmpty ? 0 : max(0, right - trail * s - start - needed) / CGFloat(extents.count)
        var x = start
        return extents.map { extent in
            let slot = (extent.left + extent.right + minGap) * s + share
            defer { x += slot }
            // Centre the event's ink in its slot.
            return x + (slot - (extent.left + extent.right) * s) / 2 + extent.left * s
        }
    }

    /// A soft tint band behind the current event, spanning every staff.
    private func drawCursor(at x: CGFloat, extent: NotationDrawing.Extent, staves: [StaffGeometry], s: CGFloat,
                            in context: inout GraphicsContext) {
        guard let top = staves.first?.y(forPosition: 12), let bottom = staves.last?.y(forPosition: -4) else { return }
        let rect = CGRect(x: x - (extent.left + 0.4) * s, y: top, width: (extent.left + extent.right + 0.8) * s,
                          height: bottom - top)
        context.fill(Path(roundedRect: rect, cornerRadius: 0.5 * s), with: .color(.accentColor.opacity(0.15)))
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
    static let headHalfWidth: CGFloat = 0.7
    /// Distance from a head's centre to the stem.
    static let stemOffset: CGFloat = 0.6

    /// A quarter note (filled head, stem) with its ledger lines and accidental, centred at `x`.
    static func drawNote(position: Int, accidental: Accidental, geometry g: StaffGeometry, x: CGFloat,
                         color: Color, in context: inout GraphicsContext) {
        drawChord(ChordLayout(notes: [(position, accidental)]), geometry: g, x: x, color: color,
                  noteColor: { _ in color }, in: &context)
    }

    /// A chord on one stem. `x` is the centre of the heads on the normal side of the stem; heads a second
    /// away sit on the other side. `noteColor` gives each head's colour (with its accidental) by its index in
    /// the notes the layout was made from; stem and ledger lines use `color`.
    static func drawChord(_ layout: ChordLayout, geometry g: StaffGeometry, x: CGFloat, color: Color,
                          noteColor: (Int) -> Color, in context: inout GraphicsContext) {
        guard let stemStart = layout.stemStart, let stemEnd = layout.stemEnd else { return }
        let s = g.spacing
        let ink = GraphicsContext.Shading.color(color)
        let flipOffset = 2 * stemOffset * s * (layout.stem == .up ? 1 : -1)
        func headX(_ head: ChordLayout.Head) -> CGFloat { head.side == .normal ? x : x + flipOffset }

        // Ledger lines span every head that reaches them: they belong to the notes, not the staff.
        var ledgers = Path()
        for line in layout.ledgerLines {
            let reaching = layout.heads.filter { line < Clef.bottomLinePosition ? $0.position <= line + 1 : $0.position >= line - 1 }
            guard let minX = reaching.map(headX).min(), let maxX = reaching.map(headX).max() else { continue }
            let ly = g.y(forPosition: line)
            ledgers.move(to: CGPoint(x: minX - (headHalfWidth + ledgerOverhang) * s, y: ly))
            ledgers.addLine(to: CGPoint(x: maxX + (headHalfWidth + ledgerOverhang) * s, y: ly))
        }
        context.stroke(ledgers, with: ink, lineWidth: max(1, 0.14 * s))

        // Filled noteheads: tilted ellipses.
        for head in layout.heads {
            var headContext = context
            headContext.translateBy(x: headX(head), y: g.y(forPosition: head.position))
            headContext.rotate(by: .degrees(-20))
            headContext.fill(Path(ellipseIn: CGRect(x: -0.64 * s, y: -0.45 * s, width: 1.28 * s, height: 0.9 * s)),
                             with: .color(noteColor(head.sourceIndex)))
        }

        // Stem: right side going up, left side going down, reaching at least 3.5 spaces past the last head and
        // always the middle line when the chord is far outside the staff.
        let startY = g.y(forPosition: stemStart.position)
        let endY = g.y(forPosition: stemEnd.position)
        let middleY = g.y(forPosition: 4)
        var stem = Path()
        switch layout.stem {
        case .up:
            let sx = x + stemOffset * s
            stem.move(to: CGPoint(x: sx, y: startY - 0.1 * s))
            stem.addLine(to: CGPoint(x: sx, y: min(endY - 3.5 * s, middleY)))
        case .down:
            let sx = x - stemOffset * s
            stem.move(to: CGPoint(x: sx, y: startY + 0.1 * s))
            stem.addLine(to: CGPoint(x: sx, y: max(endY + 3.5 * s, middleY)))
        }
        context.stroke(stem, with: ink, lineWidth: max(1, 0.11 * s))

        drawAccidentals(layout, geometry: g, x: x, flipOffset: flipOffset, noteColor: noteColor, in: &context)
    }

    private static let sharpHeight: CGFloat = 2.8
    private static let flatHeight: CGFloat = 2.5
    private static let accidentalGap: CGFloat = 0.3
    private static let accidentalColumnGap: CGFloat = 0.15
    private static let ledgerOverhang: CGFloat = 0.4

    /// How far a chord's ink reaches left and right of its `x`, in staff spaces.
    struct Extent {
        var left: CGFloat
        var right: CGFloat
    }

    static func extents(of layout: ChordLayout) -> Extent {
        let flipped = layout.hasFlippedHeads ? 2 * stemOffset : 0
        let heads = headHalfWidth + (layout.ledgerLines.isEmpty ? 0 : ledgerOverhang)
        var left = heads + (layout.stem == .down ? flipped : 0)
        let right = heads + (layout.stem == .up ? flipped : 0)
        let columns = accidentalColumnWidths(layout, s: 1)
        if !columns.isEmpty {
            let headsLeft = headHalfWidth + (layout.stem == .down ? flipped : 0)
            left = max(left, headsLeft + accidentalGap + columns.reduce(0, +)
                       + accidentalColumnGap * CGFloat(columns.count - 1))
        }
        return Extent(left: left, right: right)
    }

    private static func accidentalWidth(_ accidental: Accidental, s: CGFloat) -> CGFloat {
        switch accidental {
        case .natural: 0
        case .sharp: MusicGlyph.sharp.width(forHeight: sharpHeight * s)
        case .flat: MusicGlyph.flat.width(forHeight: flatHeight * s)
        }
    }

    /// Width of each accidental column (its widest accidental), column 0 first.
    private static func accidentalColumnWidths(_ layout: ChordLayout, s: CGFloat) -> [CGFloat] {
        (0..<layout.accidentalColumnCount).map { column in
            layout.heads.filter { $0.accidentalColumn == column }.map { accidentalWidth($0.accidental, s: s) }.max() ?? 0
        }
    }

    /// Accidentals in columns to the left of the heads (and of any head flipped to the left of a down stem).
    private static func drawAccidentals(_ layout: ChordLayout, geometry g: StaffGeometry, x: CGFloat,
                                        flipOffset: CGFloat, noteColor: (Int) -> Color,
                                        in context: inout GraphicsContext) {
        let s = g.spacing
        let headsLeft = x - headHalfWidth * s + (layout.stem == .down && layout.hasFlippedHeads ? flipOffset : 0)
        func width(_ accidental: Accidental) -> CGFloat { accidentalWidth(accidental, s: s) }
        // Right edge of each column: column 0 next to the heads, each further column left of the widest
        // accidental in the one before.
        var columnRight: [CGFloat] = []
        var edge = headsLeft - accidentalGap * s
        for widest in accidentalColumnWidths(layout, s: s) {
            columnRight.append(edge)
            edge -= widest + accidentalColumnGap * s
        }

        for head in layout.heads {
            guard let column = head.accidentalColumn else { continue }
            let y = g.y(forPosition: head.position)
            let shading = GraphicsContext.Shading.color(noteColor(head.sourceIndex))
            let right = columnRight[column]
            switch head.accidental {
            case .natural:
                break
            case .sharp:
                // About 2.8 spaces tall, centred on the note.
                let height = sharpHeight * s
                let origin = CGPoint(x: right - 0.05 * s - width(.sharp), y: y - height / 2)
                context.fill(MusicGlyph.sharp.path(height: height, origin: origin), with: shading)
            case .flat:
                // The bowl sits on the note: the glyph extends about 2 spaces above and half a space below.
                let height = flatHeight * s
                let origin = CGPoint(x: right - width(.flat), y: y + 0.5 * s - height)
                context.fill(MusicGlyph.flat.path(height: height, origin: origin), with: shading)
            }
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
