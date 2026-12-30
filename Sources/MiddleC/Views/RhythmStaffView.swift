import MiddleCCore
import SwiftUI

/// A rhythm on a one-line staff: percussion clef, time signature, notes, rests, beams and bar lines, two bars to a line.
/// After (or while) playing, each note is coloured by how it went, with an arrow or cross below so it doesn't take
/// colour vision to read.
struct RhythmStaffView: View {
    let pattern: RhythmPattern
    /// One per note, from `RhythmJudge`. Empty before playing.
    var results: [RhythmJudge.Result] = []
    var labels: RhythmIllustration.Labels = .none

    static func lineCount(_ pattern: RhythmPattern) -> Int { (pattern.bars.count + RhythmRenderer.barsPerLine - 1) / RhythmRenderer.barsPerLine }
    static func line(ofBar bar: Int) -> Int { bar / RhythmRenderer.barsPerLine }

    var body: some View {
        Canvas { context, size in
            RhythmRenderer(pattern: pattern, results: results, labels: labels).draw(in: &context, size: size)
        }
        .accessibilityElement()
        .accessibilityLabel("Rhythm in \(pattern.timeSignature.top) \(pattern.timeSignature.bottom)" + (pattern.feel.isSwung ? ", \(pattern.feel.title)" : ""))
        .accessibilityValue(pattern.bars.enumerated().map { index, figures in
            "Bar \(index + 1): " + figures.map { $0.title.lowercased() }.joined(separator: "; ")
        }.joined(separator: ". "))
    }

    nonisolated static func color(_ result: RhythmJudge.Result?) -> Color {
        switch result {
        case .hit(let hit): hit.timing == .onTime ? .green : .orange
        case .missed: .red
        case .pending, nil: .primary
        }
    }

    nonisolated static func symbol(_ result: RhythmJudge.Result?) -> String? {
        switch result {
        case .hit(let hit):
            switch hit.timing {
            case .early: "arrow.left"
            case .late: "arrow.right"
            case .onTime: nil
            }
        case .missed: "xmark"
        case .pending, nil: nil
        }
    }
}

/// Sizes are in spaces (`s`), as on a five-line staff, so notes look the same in both.
private struct RhythmRenderer {
    let pattern: RhythmPattern
    let results: [RhythmJudge.Result]
    let labels: RhythmIllustration.Labels

    static let barsPerLine = 2
    /// Room for one line of music: stems above, timing marks below.
    private static let lineHeight: CGFloat = 8.5
    /// Above the first line, for how it's swung.
    private static let signHeight: CGFloat = 1.9
    private static let maxSpacing: CGFloat = 17
    private static let stemLength: CGFloat = 3.5
    private static let beamThickness: CGFloat = 0.5
    private static let beamStep: CGFloat = 0.8
    /// From a bar line to the middle of the first note.
    private static let barPadding: CGFloat = 1.6
    /// Kept free before the bar line at the end of a line.
    private static let trail: CGFloat = 1
    private static let clefWidth: CGFloat = 2.2
    private static let timeSignatureWidth: CGFloat = 2.4

    /// Longer notes get more room, but not in proportion, as in printed music.
    static func width(of symbol: RhythmSymbol) -> CGFloat { 1.75 * CGFloat(symbol.length).squareRoot() }

    /// In compound time there's a count under every eighth, also through long notes.
    private func width(_ symbol: RhythmSymbol) -> CGFloat {
        pattern.isCompound && labels == .counting ? max(Self.width(of: symbol), 0.85 * CGFloat(symbol.length)) : Self.width(of: symbol)
    }

    /// 12 needs more room than one figure.
    private var timeSignatureWidth: CGFloat { pattern.timeSignature.top > 9 ? Self.timeSignatureWidth + 1.4 : Self.timeSignatureWidth }

    private func leadIn(line: Int) -> CGFloat { 0.6 + Self.clefWidth + (line == 0 ? timeSignatureWidth : 0) }

    func draw(in context: inout GraphicsContext, size: CGSize) {
        let lines = stride(from: 0, to: pattern.bars.count, by: Self.barsPerLine).map {
            $0..<min($0 + Self.barsPerLine, pattern.bars.count)
        }
        func needed(_ line: Int) -> CGFloat {
            pattern.placed.filter { lines[line].contains($0.bar) }.flatMap(\.figure.symbols)
                .reduce(leadIn(line: line) + CGFloat(lines[line].count) * Self.barPadding + Self.trail) { $0 + width($1) }
        }
        let widest = lines.indices.map(needed).max() ?? 1
        let sign = pattern.feel.isSwung ? Self.signHeight : 0
        let s = max(2, min(size.height / (Self.lineHeight * CGFloat(lines.count) + sign), size.width / (widest + 1), Self.maxSpacing))
        let left = 0.5 * s, right = size.width - 0.5 * s
        let top = (size.height - (Self.lineHeight * CGFloat(lines.count) + sign) * s) / 2 + sign * s
        if pattern.feel.isSwung { drawFeel(x: left + 0.7 * s, y: top + 0.35 * s, s: s, in: &context) }

        for (line, bars) in lines.enumerated() {
            let y = top + (CGFloat(line) + 0.6) * Self.lineHeight * s
            // Spare room is shared out in proportion to the notes' own widths.
            let fixed = leadIn(line: line) + CGFloat(bars.count) * Self.barPadding + Self.trail
            let stretch = max(1, ((right - left) / s - fixed) / (needed(line) - fixed))
            drawLine(bars: bars, isFirst: line == 0, isLast: line == lines.count - 1, left: left, right: right, y: y, s: s,
                     stretch: stretch, leadIn: leadIn(line: line), in: &context)
        }
    }

    /// "Swing", and for the full amount the sign for it: two eighths are played as a triplet's long and short note.
    /// `y` is the foot of the letters.
    private func drawFeel(x: CGFloat, y: CGFloat, s: CGFloat, in context: inout GraphicsContext) {
        let words = context.resolve(Text(verbatim: pattern.feel.title).font(.system(size: 1.5 * s, weight: .bold, design: .serif)).foregroundStyle(.primary))
        let size = words.measure(in: CGSize(width: 100 * s, height: 10 * s))
        context.draw(words, at: CGPoint(x: x, y: y - 0.55 * s), anchor: .leading)
        guard pattern.feel == .swing else { return }

        let k = 0.55 * s, ink = GraphicsContext.Shading.color(.primary), tip = y - 2.7 * k, line = max(1, 0.12 * k)
        let start = x + size.width + 2 * k
        func note(_ offset: CGFloat) -> CGFloat {
            var head = context
            head.translateBy(x: start + offset * k, y: y)
            head.rotate(by: NotationDrawing.headTilt)
            head.fill(Path(ellipseIn: NotationDrawing.headRect(k)), with: ink)
            let stem = start + (offset + NotationDrawing.stemOffset) * k
            context.stroke(Path { $0.move(to: CGPoint(x: stem, y: y - 0.15 * k)); $0.addLine(to: CGPoint(x: stem, y: tip)) }, with: ink, lineWidth: line)
            return stem
        }
        let first = note(0), second = note(2.2)
        context.fill(Path(CGRect(x: first - line / 2, y: tip, width: second - first + line, height: 0.5 * k)), with: ink)
        context.draw(Text(verbatim: "=").font(.system(size: 2.4 * k)).foregroundStyle(.primary), at: CGPoint(x: start + 4.9 * k, y: y - 1.1 * k))
        let long = note(7.2), short = note(9.4)
        context.fill(RhythmGlyph.flag(s: 0.8 * k).offsetBy(dx: short - line / 2, dy: tip), with: ink)
        // The bracket of a triplet, open where the 3 stands.
        let bracket = tip - 0.7 * k, middle = (long + short) / 2, end = short + 0.9 * k
        context.stroke(Path {
            $0.move(to: CGPoint(x: long - 1.2 * k, y: bracket + 0.5 * k)); $0.addLine(to: CGPoint(x: long - 1.2 * k, y: bracket)); $0.addLine(to: CGPoint(x: middle - 0.75 * k, y: bracket))
            $0.move(to: CGPoint(x: middle + 0.75 * k, y: bracket)); $0.addLine(to: CGPoint(x: end, y: bracket)); $0.addLine(to: CGPoint(x: end, y: bracket + 0.5 * k))
        }, with: ink, lineWidth: line)
        context.draw(Text(verbatim: "3").font(.system(size: 1.7 * k, weight: .semibold, design: .serif)).foregroundStyle(.primary), at: CGPoint(x: middle, y: bracket))
    }

    private func drawLine(bars: Range<Int>, isFirst: Bool, isLast: Bool, left: CGFloat, right: CGFloat, y: CGFloat,
                          s: CGFloat, stretch: CGFloat, leadIn: CGFloat, in context: inout GraphicsContext) {
        let ink = GraphicsContext.Shading.color(.primary)
        context.stroke(Path { $0.move(to: CGPoint(x: left, y: y)); $0.addLine(to: CGPoint(x: right, y: y)) },
                       with: ink, lineWidth: max(1, 0.09 * s))
        // Percussion clef: two upright bars.
        for offset in [0.7, 1.4] {
            context.fill(Path(CGRect(x: left + offset * s, y: y - s, width: 0.4 * s, height: 2 * s)), with: ink)
        }
        if isFirst {
            let x = left + (Self.clefWidth + timeSignatureWidth / 2) * s
            let font = Font.system(size: 2.75 * s, weight: .bold, design: .serif)
            for (text, centre) in [("\(pattern.timeSignature.top)", y - 1.1 * s), ("\(pattern.timeSignature.bottom)", y + 1.1 * s)] {
                context.draw(Text(verbatim: text).font(font).foregroundStyle(.primary), at: CGPoint(x: x, y: centre))
            }
        }

        var x = left + leadIn * s
        for bar in bars {
            x += Self.barPadding * s
            for place in pattern.placed where place.bar == bar {
                var xs: [CGFloat] = []
                for symbol in place.figure.symbols {
                    xs.append(x)
                    x += width(symbol) * stretch * s
                }
                Self.draw(place.figure, results: results.isEmpty ? [] : Array(results[place.notes]), xs: xs, y: y, s: s, in: &context)
                drawLabels(for: place, xs: xs, end: x, y: y + 2.75 * s, s: s, in: &context)
            }
            // The last note's room runs up to the bar line; the next bar starts there.
            let isEnd = isLast && bar == bars.upperBound - 1
            let barX = bar == bars.upperBound - 1 ? right : x
            let thin = max(1, 0.16 * s)
            func barLine(_ x: CGFloat, width: CGFloat) {
                context.fill(Path(CGRect(x: x - width, y: y - 2 * s, width: width, height: 4 * s)), with: ink)
            }
            if isEnd {
                barLine(barX, width: 0.45 * s)
                barLine(barX - 0.8 * s, width: thin)
            } else {
                barLine(barX, width: thin)
            }
        }
    }

    /// The count, or a label per note, below everything else. Beats held or rested through are faint.
    private func drawLabels(for place: RhythmPattern.Placed, xs: [CGFloat], end: CGFloat, y: CGFloat, s: CGFloat,
                            in context: inout GraphicsContext) {
        func label(_ text: String, x: CGFloat, faint: Bool = false) {
            context.draw(Text(verbatim: text).font(.system(size: (text.hasPrefix("(") ? 1.15 : 1.45) * s, weight: faint ? .regular : .semibold, design: .rounded))
                .foregroundStyle(faint ? AnyShapeStyle(.tertiary) : AnyShapeStyle(.secondary)), at: CGPoint(x: x, y: y))
        }
        switch labels {
        case .none: break
        case .notes(let texts):
            let noteXs = zip(place.figure.symbols, xs).filter { !$0.0.isRest }.map(\.1)
            for (note, x) in zip(place.notes, noteXs) where texts.indices.contains(note) { label(texts[note], x: x) }
        case .counting:
            var tick = place.startBeat * pattern.ticksPerBeat
            for (index, symbol) in place.figure.symbols.enumerated() {
                let x = xs[index], width = (index + 1 < xs.count ? xs[index + 1] : end) - x
                label(pattern.count(atTick: tick), x: x, faint: symbol.isRest)
                for held in (tick + 1)..<(tick + symbol.ticks) where held.isMultiple(of: pattern.ticksPerCount) {
                    let offset = width * CGFloat(held - tick) / CGFloat(symbol.ticks)
                    // Left out where it would run into the next count.
                    let next = index + 1 < xs.count ? pattern.count(atTick: tick + symbol.ticks) : "1"
                    guard width - offset > (1.1 + 0.3 * CGFloat(next.count)) * s else { continue }
                    label("(\(pattern.count(atTick: held)))", x: x + offset, faint: true)
                }
                tick += symbol.ticks
            }
        }
    }

    /// `results` has one per note of the figure, or is empty.
    static func draw(_ figure: RhythmFigure, results: [RhythmJudge.Result], xs: [CGFloat], y: CGFloat, s: CGFloat,
                     in context: inout GraphicsContext) {
        let symbols = figure.symbols
        let beams = figure.beams
        let stemTop = y - Self.stemLength * s
        let stemWidth = max(1, 0.12 * s)
        func stemX(_ index: Int) -> CGFloat { xs[index] + NotationDrawing.stemOffset * s }

        var note = 0
        for (index, symbol) in symbols.enumerated() {
            let x = xs[index]
            if symbol.isRest {
                context.fill(RhythmGlyph.rest(symbol.value, s: s).offsetBy(dx: x, dy: y), with: .color(.primary))
                if symbol.isDotted {
                    context.fill(Path(ellipseIn: CGRect(x: x + 0.95 * s, y: y - 0.75 * s, width: 0.42 * s, height: 0.42 * s)), with: .color(.primary))
                }
                continue
            }
            let result = results.indices.contains(note) ? results[note] : nil
            note += 1
            let color = GraphicsContext.Shading.color(RhythmStaffView.color(result))
            var head = context
            head.translateBy(x: x, y: y)
            // The line shows through a hollow head, as in print.
            if symbol.value == .whole {
                head.fill(RhythmGlyph.wholeHead(s: s), with: color, style: FillStyle(eoFill: true))
            } else {
                head.rotate(by: NotationDrawing.headTilt)
                head.fill(symbol.value == .half ? RhythmGlyph.halfHead(s: s) : Path(ellipseIn: NotationDrawing.headRect(s)),
                          with: color, style: FillStyle(eoFill: true))
            }
            if symbol.value != .whole {
                context.stroke(Path { $0.move(to: CGPoint(x: stemX(index), y: y - 0.15 * s))
                                      $0.addLine(to: CGPoint(x: stemX(index), y: stemTop)) },
                               with: color, lineWidth: stemWidth)
            }
            if symbol.isDotted {
                context.fill(Path(ellipseIn: CGRect(x: x + 1.05 * s, y: y - 0.75 * s, width: 0.42 * s, height: 0.42 * s)), with: color)
            }
            if beams.isEmpty {
                for flag in 0..<symbol.value.flagCount {
                    context.fill(RhythmGlyph.flag(s: s).offsetBy(dx: stemX(index) - stemWidth / 2, dy: stemTop + CGFloat(flag) * 0.85 * s),
                                 with: color)
                }
            }
            if let symbolName = RhythmStaffView.symbol(result) {
                var mark = context.resolve(Image(systemName: symbolName))
                mark.shading = color
                let height = 1.1 * s, width = height * mark.size.width / max(1, mark.size.height)
                context.draw(mark, in: CGRect(x: x - width / 2, y: y + 1.5 * s - height / 2, width: width, height: height))
            }
        }

        if symbols.contains(where: \.isTriplet) {
            let from = stemX(0), to = stemX(symbols.count - 1), middle = (from + to) / 2, height = stemTop - 0.95 * s
            context.draw(Text(verbatim: "3").font(.system(size: 1.5 * s, weight: .semibold, design: .serif).italic()).foregroundStyle(.primary),
                         at: CGPoint(x: middle, y: height))
            // Without a beam a bracket says which notes belong together.
            if beams.isEmpty {
                let start = from - 1.2 * s, end = to + 0.5 * s, foot = height + 0.55 * s
                context.stroke(Path {
                    $0.move(to: CGPoint(x: start, y: foot)); $0.addLine(to: CGPoint(x: start, y: height)); $0.addLine(to: CGPoint(x: middle - 0.8 * s, y: height))
                    $0.move(to: CGPoint(x: middle + 0.8 * s, y: height)); $0.addLine(to: CGPoint(x: end, y: height)); $0.addLine(to: CGPoint(x: end, y: foot))
                }, with: .color(.primary), lineWidth: stemWidth)
            }
        }
        for beam in beams {
            let top = stemTop + CGFloat(beam.level - 1) * Self.beamStep * s
            var from = stemX(beam.first) - stemWidth / 2, to = stemX(beam.last) + stemWidth / 2
            if let pointsRight = beam.stubPointsRight {
                if pointsRight { to = from + 1.1 * s } else { from = to - 1.1 * s }
            }
            context.fill(Path(CGRect(x: from, y: top, width: to - from, height: Self.beamThickness * s)), with: .color(.primary))
        }
    }
}

/// One figure on its own, without a staff: for statistics.
struct RhythmFigureView: View {
    let figure: RhythmFigure

    var body: some View {
        Canvas { context, size in
            let symbols = figure.symbols
            // Close together, like a word: long notes don't need their room here.
            let widths = symbols.map { min(RhythmRenderer.width(of: $0), 3) }
            let s = min(size.height / 5.2, size.width / (widths.reduce(0, +) + 1))
            let ink = widths.dropLast().reduce(0, +) * s
            var x = (size.width - ink) / 2 - 0.2 * s
            let xs = widths.map { width in defer { x += width * s }; return x }
            RhythmRenderer.draw(figure, results: [], xs: xs, y: size.height / 2 + (figure.noteCount == 0 ? 0 : 1.6 * s), s: s, in: &context)
        }
        .accessibilityHidden(true)
    }
}

/// Shapes for rhythm that no font on the Mac has (Apple Symbols has clefs and accidentals, but no rests or flags). Each is
/// drawn around the origin: the staff line's height for heads and rests, the stem's tip for flags.
enum RhythmGlyph {
    static func halfHead(s: CGFloat) -> Path {
        var path = Path(ellipseIn: NotationDrawing.headRect(s))
        path.addEllipse(in: CGRect(x: -0.5 * s, y: -0.23 * s, width: 1.0 * s, height: 0.46 * s))
        return path
    }

    static func wholeHead(s: CGFloat) -> Path {
        var path = Path(ellipseIn: CGRect(x: -0.85 * s, y: -0.5 * s, width: 1.7 * s, height: s))
        path.addPath(Path(ellipseIn: CGRect(x: -0.27 * s, y: -0.42 * s, width: 0.54 * s, height: 0.84 * s)),
                     transform: CGAffineTransform(rotationAngle: -0.45))
        return path
    }

    /// A single curved flag, hanging down to the right of an upward stem.
    static func flag(s: CGFloat) -> Path {
        Path { p in
            p.move(to: CGPoint(x: 0, y: 0))
            p.addCurve(to: CGPoint(x: 0.95, y: 2.55), control1: CGPoint(x: 0.1, y: 0.95), control2: CGPoint(x: 1.55, y: 1.2))
            p.addCurve(to: CGPoint(x: 0, y: 0.95), control1: CGPoint(x: 1.2, y: 1.6), control2: CGPoint(x: 0.55, y: 1.1))
            p.closeSubpath()
        }.applying(CGAffineTransform(scaleX: s, y: s))
    }

    static func rest(_ value: RhythmSymbol.Value, s: CGFloat) -> Path {
        let path = switch value {
        case .whole: Path(CGRect(x: -0.65, y: 0, width: 1.3, height: 0.5))
        case .half: Path(CGRect(x: -0.65, y: -0.5, width: 1.3, height: 0.5))
        case .quarter: quarterRest
        case .eighth: hookedRest(hooks: 1)
        case .sixteenth: hookedRest(hooks: 2)
        }
        return path.applying(CGAffineTransform(scaleX: s, y: s))
    }

    private static let quarterRest = Path { p in
        p.move(to: CGPoint(x: -0.28, y: -1.5))
        p.addCurve(to: CGPoint(x: 0.48, y: -0.5), control1: CGPoint(x: -0.05, y: -1.2), control2: CGPoint(x: 0.3, y: -0.8))
        p.addCurve(to: CGPoint(x: 0.52, y: 0.78), control1: CGPoint(x: -0.05, y: 0.0), control2: CGPoint(x: 0.05, y: 0.25))
        p.addCurve(to: CGPoint(x: 0.12, y: 1.5), control1: CGPoint(x: -0.1, y: 0.5), control2: CGPoint(x: -0.35, y: 0.95))
        p.addCurve(to: CGPoint(x: 0.0, y: 0.42), control1: CGPoint(x: -0.85, y: 0.95), control2: CGPoint(x: -0.7, y: 0.2))
        p.addCurve(to: CGPoint(x: -0.48, y: -0.32), control1: CGPoint(x: -0.12, y: 0.2), control2: CGPoint(x: -0.3, y: -0.08))
        p.addCurve(to: CGPoint(x: -0.28, y: -1.5), control1: CGPoint(x: 0.05, y: -0.8), control2: CGPoint(x: 0.05, y: -1.0))
        p.closeSubpath()
    }

    /// Eighth and sixteenth rests: a slanted stem with a dot and hook for each flag.
    private static func hookedRest(hooks: Int) -> Path {
        let topY: CGFloat = -0.85, bottomY: CGFloat = hooks == 1 ? 1.0 : 1.7
        let topX: CGFloat = 0.5, slant: CGFloat = 0.3
        func stemX(_ y: CGFloat) -> CGFloat { topX - (y - topY) * slant }
        var path = Path()
        path.move(to: CGPoint(x: topX, y: topY))
        path.addLine(to: CGPoint(x: stemX(bottomY), y: bottomY))
        path = path.strokedPath(StrokeStyle(lineWidth: 0.17, lineCap: .round))
        for hook in 0..<hooks {
            let y = topY + CGFloat(hook), x = stemX(y)
            path.addEllipse(in: CGRect(x: x - 1.02, y: y - 0.02, width: 0.5, height: 0.5))
            var curve = Path()
            curve.move(to: CGPoint(x: x - 0.85, y: y + 0.4))
            curve.addQuadCurve(to: CGPoint(x: x, y: y + 0.02), control: CGPoint(x: x - 0.25, y: y + 0.55))
            path.addPath(curve.strokedPath(StrokeStyle(lineWidth: 0.15, lineCap: .round)))
        }
        return path
    }
}
