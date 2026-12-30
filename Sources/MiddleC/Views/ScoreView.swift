import MiddleCCore
import SwiftUI

/// Written music with note values, beams and bar lines, on one staff or two. Fills the space it gets, over as many lines as
/// makes it biggest; `spacing` fixes the size instead, for music that scrolls.
struct ScoreView: View {
    let score: Score
    /// Colours by event, then by note; primary when missing.
    var colors: [Int: [Color]] = [:]
    /// The moment to play next, in ticks, shown as a soft band.
    var cursor: Int?
    /// SF Symbols under events, so that being early or late doesn't take colour vision to read.
    var symbols: [Int: String] = [:]
    var spacing: CGFloat?

    var body: some View {
        Canvas { context, size in
            var engraver = ScoreEngraver(score: score)
            // Symbols under the lower of two staves need more room than notes do.
            let _ = engraver.roomBelow = score.clefs.count > 1 && symbols.keys.contains { score.events[$0].staff == 1 } ? 2.6 : 0
            let s = spacing ?? engraver.bestSpacing(in: size)
            ScoreRenderer(engraver: engraver, colors: colors, cursor: cursor, symbols: symbols, s: s).draw(in: &context, size: size)
        }
        .accessibilityElement()
        .accessibilityLabel(description)
    }

    private var description: String {
        let staff = score.clefs.count == 1 ? "\(score.clefs[0].title) staff" : "Grand staff"
        let key = score.key == .none ? "" : ", key signature \(score.key.name.lowercased())"
        return "\(staff)\(key), \(score.beatsPerBar) \(score.beatUnit), \(score.barCount) \(score.barCount == 1 ? "bar" : "bars")"
    }
}

/// One line of a longer piece, for a list of them that scrolls. Click a bar to choose it.
struct ScoreLineView: View {
    let engraver: ScoreEngraver
    let systems: [Range<Int>]
    let index: Int
    var colors: [Int: [Color]] = [:]
    var cursor: Int?
    var symbols: [Int: String] = [:]
    var passage: Range<Int>?
    let spacing: CGFloat
    var onBar: (Int) -> Void = { _ in }
    @State private var width: CGFloat = 0

    var body: some View {
        let bars = systems[index]
        Canvas { context, size in
            ScoreRenderer(engraver: engraver, colors: colors, cursor: cursor, symbols: symbols, shaded: passage, showsBarNumbers: true, s: spacing)
                .draw(system: index, of: systems, in: &context, size: size)
        }
        .frame(height: engraver.systemHeight * spacing)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .contentShape(.rect)
        .onTapGesture { point in
            let layout = engraver.layout(bars, isShortLast: index > 0 && index == systems.count - 1, left: spacing / 2, width: width - spacing, s: spacing)
            if let bar = layout.lines.firstIndex(where: { point.x < $0 }) { onBar(bars.lowerBound + bar) }
        }
        .accessibilityElement()
        .accessibilityLabel("Bars \(engraver.number(ofBar: bars.lowerBound)) to \(engraver.number(ofBar: bars.upperBound - 1))")
    }
}

/// Where everything goes, in staff spaces.
struct ScoreEngraver {
    struct Column {
        let tick: Int
        /// Ink to the left and right of the note's centre.
        var left: CGFloat = 0, right: CGFloat = 0
        /// From this centre to the next column's, or to the bar line.
        var width: CGFloat = 0
    }

    let score: Score
    let layouts: [ChordLayout]
    let triplets: [[Int]]
    /// Staff positions each rest is moved by, where a staff has two voices.
    let restShifts: [Int]
    let stems: [StemDirection]
    let beams: [Score.BeamGroup]
    /// Room for notes far from the staff, beyond what every line has.
    let extraAbove: CGFloat, extraBelow: CGFloat
    /// Fingers for what each staff plays at a moment, the lowest note's first: over the upper staff and under the lower.
    let fingers: [FingerPlace: [Int]]
    let showsFingers: Bool
    /// Columns per bar: one for every moment something starts.
    let bars: [[Column]]

    static let gap: CGFloat = 1
    static let barPadding: CGFloat = 1.3
    static let timeSignatureWidth: CGFloat = 2.4
    static let trail: CGFloat = 0.8

    struct FingerPlace: Hashable {
        var staff: Int, tick: Int
    }

    static let fingerHeight: CGFloat = 1.25

    /// Nil for no fingers.
    init(score: Score, fingers: [SongPassage.NoteRef: Int]? = nil) {
        self.score = score
        showsFingers = fingers != nil
        self.fingers = Dictionary(grouping: fingers ?? [:]) { FingerPlace(staff: score.events[$0.key.event].staff, tick: score.events[$0.key.event].start) }
            .mapValues { places in
                places.sorted { score.events[$0.key.event].notes[$0.key.note].pitch.midiNumber < score.events[$1.key.event].notes[$1.key.note].pitch.midiNumber }.map(\.value)
            }
        let stems = score.stems()
        let beams = score.beamGroups
        let beamed = Set(beams.flatMap(\.events))
        layouts = zip(score.events, stems).map { event, stem in
            ChordLayout(signs: event.notes.map { (score.clefs[event.staff].staffPosition(of: $0.pitch), $0.sign) }, stem: stem)
        }
        self.stems = stems
        triplets = score.tripletGroups
        restShifts = score.restShifts()
        self.beams = beams

        // Notes, with their stems, that go further out than there's room for anyway.
        var above: CGFloat = 0, below: CGFloat = 0
        let signs = Set(score.events.filter { $0.ornament != nil && $0.staff == 0 }.map(\.start))
        for (index, event) in score.events.enumerated() {
            if event.isRest, restShifts[index] != 0 {
                let rest = event.symbol.value.restPositions
                if event.staff == 0 { above = max(above, CGFloat(rest.upperBound + restShifts[index]) / 2 - 4) }
                if event.staff == score.clefs.count - 1 { below = max(below, -CGFloat(rest.lowerBound + restShifts[index]) / 2) }
            }
            let positions = layouts[index].heads.map(\.position)
            guard let low = positions.min(), let high = positions.max() else { continue }
            let stem: CGFloat = event.symbol.value == .whole ? 0.6 : beamed.contains(index) ? 4.5 : 3.6
            let numbers = CGFloat(self.fingers[FingerPlace(staff: event.staff, tick: event.start)]?.count ?? 0) * Self.fingerHeight
            let isLower = event.staff > 0
            if event.staff == score.clefs.count - 1 {
                below = max(below, max(0, (stems[index] == .down ? stem : 0.6) - CGFloat(low) / 2) + (isLower ? numbers + 0.3 : 0))
            }
            if event.staff == 0 { above = max(above, max(0, CGFloat(high) / 2 - 4 + (stems[index] == .up ? stem : 0.6)) + numbers + 0.3 + (signs.contains(event.start) ? 2 : 0)) }
        }
        extraBelow = max(0, below - (score.clefs.count == 1 ? 4 : 1))
        extraAbove = max(0, above - 4)

        let crossed = Set(score.crossedBars)
        // For those: the room each staff's notes need by themselves, by tick.
        var inks: [Int: [Int: Column]] = [:]
        var columns: [[Int: Column]] = Array(repeating: [:], count: score.barCount)
        for (index, event) in score.events.enumerated() where !event.isBarRest && score.bar(of: event) < score.barCount {
            var column = columns[score.bar(of: event)][event.start] ?? Column(tick: event.start)
            var ink = event.isRest ? NotationDrawing.Extent(left: 0.7, right: 0.7) : NotationDrawing.extents(of: layouts[index])
            if let first = Self.graceOffsets(event, layout: layouts[index]).first { ink.left = -first + 0.7 + (event.graces[0].sign == nil ? 0 : 0.9) }
            if event.symbol.isDotted { ink.right += 0.8 }
            if !event.isRest, !beamed.contains(index), event.symbol.value.flagCount > 0, stems[index] == .up { ink.right += 0.9 }
            if crossed.contains(score.bar(of: event)) {
                var own = inks[event.staff, default: [:]][event.start] ?? Column(tick: event.start)
                (own.left, own.right) = (max(own.left, ink.left), max(own.right, ink.right))
                inks[event.staff, default: [:]][event.start] = own
            }
            column.left = max(column.left, ink.left)
            column.right = max(column.right, ink.right)
            columns[score.bar(of: event)][event.start] = column
        }
        bars = columns.enumerated().map { bar, byTick in
            var row = byTick.values.sorted { $0.tick < $1.tick }
            // A bar of rest in every staff still needs room.
            if row.isEmpty { row = [Column(tick: score.barLines[bar], left: 0, right: 0)] }
            if crossed.contains(bar) {
                // True to time, so that each hand looks as even as it sounds. Notes on different staves can be as close as they like.
                let range = score.barLines[bar]..<score.barLines[bar + 1]
                let widths = inks.values.map { staff in
                    let own = staff.values.filter { range.contains($0.tick) }.sorted { $0.tick < $1.tick }
                    return zip(own, own.dropFirst()).map { ($0.right + Self.gap + $1.left) / CGFloat($1.tick - $0.tick) }.max() ?? 0
                }
                let perTick = max(0.3, widths.max() ?? 0)
                for index in row.indices {
                    row[index].width = CGFloat((index == row.count - 1 ? range.upperBound : row[index + 1].tick) - row[index].tick) * perTick
                }
                return row
            }
            for index in row.indices {
                let isLast = index == row.count - 1
                let end = isLast ? score.barLines[bar + 1] : row[index + 1].tick
                let sixteenths = CGFloat(end - row[index].tick) / CGFloat(Score.ticksPerQuarter) * 4
                // Longer notes get more room, but not in proportion, as in print.
                row[index].width = max(1.75 * sixteenths.squareRoot(), row[index].right + Self.gap + (isLast ? 0 : row[index + 1].left))
            }
            return row
        }
    }

    /// How big small notes are.
    static let graceScale: CGFloat = 0.62

    /// Where an event's small notes stand, left of it.
    static func graceOffsets(_ event: Score.Event, layout: ChordLayout) -> [CGFloat] {
        var x = -NotationDrawing.extents(of: layout).left - 0.9
        return event.graces.reversed().map { note in
            defer { x -= 1.35 + (note.sign == nil ? 0 : 0.8) }
            return x
        }.reversed()
    }

    func leadIn(isFirst: Bool) -> CGFloat {
        NotationDrawing.leadIn(key: score.key) - (score.key == .none ? 0.4 : 0.6) + (isFirst ? Self.timeSignatureWidth : 1)
    }

    func width(ofBar bar: Int) -> CGFloat {
        Self.barPadding + (bars[bar].first?.left ?? 0) + bars[bar].reduce(0) { $0 + $1.width }
    }

    func width(of system: Range<Int>) -> CGFloat {
        leadIn(isFirst: system.lowerBound == 0) + system.reduce(Self.trail) { $0 + width(ofBar: $1) } + (score.clefs.count > 1 ? 1.6 : 0)
    }

    /// Where the bars and notes of one line go.
    struct SystemLayout {
        /// The staff's ends.
        var left: CGFloat, right: CGFloat
        /// Note centres, by tick.
        var xs: [Int: CGFloat] = [:]
        /// Where each bar begins and ends.
        var starts: [CGFloat] = [], lines: [CGFloat] = []
    }

    func layout(_ bars: Range<Int>, isShortLast: Bool, left outerLeft: CGFloat, width: CGFloat, s: CGFloat) -> SystemLayout {
        let brace: CGFloat = score.clefs.count > 1 ? 1.6 : 0
        let needed = self.width(of: bars)
        // The last line only fills up when it's nearly full anyway.
        let isShort = isShortLast && needed * s < 0.7 * width
        var layout = SystemLayout(left: outerLeft + brace * s, right: isShort ? outerLeft + needed * 1.15 * s : outerLeft + width)
        let columnWidth = bars.reduce(0) { $0 + self.bars[$1].reduce(0) { $0 + $1.width } }
        let stretch = max(1, ((layout.right - layout.left) / s - (needed - columnWidth - brace)) / columnWidth)
        var x = layout.left + leadIn(isFirst: bars.lowerBound == 0) * s
        for bar in bars {
            layout.starts.append(x)
            x += (Self.barPadding + (self.bars[bar].first?.left ?? 0)) * s
            for column in self.bars[bar] {
                layout.xs[column.tick] = x
                x += column.width * stretch * s
            }
            if bar == bars.upperBound - 1 { x = layout.right }
            layout.lines.append(x)
        }
        return layout
    }

    func number(ofBar bar: Int) -> Int { score.number(ofBar: bar) }

    /// From the top of one line of music to the next.
    var systemHeight: CGFloat { (score.clefs.count == 1 ? 12 : 13 + StaffGap.grand) + extraAbove + max(extraBelow, roomBelow) }
    var roomBelow: CGFloat = 0

    enum StaffGap { static let grand: CGFloat = 8 }

    /// Bars per line, as many as fit.
    func systems(width: CGFloat) -> [Range<Int>] {
        var systems: [Range<Int>] = []
        var start = 0
        for bar in bars.indices.dropFirst() where self.width(of: start..<bar + 1) > width {
            systems.append(start..<bar)
            start = bar
        }
        return bars.isEmpty ? [] : systems + [start..<bars.count]
    }

    /// The biggest size at which everything fits.
    func bestSpacing(in size: CGSize) -> CGFloat {
        var s: CGFloat = 17
        while s > 3, !fits(size, s) { s -= 0.25 }
        return s
    }

    private func fits(_ size: CGSize, _ s: CGFloat) -> Bool {
        let systems = systems(width: size.width / s - 1)
        return CGFloat(systems.count) * systemHeight * s <= size.height && systems.allSatisfy { (width(of: $0) + 1) * s <= size.width }
    }

    func height(width: CGFloat, spacing s: CGFloat) -> CGFloat { CGFloat(systems(width: width / s - 1).count) * systemHeight * s }
}

private struct ScoreRenderer {
    let engraver: ScoreEngraver
    let colors: [Int: [Color]]
    let cursor: Int?
    let symbols: [Int: String]
    /// Bars that are shaded: the passage being practised.
    var shaded: Range<Int>?
    var showsBarNumbers = false
    let s: CGFloat

    private var score: Score { engraver.score }

    /// Where an event ended up, for beams and ties.
    private struct Place {
        var x: CGFloat
        var system: Int
        var geometry: StaffGeometry
    }

    func draw(in context: inout GraphicsContext, size: CGSize) {
        let systems = engraver.systems(width: size.width / s - 1)
        let height = engraver.systemHeight * s
        var top = max(0, (size.height - height * CGFloat(systems.count)) / 2)
        let widest = systems.map(engraver.width).max() ?? 0
        // A short exercise isn't pulled across the whole window.
        let width = systems.count > 1 ? size.width - s : min(size.width - s, max(widest * 1.35, 20) * s)
        var places: [Int: Place] = [:]
        for (index, bars) in systems.enumerated() {
            drawSystem(bars, index: index, isLast: index == systems.count - 1, left: (size.width - width) / 2, width: width, top: top,
                       places: &places, in: &context)
            top += height
        }
        drawNotes(places, in: &context)
    }

    /// One line of the music, filling the width.
    func draw(system index: Int, of systems: [Range<Int>], in context: inout GraphicsContext, size: CGSize) {
        var places: [Int: Place] = [:]
        drawSystem(systems[index], index: index, isLast: index == systems.count - 1, left: s / 2, width: size.width - s, top: 0,
                   places: &places, in: &context)
        drawNotes(places, in: &context)
    }

    private func drawSystem(_ bars: Range<Int>, index system: Int, isLast: Bool, left outerLeft: CGFloat, width: CGFloat, top: CGFloat,
                            places: inout [Int: Place], in context: inout GraphicsContext) {
        let isGrand = score.clefs.count > 1
        let layout = engraver.layout(bars, isShortLast: isLast && system > 0, left: outerLeft, width: width, s: s)
        let (left, right, xs, lines) = (layout.left, layout.right, layout.xs, layout.lines)
        let staves = score.clefs.indices.map { staff in
            StaffGeometry(spacing: s, bottomLineY: top + (engraver.extraAbove + 4 + 4 + CGFloat(staff) * (4 + ScoreEngraver.StaffGap.grand)) * s)
        }
        let ink = GraphicsContext.Shading.color(.primary)
        let lead = engraver.leadIn(isFirst: bars.lowerBound == 0)

        // Under everything: the passage, and the cursor.
        if let shaded, let first = bars.first(where: shaded.contains), let last = bars.last(where: shaded.contains) {
            let from = layout.starts[first - bars.lowerBound], to = lines[last - bars.lowerBound]
            context.fill(Path(CGRect(x: from, y: staves[0].y(forPosition: 12), width: to - from,
                                     height: staves[staves.count - 1].y(forPosition: -4) - staves[0].y(forPosition: 12))),
                         with: .color(.accentColor.opacity(0.07)))
        }
        if let cursor, let bar = bars.first(where: { bar in engraver.bars[bar].contains { $0.tick == cursor } }), let x = xs[cursor],
           let column = engraver.bars[bar].first(where: { $0.tick == cursor }) {
            drawCursor(at: x, column: column, staves: staves, in: &context)
        }
        if showsBarNumbers, bars.lowerBound > 0 {
            context.draw(Text(verbatim: "\(engraver.number(ofBar: bars.lowerBound))").font(.system(size: 1.3 * s)).foregroundStyle(.secondary),
                         at: CGPoint(x: left, y: staves[0].y(forPosition: 10.5)), anchor: .leading)
        }

        for (staff, geometry) in staves.enumerated() {
            let clef = score.clefs[staff]
            context.stroke(Path { path in
                for y in geometry.lineYs {
                    path.move(to: CGPoint(x: left, y: y))
                    path.addLine(to: CGPoint(x: right, y: y))
                }
            }, with: ink, lineWidth: max(1, 0.09 * s))
            context.fill(NotationDrawing.clefPath(clef, geometry: geometry, x: left + 0.5 * s), with: ink)
            NotationDrawing.drawKeySignature(score.key, clef: clef, geometry: geometry, x: left + NotationDrawing.keySignatureStart * s, in: &context)
            if bars.lowerBound == 0 {
                let x = left + (lead - ScoreEngraver.timeSignatureWidth / 2 + 0.2) * s
                for (text, position) in [("\(score.beatsPerBar)", 6), ("\(score.beatUnit)", 2)] {
                    context.draw(Text(verbatim: text).font(.system(size: 2.75 * s, weight: .bold, design: .serif)).foregroundStyle(.primary),
                                 at: CGPoint(x: x, y: geometry.y(forPosition: position)))
                }
            }
        }

        // Bar lines run through both staves.
        let barTop = staves[0].topLineY, barBottom = staves[staves.count - 1].bottomLineY
        func barLine(_ x: CGFloat, width: CGFloat) {
            context.fill(Path(CGRect(x: x - width, y: barTop, width: width, height: barBottom - barTop)), with: ink)
        }
        let thin = max(1, 0.16 * s)
        for (line, x) in lines.enumerated() {
            if isLast, line == lines.count - 1 {
                barLine(x, width: 0.45 * s)
                barLine(x - 0.8 * s, width: thin)
            } else {
                barLine(x, width: thin)
            }
        }
        if isGrand {
            barLine(left + thin, width: thin)
            context.fill(NotationDrawing.bracePath(in: CGRect(x: left - 1.45 * s, y: barTop, width: 1.05 * s, height: barBottom - barTop)), with: ink)
        }

        drawDynamics(bars, layout: layout, staves: staves, in: &context)

        func middle(_ bar: Int) -> CGFloat { (layout.starts[bar - bars.lowerBound] + lines[bar - bars.lowerBound]) / 2 }
        for (index, event) in score.events.enumerated() where bars.contains(score.bar(of: event)) {
            guard let x = event.isBarRest ? middle(score.bar(of: event)) : xs[event.start] else { continue }
            places[index] = Place(x: x, system: system, geometry: staves[event.staff])
        }
    }

    /// Between the staves, or under a single one. A wedge that goes over the end of the line goes on in the next.
    private func drawDynamics(_ bars: Range<Int>, layout: ScoreEngraver.SystemLayout, staves: [StaffGeometry], in context: inout GraphicsContext) {
        guard !score.dynamics.isEmpty else { return }
        let from = score.barLines[bars.lowerBound], to = score.barLines[bars.upperBound]
        let y = staves.count > 1 ? (staves[0].bottomLineY + staves[1].topLineY) / 2 : staves[0].bottomLineY + 3.4 * s
        func x(_ tick: Int) -> CGFloat {
            if tick >= to { return layout.lines[layout.lines.count - 1] - 0.4 * s }
            if let x = layout.xs[tick] { return x }
            // Between two notes: as far along as it is in time.
            let before = layout.xs.filter { $0.key < tick }.max { $0.key < $1.key }, after = layout.xs.filter { $0.key > tick }.min { $0.key < $1.key }
            guard let before else { return after?.value ?? layout.starts[0] }
            let end = after.map { ($0.key, $0.value) } ?? (to, layout.right)
            return before.value + (end.1 - before.value) * CGFloat(tick - before.key) / CGFloat(max(1, end.0 - before.key))
        }
        let letters = Set(score.dynamics.filter { $0.end == nil }.map(\.tick))
        for mark in score.dynamics {
            switch mark.kind {
            case .level(let level):
                guard (from..<to).contains(mark.tick) else { continue }
                context.draw(Text(verbatim: level.rawValue).font(.system(size: 2.3 * s, weight: .bold, design: .serif).italic()).foregroundStyle(.primary),
                             at: CGPoint(x: x(mark.tick), y: y))
            case .louder(let end), .softer(let end):
                guard mark.tick < to, end > from else { continue }
                let left = x(max(mark.tick, from)) + (letters.contains(mark.tick) ? 1.7 : 0) * s
                let right = x(min(end, to)) - (letters.contains(end) ? 1.7 : 0.3) * s
                guard right > left + s else { continue }
                // How far open it is where this line's part of it begins and ends.
                let isLouder = if case .louder = mark.kind { true } else { false }
                func opening(_ tick: Int) -> CGFloat {
                    let along = CGFloat(tick - mark.tick) / CGFloat(end - mark.tick)
                    return (isLouder ? along : 1 - along) * 0.75 * s
                }
                let first = opening(max(mark.tick, from)), last = opening(min(end, to))
                context.stroke(Path { path in
                    for side: CGFloat in [-1, 1] {
                        path.move(to: CGPoint(x: left, y: y + side * first))
                        path.addLine(to: CGPoint(x: right, y: y + side * last))
                    }
                }, with: .color(.primary), lineWidth: max(1, 0.13 * s))
            }
        }
    }

    private func drawCursor(at x: CGFloat, column: ScoreEngraver.Column, staves: [StaffGeometry], in context: inout GraphicsContext) {
        guard let top = staves.first?.y(forPosition: 12), let bottom = staves.last?.y(forPosition: -4) else { return }
        let left = max(column.left, 0.7) + 0.4, right = max(column.right, 0.7) + 0.4
        context.fill(Path(roundedRect: CGRect(x: x - left * s, y: top, width: (left + right) * s, height: bottom - top), cornerRadius: 0.5 * s),
                     with: .color(.accentColor.opacity(0.15)))
    }

    // MARK: Notes

    private func color(_ event: Int, _ note: Int) -> Color {
        guard let colors = colors[event], colors.indices.contains(note) else { return .primary }
        return colors[note]
    }

    /// Stems take a colour only when the whole chord has it.
    private func color(_ event: Int) -> Color {
        let colors = Set(score.events[event].notes.indices.map { color(event, $0) })
        return colors.count == 1 ? colors.first! : .primary
    }

    private func drawNotes(_ places: [Int: Place], in context: inout GraphicsContext) {
        var tips: [Int: CGFloat] = [:]
        for group in engraver.beams { drawBeams(group, places: places, tips: &tips, in: &context) }
        for group in engraver.triplets { drawTriplet(group, places: places, tips: tips, in: &context) }
        for (index, event) in score.events.enumerated() {
            guard let place = places[index] else { continue }
            if event.isRest {
                let value = event.isBarRest ? .whole : event.symbol.value
                let shift = engraver.restShifts[index]
                let y = place.geometry.y(forPosition: (value == .whole ? 6 : 4) + shift)
                context.fill(RhythmGlyph.rest(value, s: s).offsetBy(dx: place.x, dy: y), with: .color(.primary))
                if event.symbol.isDotted, !event.isBarRest {
                    context.fill(Path(ellipseIn: CGRect(x: place.x + s, y: place.geometry.y(forPosition: 5 + shift) - 0.21 * s,
                                                        width: 0.42 * s, height: 0.42 * s)), with: .color(.primary))
                }
                continue
            }
            NotationDrawing.drawChord(engraver.layouts[index], geometry: place.geometry, x: place.x, color: color(index),
                                      noteColor: { color(index, $0) }, symbol: event.symbol, stemTip: tips[index], in: &context)
            if !event.graces.isEmpty { drawGraces(event, index: index, place: place, in: &context) }
            if let ornament = event.ornament { drawOrnament(ornament, event: index, place: place, tip: tips[index], in: &context) }
            for (note, written) in event.notes.enumerated() where written.isTiedToNext {
                drawTie(from: index, note: note, places: places, in: &context)
            }
            if let symbol = symbols[index] { drawSymbol(symbol, event: index, place: place, in: &context) }
        }
        drawFingers(places, tips: tips, in: &context)
        // Ties that come in from a line that isn't drawn here.
        guard let first = places.keys.min(), first > 0 else { return }
        for index in 0..<first where places[index] == nil {
            for (note, written) in score.events[index].notes.enumerated() where written.isTiedToNext {
                guard let to = tieEnd(from: index, pitch: written.pitch), let place = places[to] else { continue }
                drawTieCurve(event: index, note: note, from: place.x - 2.6 * s, to: place.x - 0.5 * s, geometry: place.geometry, in: &context)
            }
        }
    }

    /// Stems up, whatever the note's do. One by itself has a flag, with a line through it when it's crushed in; more share two beams.
    private func drawGraces(_ event: Score.Event, index: Int, place: Place, in context: inout GraphicsContext) {
        let clef = score.clefs[event.staff], small = ScoreEngraver.graceScale * s
        let positions = event.graces.map { clef.staffPosition(of: $0.pitch) }, xs = ScoreEngraver.graceOffsets(event, layout: engraver.layouts[index]).map { place.x + $0 * s }
        let ys = positions.map { place.geometry.y(forPosition: $0) }, tip = (ys.min() ?? 0) - 2.9 * small
        for (index, note) in event.graces.enumerated() {
            let (x, y, position) = (xs[index], ys[index], positions[index])
            // A staff of its own size, where this position is at the same height.
            let geometry = StaffGeometry(spacing: small, bottomLineY: y + Double(position) * small / 2)
            NotationDrawing.drawChord(ChordLayout(signs: [(position, note.sign)], stem: .up), geometry: geometry, x: x, color: .primary, noteColor: { _ in .primary },
                                      symbol: RhythmSymbol(.eighth), stemTip: event.graces.count > 1 ? tip : nil, in: &context)
        }
        let stem = NotationDrawing.stemOffset * small, width = max(1, 0.1 * s)
        if event.graces.count > 1, let first = xs.first, let last = xs.last {
            for beam in 0..<2 {
                context.fill(Path(CGRect(x: first + stem, y: tip + CGFloat(beam) * 0.8 * small, width: last - first, height: 0.45 * small)), with: .color(.primary))
            }
        } else if event.hasCrushedGraces, let x = xs.first, let y = ys.first {
            context.stroke(Path { path in
                path.move(to: CGPoint(x: x + stem - 0.75 * small, y: y - 1.5 * small))
                path.addLine(to: CGPoint(x: x + stem + 0.95 * small, y: y - 2.9 * small))
            }, with: .color(.primary), lineWidth: width)
        }
    }

    /// Over the staff, the note and its stem.
    private func drawOrnament(_ ornament: Ornament, event index: Int, place: Place, tip: CGFloat?, in context: inout GraphicsContext) {
        let g = place.geometry, layout = engraver.layouts[index], event = score.events[index]
        var top = min(g.topLineY, g.y(forPosition: layout.heads.map(\.position).max() ?? 4) - 0.5 * s)
        if engraver.stems[index] == .up, event.symbol.value != .whole {
            top = min(top, tip ?? NotationDrawing.stemTip(up: true, end: layout.stemEnd?.position ?? 4, geometry: g))
        }
        if event.staff == 0 { top -= CGFloat(engraver.fingers[.init(staff: 0, tick: event.start)]?.count ?? 0) * ScoreEngraver.fingerHeight * s }
        NotationDrawing.draw(ornament, at: CGPoint(x: place.x, y: top - 1.1 * s), s: s, in: &context)
    }

    /// Clear of the notes, their stems and beams.
    private func drawFingers(_ places: [Int: Place], tips: [Int: CGFloat], in context: inout GraphicsContext) {
        guard !engraver.fingers.isEmpty else { return }
        for (at, together) in Dictionary(grouping: places.keys.filter { !score.events[$0].isRest }, by: {
            ScoreEngraver.FingerPlace(staff: score.events[$0].staff, tick: score.events[$0].start)
        }) {
            guard let fingers = engraver.fingers[at], let place = places[together[0]] else { continue }
            let isBelow = at.staff > 0, geometry = place.geometry
            var edge = isBelow ? geometry.bottomLineY : geometry.topLineY
            for index in together {
                guard let heads = Optional(engraver.layouts[index].heads.map(\.position)), let low = heads.min(), let high = heads.max() else { continue }
                let up = engraver.stems[index] == .up
                let stem = score.events[index].symbol.value == .whole ? nil
                    : tips[index] ?? NotationDrawing.stemTip(up: up, end: engraver.layouts[index].stemEnd?.position ?? 4, geometry: geometry)
                if isBelow {
                    edge = max(edge, geometry.y(forPosition: low) + 0.5 * s, up ? edge : stem ?? edge)
                } else {
                    edge = min(edge, geometry.y(forPosition: high) - 0.5 * s, up ? stem ?? edge : edge)
                }
            }
            // The highest note's number on top, on either side of the staff.
            let height = ScoreEngraver.fingerHeight * s
            for (row, finger) in (isBelow ? fingers.reversed() : fingers).enumerated() {
                let y = edge + (isBelow ? 1 : -1) * (0.65 * s + CGFloat(row) * height)
                context.draw(Text(verbatim: "\(finger)").font(.system(size: 1.25 * s, weight: .medium, design: .rounded)).foregroundStyle(.secondary),
                             at: CGPoint(x: place.x, y: y))
            }
        }
    }

    /// Under the staff, clear of low notes and stems.
    private func drawSymbol(_ name: String, event: Int, place: Place, in context: inout GraphicsContext) {
        var mark = context.resolve(Image(systemName: name))
        mark.shading = .color(color(event))
        let height = 1.1 * s, width = height * mark.size.width / max(1, mark.size.height)
        let lowest = min(engraver.layouts[event].heads.first?.position ?? 0, engraver.stems[event] == .down && score.events[event].symbol.value != .whole ? -3 : 0)
        // The lower staff's fingers are there already.
        let at = ScoreEngraver.FingerPlace(staff: score.events[event].staff, tick: score.events[event].start)
        let numbers = at.staff > 0 ? CGFloat(engraver.fingers[at]?.count ?? 0) * ScoreEngraver.fingerHeight : 0
        let y = place.geometry.y(forPosition: min(-4, lowest - 3)) + numbers * s
        context.draw(mark, in: CGRect(x: place.x - width / 2, y: y - height / 2, width: width, height: height))
    }

    /// Slants a little with the melody, and stays far enough from every note.
    private func drawBeams(_ group: Score.BeamGroup, places: [Int: Place], tips: inout [Int: CGFloat], in context: inout GraphicsContext) {
        let placed = group.events.compactMap { places[$0] }
        guard placed.count == group.events.count, let first = placed.first, let last = placed.last else { return }
        let up = engraver.stems[group.events[0]] == .up
        let sign: CGFloat = up ? -1 : 1
        let stemWidth = max(1, 0.11 * s)
        let xs = placed.map { $0.x + (up ? 1 : -1) * NotationDrawing.stemOffset * s }
        let ends = group.events.map { first.geometry.y(forPosition: engraver.layouts[$0].stemEnd?.position ?? 4) }
        let rise = min(max(ends[ends.count - 1] - ends[0], -s), s)
        let slope = last.x > first.x ? rise / (last.x - first.x) : 0
        // Through the first stem's natural end, then moved out until every stem is long enough.
        let shortest: CGFloat = (group.beams.contains { $0.level > 1 } ? 3.3 : 2.8) * s
        var base = ends[0] + sign * 3.5 * s
        for (x, end) in zip(xs, ends) {
            let tip = base + slope * (x - xs[0])
            let short = shortest - sign * (tip - end)
            if short > 0 { base += sign * short }
        }
        // Reach the middle line from far outside the staff, as single stems do.
        let middle = first.geometry.y(forPosition: 4)
        base = up ? min(base, middle + s / 2) : max(base, middle - s / 2)
        func beamY(_ x: CGFloat) -> CGFloat { base + slope * (x - xs[0]) }
        for (event, x) in zip(group.events, xs) { tips[event] = beamY(x) }

        let colors = Set(group.events.map { color($0) })
        let ink = GraphicsContext.Shading.color(colors.count == 1 ? colors.first! : .primary)
        for beam in group.beams {
            let offset = -sign * CGFloat(beam.level - 1) * 0.8 * s
            var from = xs[beam.first] - stemWidth / 2, to = xs[beam.last] + stemWidth / 2
            if let right = beam.stubPointsRight { if right { to = from + 1.1 * s } else { from = to - 1.1 * s } }
            let thickness = -sign * 0.5 * s
            context.fill(Path { path in
                path.move(to: CGPoint(x: from, y: beamY(from) + offset))
                path.addLine(to: CGPoint(x: to, y: beamY(to) + offset))
                path.addLine(to: CGPoint(x: to, y: beamY(to) + offset + thickness))
                path.addLine(to: CGPoint(x: from, y: beamY(from) + offset + thickness))
                path.closeSubpath()
            }, with: ink)
        }
    }

    /// A 3 on the beam's side, with a bracket when there's no beam to hold the notes together.
    private func drawTriplet(_ group: [Int], places: [Int: Place], tips: [Int: CGFloat], in context: inout GraphicsContext) {
        let placed = group.compactMap { places[$0] }
        guard placed.count == group.count, let first = placed.first, let last = placed.last, first.system == last.system else { return }
        let stems = group.filter { !score.events[$0].isRest }.map { engraver.stems[$0] }
        let up = stems.count { $0 == .up } * 2 >= stems.count
        let g = first.geometry
        // Clear of the stems' ends, and of the staff.
        let ends = group.filter { !score.events[$0].isRest }.map { index -> CGFloat in
            if let tip = tips[index], (engraver.stems[index] == .up) == up { return tip }
            let positions = engraver.layouts[index].heads.map(\.position)
            return up ? g.y(forPosition: (positions.max() ?? 4) + 7) : g.y(forPosition: (positions.min() ?? 4) - 7)
        }
        let y = up ? min(ends.min() ?? g.topLineY, g.topLineY) - 1.1 * s : max(ends.max() ?? g.bottomLineY, g.bottomLineY) + 1.1 * s
        let x = (first.x + last.x) / 2
        context.draw(Text(verbatim: "3").font(.system(size: 1.5 * s, weight: .semibold, design: .serif).italic()).foregroundStyle(.primary),
                     at: CGPoint(x: x, y: y))
        guard !group.allSatisfy({ tips[$0] != nil }) else { return }
        let hook = (up ? 0.6 : -0.6) * s
        context.stroke(Path { path in
            path.move(to: CGPoint(x: first.x - 0.7 * s, y: y + hook))
            path.addLine(to: CGPoint(x: first.x - 0.7 * s, y: y))
            path.addLine(to: CGPoint(x: x - 0.8 * s, y: y))
            path.move(to: CGPoint(x: x + 0.8 * s, y: y))
            path.addLine(to: CGPoint(x: last.x + 0.7 * s, y: y))
            path.addLine(to: CGPoint(x: last.x + 0.7 * s, y: y + hook))
        }, with: .color(.primary), lineWidth: max(1, 0.11 * s))
    }

    private func tieEnd(from index: Int, pitch: SpelledPitch) -> Int? {
        let event = score.events[index], end = event.start + score.length(of: event)
        for next in score.events.indices[(index + 1)...] {
            if score.events[next].start > end { return nil }
            if score.events[next].start == end, score.events[next].staff == event.staff, score.events[next].notes.contains(where: { $0.pitch == pitch }) {
                return next
            }
        }
        return nil
    }

    /// Over a line break it runs out of one line and into the next.
    private func drawTie(from index: Int, note: Int, places: [Int: Place], in context: inout GraphicsContext) {
        guard let from = places[index] else { return }
        let to = tieEnd(from: index, pitch: score.events[index].notes[note].pitch).flatMap { places[$0] }
        if let to, to.system == from.system {
            drawTieCurve(event: index, note: note, from: from.x + 0.5 * s, to: to.x - 0.5 * s, geometry: from.geometry, in: &context)
        } else {
            drawTieCurve(event: index, note: note, from: from.x + 0.5 * s, to: from.x + 2.6 * s, geometry: from.geometry, in: &context)
            if let to { drawTieCurve(event: index, note: note, from: to.x - 2.6 * s, to: to.x - 0.5 * s, geometry: to.geometry, in: &context) }
        }
    }

    /// A curve on the side away from the stem.
    private func drawTieCurve(event index: Int, note: Int, from x1: CGFloat, to x2: CGFloat, geometry: StaffGeometry, in context: inout GraphicsContext) {
        let event = score.events[index]
        let direction: CGFloat = engraver.stems[index] == .up ? 1 : -1
        let y = geometry.y(forPosition: score.clefs[event.staff].staffPosition(of: event.notes[note].pitch)) + direction * 0.7 * s
        let bow = direction * min(1.1, 0.35 + (x2 - x1) / s * 0.08) * s
        context.fill(Path { path in
            path.move(to: CGPoint(x: x1, y: y))
            path.addQuadCurve(to: CGPoint(x: x2, y: y), control: CGPoint(x: (x1 + x2) / 2, y: y + bow * 1.6))
            path.addQuadCurve(to: CGPoint(x: x1, y: y), control: CGPoint(x: (x1 + x2) / 2, y: y + bow * 1.6 - direction * 0.4 * s))
        }, with: .color(color(index, note)))
    }
}
