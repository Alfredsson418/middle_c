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
    /// Written above the note, or below it on the lower of two staves.
    var finger: Int?
    /// Under the other number, for the lower of two notes in one hand.
    var lowerFinger: Int?
    /// Played with the event before it, on the other staff, so it's drawn right under it.
    var isWithPrevious = false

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
    /// Drawn after the clef on every staff. Notes then show only the signs the key doesn't give them
    /// (a natural sign where they leave it).
    var key: KeySignature
    /// Drawn beside the first event to compare with it, without moving it.
    var aside: StaffEvent?
    /// Written above the first event, for a note that's new.
    var name: String?

    init(kind: StaffKind, events: [StaffEvent], cursor: Int? = nil, key: KeySignature = .none) {
        self.kind = kind
        self.events = events
        self.cursor = cursor
        self.key = key
    }

    /// One note, as in Note Identification.
    init(kind: StaffKind, note: PracticeItem?, noteColor: Color = .primary, aside: StaffEvent? = nil, name: String? = nil, key: KeySignature = .none) {
        self.init(kind: kind, events: note.map { [StaffEvent($0, color: noteColor)] } ?? [], key: key)
        self.aside = aside
        self.name = name
    }

    var body: some View {
        Canvas { context, size in
            StaffRenderer(kind: kind, events: events, cursor: cursor, key: key, aside: aside, name: name).draw(in: &context, size: size)
        }
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        var staff = switch kind {
        case .single(let clef): "\(clef.title) staff"
        case .grand: "Grand staff"
        }
        if key != .none { staff += ", key signature \(key.name.lowercased())" }
        switch events.count {
        case 0: return staff
        case 1 where events[0].notes.count == 1:
            return "\(staff), \(name ?? "note") on the \(events[0].clef.title.lowercased()) staff"
        case 1: return "\(staff), chord of \(events[0].notes.count) notes"
        default: return "\(staff), \(events.count) notes"
        }
    }
}

private struct StaffRenderer {
    let kind: StaffKind
    let events: [StaffEvent]
    let cursor: Int?
    let key: KeySignature
    let aside: StaffEvent?
    let name: String?

    /// How far to the right the note beside the first event is, in spaces.
    static let asideOffset: CGFloat = 4

    /// Spaces between the treble staff's bottom line and the bass staff's top line. Enough room for two
    /// ledger lines on each side without the staves crowding each other.
    static let grandStaffGap: CGFloat = 5

    func draw(in context: inout GraphicsContext, size: CGSize) {
        let isGrand = kind == .grand
        // Height budget in spaces: the staves plus room for ±4 ledger lines and stems.
        let spacesTall: CGFloat = isGrand ? 4 + Self.grandStaffGap + 4 + 9 : 4 + 9
        let layouts = events.map { event in
            ChordLayout(signs: event.notes.map { (event.clef.staffPosition(of: $0.pitch), key.sign(for: $0.pitch)) })
        }
        let extents = layouts.map(NotationDrawing.extents)
        let leadIn = NotationDrawing.leadIn(key: key)
        // Staff length in spaces: 16 by default, longer when the events need more room.
        // What's played together shares a place.
        let slots = events.indices.reduce(into: [Int]()) { $0.append(events[$1].isWithPrevious && $1 > 0 ? $0[$1 - 1] : ($0.last ?? -1) + 1) }
        let places = Dictionary(grouping: extents.indices, by: { slots[$0] }).sorted { $0.key < $1.key }.map { _, together in
            NotationDrawing.Extent(left: together.map { extents[$0].left }.max()!, right: together.map { extents[$0].right }.max()!)
        }
        let neededSpaces = leadIn + Self.trail + places.reduce(0) { $0 + $1.left + $1.right + Self.minGap }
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

        let placeXs = Self.eventXs(extents: places, left: left, right: right, s: s, leadIn: leadIn)
        let xs = slots.map { placeXs[$0] }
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
            NotationDrawing.drawKeySignature(key, clef: staff.clef, geometry: staff.geometry,
                                             x: left + NotationDrawing.keySignatureStart * s, in: &context)
        }

        if isGrand, let treble = staves.first?.geometry, let bass = staves.last?.geometry {
            // System line joining the staves, and the brace.
            let top = treble.topLineY, bottom = bass.bottomLineY
            var system = Path()
            system.move(to: CGPoint(x: left, y: top))
            system.addLine(to: CGPoint(x: left, y: bottom))
            context.stroke(system, with: ink, lineWidth: max(1, 0.16 * s))
            context.fill(NotationDrawing.bracePath(in: CGRect(x: left - 1.45 * s, y: top, width: 1.05 * s, height: bottom - top)), with: ink)
        }

        for ((event, layout), x) in zip(zip(events, layouts), xs) {
            guard let staff = staves.first(where: { $0.clef == event.clef }) else { continue }
            NotationDrawing.drawChord(layout, geometry: staff.geometry, x: x, color: event.color,
                                      noteColor: { event.notes[$0].color }, in: &context)
            if let finger = event.finger {
                let positions = layout.heads.map(\.position), isBelow = isGrand && event.clef == .bass
                let position = isBelow ? min(-4.5, Double(positions.min() ?? 0) - 3) : max(11, Double(positions.max() ?? 0) + 3)
                func draw(_ finger: Int, at position: Double) {
                    context.draw(Text(verbatim: "\(finger)").font(.system(size: 1.5 * s, weight: .medium, design: .rounded)).foregroundStyle(.secondary),
                                 at: CGPoint(x: x, y: staff.geometry.y(forPosition: position)))
                }
                if let lower = event.lowerFinger { draw(lower, at: position) }
                draw(finger, at: position + (event.lowerFinger == nil ? 0 : 3))
            }
        }
        if let name, let event = events.first, let position = layouts[0].heads.first?.position, let x = xs.first,
           let staff = staves.first(where: { $0.clef == event.clef }) {
            // Above the staff and its stem, clear of the lines.
            context.draw(Text(name).font(.system(size: 1.5 * s, weight: .semibold, design: .rounded)).foregroundStyle(Color.accentColor),
                         at: CGPoint(x: x, y: staff.geometry.y(forPosition: max(11.5, Double(position) + 3))))
        }
        if let aside, let x = xs.first, let staff = staves.first(where: { $0.clef == aside.clef }) {
            let layout = ChordLayout(signs: aside.notes.map { (aside.clef.staffPosition(of: $0.pitch), key.sign(for: $0.pitch)) })
            NotationDrawing.drawChord(layout, geometry: staff.geometry, x: x + Self.asideOffset * s, color: aside.color,
                                      noteColor: { aside.notes[$0].color }, in: &context)
        }
    }

    /// Spaces kept free at the staff's right end.
    static let trail: CGFloat = 0.8
    /// Minimum space between one event's right edge and the next one's leftmost accidental.
    static let minGap: CGFloat = 1.2

    /// Centres of the events. A single note sits where Note Identification always drew it. Several are laid
    /// out by their real widths (accidentals, flipped heads), with the spare room shared out evenly.
    static func eventXs(extents: [NotationDrawing.Extent], left: CGFloat, right: CGFloat, s: CGFloat,
                        leadIn: CGFloat) -> [CGFloat] {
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
}

/// Note and clef drawing shared by every staff (practice, lessons). Sizes are in staff spaces.
enum NotationDrawing {
    static let headHalfWidth: CGFloat = 0.7
    /// Distance from a head's centre to the stem.
    static let stemOffset: CGFloat = 0.6

    /// An upright notehead around the origin; drawn tilted by `headTilt`.
    static func headRect(_ s: CGFloat) -> CGRect { CGRect(x: -0.64 * s, y: -0.45 * s, width: 1.28 * s, height: 0.9 * s) }
    static let headTilt: Angle = .degrees(-20)

    /// A quarter note (filled head, stem) with its ledger lines and accidental, centred at `x`.
    static func drawNote(position: Int, accidental: Accidental, geometry g: StaffGeometry, x: CGFloat,
                         color: Color, in context: inout GraphicsContext) {
        drawChord(ChordLayout(notes: [(position, accidental)]), geometry: g, x: x, color: color,
                  noteColor: { _ in color }, in: &context)
    }

    /// A chord on one stem. `x` is the centre of the heads on the normal side of the stem; heads a second
    /// away sit on the other side. `noteColor` gives each head's colour (with its accidental) by its index in
    /// the notes the layout was made from; stem and ledger lines use `color`. Under a beam, `stemTip` is where the stem
    /// meets it (and there are no flags).
    static func drawChord(_ layout: ChordLayout, geometry g: StaffGeometry, x: CGFloat, color: Color,
                          noteColor: (Int) -> Color, symbol: RhythmSymbol = RhythmSymbol(.quarter), stemTip: CGFloat? = nil,
                          in context: inout GraphicsContext) {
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

        // Noteheads: tilted ellipses, hollow from half notes up. A dot on a line moves to the space above.
        for head in layout.heads {
            var headContext = context
            headContext.translateBy(x: headX(head), y: g.y(forPosition: head.position))
            if symbol.value != .whole { headContext.rotate(by: headTilt) }
            let shape = switch symbol.value {
            case .whole: RhythmGlyph.wholeHead(s: s)
            case .half: RhythmGlyph.halfHead(s: s)
            default: Path(ellipseIn: headRect(s))
            }
            headContext.fill(shape, with: .color(noteColor(head.sourceIndex)), style: FillStyle(eoFill: true))
            if symbol.isDotted {
                let y = g.y(forPosition: head.position.isMultiple(of: 2) ? head.position + 1 : head.position)
                let right = (layout.heads.map(headX).max() ?? x) + 1.05 * s
                context.fill(Path(ellipseIn: CGRect(x: right, y: y - 0.21 * s, width: 0.42 * s, height: 0.42 * s)),
                             with: .color(noteColor(head.sourceIndex)))
            }
        }

        // Stem: right side going up, left side going down, reaching at least 3.5 spaces past the last head and
        // always the middle line when the chord is far outside the staff.
        if symbol.value != .whole {
            let up = layout.stem == .up
            let sx = x + (up ? stemOffset : -stemOffset) * s
            let tip = stemTip ?? Self.stemTip(up: up, end: stemEnd.position, geometry: g)
            let width = max(1, 0.11 * s)
            context.stroke(Path { stem in
                stem.move(to: CGPoint(x: sx, y: g.y(forPosition: stemStart.position) + (up ? -0.1 : 0.1) * s))
                stem.addLine(to: CGPoint(x: sx, y: tip))
            }, with: ink, lineWidth: width)
            if stemTip == nil {
                for flag in 0..<symbol.value.flagCount {
                    let shape = RhythmGlyph.flag(s: s).applying(CGAffineTransform(scaleX: 1, y: up ? 1 : -1))
                    context.fill(shape.offsetBy(dx: sx - width / 2, dy: tip + CGFloat(flag) * (up ? 0.85 : -0.85) * s), with: ink)
                }
            }
        }

        drawAccidentals(layout, geometry: g, x: x, flipOffset: flipOffset, noteColor: noteColor, in: &context)
    }

    /// Where a stem ends when it isn't under a beam.
    static func stemTip(up: Bool, end: Int, geometry g: StaffGeometry) -> CGFloat {
        let y = g.y(forPosition: end), middle = g.y(forPosition: 4)
        return up ? min(y - 3.5 * g.spacing, middle) : max(y + 3.5 * g.spacing, middle)
    }

    private static let sharpHeight: CGFloat = 2.8
    private static let flatHeight: CGFloat = 2.5
    private static let naturalHeight: CGFloat = 2.8
    private static let accidentalGap: CGFloat = 0.3
    private static let accidentalColumnGap: CGFloat = 0.15
    private static let ledgerOverhang: CGFloat = 0.4

    // MARK: Brace

    /// A curly brace drawn as a filled shape between two curves: thin at the tips, thick in the arms.
    static func bracePath(in rect: CGRect) -> Path {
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

    private static func signWidth(_ sign: AccidentalSign?, s: CGFloat) -> CGFloat {
        switch sign {
        case nil: 0
        case .sharp: MusicGlyph.sharp.width(forHeight: sharpHeight * s)
        case .flat: MusicGlyph.flat.width(forHeight: flatHeight * s)
        case .natural: MusicGlyph.natural.width(forHeight: naturalHeight * s)
        }
    }

    /// A sign with its right edge at `right`, placed on the line or space at `y`.
    private static func signPath(_ sign: AccidentalSign, right: CGFloat, y: CGFloat, s: CGFloat) -> Path {
        let width = signWidth(sign, s: s)
        switch sign {
        case .sharp:
            // About 2.8 spaces tall, centred on the note.
            let height = sharpHeight * s
            return MusicGlyph.sharp.path(height: height, origin: CGPoint(x: right - width, y: y - height / 2))
        case .flat:
            // The bowl sits on the note: the glyph extends about 2 spaces above and half a space below.
            let height = flatHeight * s
            return MusicGlyph.flat.path(height: height, origin: CGPoint(x: right - width, y: y + 0.5 * s - height))
        case .natural:
            // Centred on the note, like the sharp.
            let height = naturalHeight * s
            return MusicGlyph.natural.path(height: height, origin: CGPoint(x: right - width, y: y - height / 2))
        }
    }

    // MARK: Key signatures

    /// Where a key signature starts, in spaces from the staff's left end: past the wider clef glyph (drawn
    /// half a space in, at the heights `clefPath` uses), plus a gap, so both staves of a grand staff line up.
    static let keySignatureStart: CGFloat = {
        let treble = MusicGlyph.trebleClef.width(forHeight: (11.5 + 3) / 2)
        let bass = MusicGlyph.bassClef.width(forHeight: (8.15 - 1.6) / 2)
        return 0.5 + max(treble, bass) + 0.7
    }()
    /// Horizontal distance between neighbouring sharps or flats of a signature, in spaces.
    private static let keySignatureGap: CGFloat = 0.12

    /// Width of a key signature, in spaces.
    static func keySignatureWidth(_ key: KeySignature) -> CGFloat {
        guard let sign = AccidentalSign(key.accidental) else { return 0 }
        let one = signWidth(sign, s: 1)
        return CGFloat(key.letters.count) * one + CGFloat(max(0, key.letters.count - 1)) * keySignatureGap
    }

    /// Spaces from the staff's left end to where notes may start: past the clef, and the key signature if any.
    /// Without a signature this is where notes have always started.
    static func leadIn(key: KeySignature) -> CGFloat {
        key == .none ? 4.2 : keySignatureStart + keySignatureWidth(key) + 1.0
    }

    /// The key signature's sharps or flats, left to right from `x`, at their standard positions for the clef.
    static func drawKeySignature(_ key: KeySignature, clef: Clef, geometry g: StaffGeometry, x: CGFloat,
                                 color: Color = .primary, in context: inout GraphicsContext) {
        guard let sign = AccidentalSign(key.accidental) else { return }
        let s = g.spacing
        let width = signWidth(sign, s: s)
        for (index, position) in key.staffPositions(clef: clef).enumerated() {
            let right = x + CGFloat(index) * (width + keySignatureGap * s) + width
            context.fill(signPath(sign, right: right, y: g.y(forPosition: position), s: s), with: .color(color))
        }
    }

    /// Width of each accidental column (its widest accidental), column 0 first.
    private static func accidentalColumnWidths(_ layout: ChordLayout, s: CGFloat) -> [CGFloat] {
        (0..<layout.accidentalColumnCount).map { column in
            layout.heads.filter { $0.accidentalColumn == column }.map { signWidth($0.sign, s: s) }.max() ?? 0
        }
    }

    /// Accidentals in columns to the left of the heads (and of any head flipped to the left of a down stem).
    private static func drawAccidentals(_ layout: ChordLayout, geometry g: StaffGeometry, x: CGFloat,
                                        flipOffset: CGFloat, noteColor: (Int) -> Color,
                                        in context: inout GraphicsContext) {
        let s = g.spacing
        let headsLeft = x - headHalfWidth * s + (layout.stem == .down && layout.hasFlippedHeads ? flipOffset : 0)
        // Right edge of each column: column 0 next to the heads, each further column left of the widest
        // accidental in the one before.
        var columnRight: [CGFloat] = []
        var edge = headsLeft - accidentalGap * s
        for widest in accidentalColumnWidths(layout, s: s) {
            columnRight.append(edge)
            edge -= widest + accidentalColumnGap * s
        }

        for head in layout.heads {
            guard let column = head.accidentalColumn, let sign = head.sign else { continue }
            let y = g.y(forPosition: head.position)
            // Sharps sit a hair further from the head than flats, as before.
            let right = columnRight[column] - (sign == .flat ? 0 : 0.05 * s)
            context.fill(signPath(sign, right: right, y: y, s: s), with: .color(noteColor(head.sourceIndex)))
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
