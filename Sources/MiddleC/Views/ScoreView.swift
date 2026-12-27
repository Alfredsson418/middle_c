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
            let engraver = ScoreEngraver(score: score)
            let s = spacing ?? engraver.bestSpacing(in: size)
            ScoreRenderer(engraver: engraver, colors: colors, cursor: cursor, symbols: symbols, s: s).draw(in: &context, size: size)
        }
        .accessibilityElement()
        .accessibilityLabel(description)
    }

    private var description: String {
        let staff = score.clefs.count == 1 ? "\(score.clefs[0].title) staff" : "Grand staff"
        let key = score.key == .none ? "" : ", key signature \(score.key.name.lowercased())"
        return "\(staff)\(key), \(score.beatsPerBar) 4, \(score.barCount) \(score.barCount == 1 ? "bar" : "bars")"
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
    let stems: [StemDirection]
    let beams: [Score.BeamGroup]
    /// Columns per bar: one for every moment something starts.
    let bars: [[Column]]

    static let gap: CGFloat = 1
    static let barPadding: CGFloat = 1.3
    static let timeSignatureWidth: CGFloat = 2.4
    static let trail: CGFloat = 0.8

    init(score: Score) {
        self.score = score
        let stems = score.stems()
        let beams = score.beamGroups
        let beamed = Set(beams.flatMap(\.events))
        layouts = zip(score.events, stems).map { event, stem in
            ChordLayout(signs: event.notes.map { (score.clefs[event.staff].staffPosition(of: $0.pitch), $0.sign) }, stem: stem)
        }
        self.stems = stems
        self.beams = beams

        var columns: [[Int: Column]] = Array(repeating: [:], count: score.barCount)
        for (index, event) in score.events.enumerated() where !event.isBarRest && score.bar(of: event) < score.barCount {
            var column = columns[score.bar(of: event)][event.start] ?? Column(tick: event.start)
            var ink = event.isRest ? NotationDrawing.Extent(left: 0.7, right: 0.7) : NotationDrawing.extents(of: layouts[index])
            if event.symbol.isDotted { ink.right += 0.8 }
            if !event.isRest, !beamed.contains(index), event.symbol.value.flagCount > 0, stems[index] == .up { ink.right += 0.9 }
            column.left = max(column.left, ink.left)
            column.right = max(column.right, ink.right)
            columns[score.bar(of: event)][event.start] = column
        }
        bars = columns.enumerated().map { bar, byTick in
            var row = byTick.values.sorted { $0.tick < $1.tick }
            // A bar of rest in every staff still needs room.
            if row.isEmpty { row = [Column(tick: bar * score.ticksPerBar, left: 0, right: 0)] }
            for index in row.indices {
                let isLast = index == row.count - 1
                let end = isLast ? (bar + 1) * score.ticksPerBar : row[index + 1].tick
                let sixteenths = CGFloat(end - row[index].tick) / CGFloat(Score.ticksPerQuarter) * 4
                // Longer notes get more room, but not in proportion, as in print.
                row[index].width = max(1.75 * sixteenths.squareRoot(), row[index].right + Self.gap + (isLast ? 0 : row[index + 1].left))
            }
            return row
        }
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

    /// From the top of one line of music to the next.
    var systemHeight: CGFloat { score.clefs.count == 1 ? 12 : 13 + StaffGap.grand }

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

    private func drawSystem(_ bars: Range<Int>, index system: Int, isLast: Bool, left outerLeft: CGFloat, width: CGFloat, top: CGFloat,
                            places: inout [Int: Place], in context: inout GraphicsContext) {
        let isGrand = score.clefs.count > 1
        let left = outerLeft + (isGrand ? 1.6 * s : 0)
        let needed = engraver.width(of: bars)
        // The last line only fills up when it's nearly full anyway.
        let isShort = isLast && system > 0 && needed * s < 0.7 * width
        let right = isShort ? outerLeft + needed * 1.15 * s : outerLeft + width
        let staves = score.clefs.indices.map { staff in
            StaffGeometry(spacing: s, bottomLineY: top + (4 + 4 + CGFloat(staff) * (4 + ScoreEngraver.StaffGap.grand)) * s)
        }
        let ink = GraphicsContext.Shading.color(.primary)

        let lead = engraver.leadIn(isFirst: bars.lowerBound == 0)
        let columnWidth = bars.reduce(0) { $0 + engraver.bars[$1].reduce(0) { $0 + $1.width } }
        let fixed = needed - columnWidth - (isGrand ? 1.6 : 0)
        let stretch = max(1, ((right - left) / s - fixed) / columnWidth)

        // Columns first: the cursor goes under everything.
        var xs: [Int: CGFloat] = [:]
        var lines: [CGFloat] = []
        var middles: [Int: CGFloat] = [:]
        var x = left + lead * s
        for bar in bars {
            let start = x
            x += (ScoreEngraver.barPadding + (engraver.bars[bar].first?.left ?? 0)) * s
            for column in engraver.bars[bar] {
                xs[column.tick] = x
                if column.tick == cursor { drawCursor(at: x, column: column, staves: staves, in: &context) }
                x += column.width * stretch * s
            }
            if bar == bars.upperBound - 1 { x = right }
            lines.append(x)
            middles[bar] = (start + x) / 2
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
                for (text, position) in [("\(score.beatsPerBar)", 6), ("4", 2)] {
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

        for (index, event) in score.events.enumerated() where bars.contains(score.bar(of: event)) {
            guard let x = event.isBarRest ? middles[score.bar(of: event)] : xs[event.start] else { continue }
            places[index] = Place(x: x, system: system, geometry: staves[event.staff])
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
        for (index, event) in score.events.enumerated() {
            guard let place = places[index] else { continue }
            if event.isRest {
                let value = event.isBarRest ? .whole : event.symbol.value
                let y = place.geometry.y(forPosition: value == .whole ? 6 : 4)
                context.fill(RhythmGlyph.rest(value, s: s).offsetBy(dx: place.x, dy: y), with: .color(.primary))
                if event.symbol.isDotted, !event.isBarRest {
                    context.fill(Path(ellipseIn: CGRect(x: place.x + s, y: place.geometry.y(forPosition: 5) - 0.21 * s,
                                                        width: 0.42 * s, height: 0.42 * s)), with: .color(.primary))
                }
                continue
            }
            NotationDrawing.drawChord(engraver.layouts[index], geometry: place.geometry, x: place.x, color: color(index),
                                      noteColor: { color(index, $0) }, symbol: event.symbol, stemTip: tips[index], in: &context)
            for (note, written) in event.notes.enumerated() where written.isTiedToNext {
                drawTie(from: index, note: note, places: places, in: &context)
            }
            if let symbol = symbols[index] { drawSymbol(symbol, event: index, place: place, in: &context) }
        }
    }

    /// Under the staff, clear of low notes and stems.
    private func drawSymbol(_ name: String, event: Int, place: Place, in context: inout GraphicsContext) {
        var mark = context.resolve(Image(systemName: name))
        mark.shading = .color(color(event))
        let height = 1.1 * s, width = height * mark.size.width / max(1, mark.size.height)
        let lowest = min(engraver.layouts[event].heads.first?.position ?? 0, engraver.stems[event] == .down ? -3 : 0)
        let y = place.geometry.y(forPosition: min(-4, lowest - 3))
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

    /// A curve on the side away from the stem. Over a line break it runs out of one line and into the next.
    private func drawTie(from index: Int, note: Int, places: [Int: Place], in context: inout GraphicsContext) {
        let event = score.events[index], pitch = event.notes[note].pitch
        guard let from = places[index] else { return }
        let next = score.events.indices.first {
            $0 > index && score.events[$0].staff == event.staff && score.events[$0].start >= event.start + score.length(of: event)
                && score.events[$0].notes.contains { $0.pitch == pitch }
        }
        let below = engraver.stems[index] == .up
        let direction: CGFloat = below ? 1 : -1
        let position = score.clefs[event.staff].staffPosition(of: pitch)
        func curve(_ x1: CGFloat, _ x2: CGFloat, _ geometry: StaffGeometry) {
            let y = geometry.y(forPosition: position) + direction * 0.7 * s
            let bow = direction * min(1.1, 0.35 + (x2 - x1) / s * 0.08) * s
            context.fill(Path { path in
                path.move(to: CGPoint(x: x1, y: y))
                path.addQuadCurve(to: CGPoint(x: x2, y: y), control: CGPoint(x: (x1 + x2) / 2, y: y + bow * 1.6))
                path.addQuadCurve(to: CGPoint(x: x1, y: y), control: CGPoint(x: (x1 + x2) / 2, y: y + bow * 1.6 - direction * 0.4 * s))
            }, with: .color(color(index, note)))
        }
        let to = next.flatMap { places[$0] }
        if let to, to.system == from.system {
            curve(from.x + 0.5 * s, to.x - 0.5 * s, from.geometry)
        } else {
            curve(from.x + 0.5 * s, from.x + 2.6 * s, from.geometry)
            if let to { curve(to.x - 2.6 * s, to.x - 0.5 * s, to.geometry) }
        }
    }
}
