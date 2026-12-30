/// Makes up a piece that asks no more than a step does.
///
/// Each bar has a chord of the key, from the tonic and back to it. The melody mostly steps, meets the chord on the strong beats, turns
/// round after a jump and ends on the tonic. Rhythms come back, as they do in tunes. Notes that are often missed in Note
/// Identification come up more.
struct ReadingComposer {
    let step: ReadingStep
    let track: ReadingTrack
    let stats: StatsBook

    private var demand: ReadingDemand { step.demand }

    private enum Meter: CaseIterable {
        case four, three, sixEight

        var beats: Int { self == .four ? 4 : self == .three ? 3 : 6 }
        var unit: Int { self == .sixEight ? 8 : 4 }
        var ticks: Int { self == .four ? 48 : 36 }
        /// Where the strong beats are.
        var strong: Int { self == .four ? 24 : self == .three ? 36 : 18 }
        var wholeBar: RhythmSymbol { self == .four ? RhythmSymbol(.whole) : RhythmSymbol(.half, dotted: true) }
    }

    /// A bar's chord, as a degree of the key from 0, and its three notes.
    private struct Harmony {
        let root: Int
        func contains(_ degree: Int) -> Bool { [0, 2, 4].contains((degree - root + 7) % 7) }
    }

    private struct Written {
        var start: Int
        var symbol: RhythmSymbol
        var pitch: SpelledPitch?
    }

    // MARK: The piece

    /// `focus` is surely in it, and enough notes to tell how it went.
    func piece(focus: ReadingChange?, news: [ReadingChange], using rng: inout some RandomNumberGenerator) -> ReadingItem {
        var best = attempt(focus: focus, news: news, using: &rng)
        for _ in 0..<40 where !shows(focus, best) || best.timedNoteCount < 2 * demand.bars { best = attempt(focus: focus, news: news, using: &rng) }
        return best
    }

    private func attempt(focus: ReadingChange?, news: [ReadingChange], using rng: inout some RandomNumberGenerator) -> ReadingItem {
        var meters: [Meter] = [.four]
        if demand.hasThreeBeats { meters.append(.three) }
        if demand.hasSixEight { meters.append(.sixEight) }
        var meter = meters.randomElement(using: &rng)!
        switch focus {
        case .threeBeats: meter = .three
        case .sixEight: meter = .sixEight
        // Neither has a place among the groups of three.
        case .rhythm, .triplets: if meter == .sixEight { meter = .four }
        default: break
        }

        let signs = Bool.random(using: &rng) || isSigns(focus) ? demand.signs : Int.random(in: 0...demand.signs, using: &rng)
        let key = KeySignature(fifths: Bool.random(using: &rng) ? signs : -signs)!
        let harmonies = harmonies(using: &rng)

        guard track == .both else {
            let clef = track.clefs[0]
            let melody = melody(clef: clef, range: demand.range.notes(clef), key: key, meter: meter, harmonies: harmonies, rhythm: demand.rhythm,
                                focus: focus, using: &rng)
            return item(events(melody, staff: 0, clef: clef, key: key, meter: meter, harmonies: harmonies, range: demand.range.notes(clef), using: &rng),
                        key: key, meter: meter, news: news)
        }

        let isSwapped = focus == .swappedHands || (demand.swapsHands && !isAccompaniment(focus) && Int.random(in: 0..<3, using: &rng) == 0)
        var kinds = demand.accompaniments.filter { !isSwapped || $0.isHeld }
        // The newest two or three, more than the ones long known.
        kinds = kinds.enumerated().flatMap { index, kind in Array(repeating: kind, count: index >= kinds.count - 3 ? 3 : 1) }
        var kind = kinds.randomElement(using: &rng) ?? .wholeBars
        if case .accompaniment(let wanted) = focus { kind = wanted }

        let staff = isSwapped ? 1 : 0, clef = track.clefs[staff]
        // The hands keep to their own sides of middle C, so they never want the same key.
        let full = demand.range.notes(clef), middleC = SpelledPitch(.c, octave: 4), belowIt = SpelledPitch(.b, octave: 3)
        let range = isSwapped ? NoteRange(low: full.low, high: full.high.diatonicIndex > belowIt.diatonicIndex ? belowIt : full.high)
            : NoteRange(low: full.low.diatonicIndex < middleC.diatonicIndex ? middleC : full.low, high: full.high)
        let melody = melody(clef: clef, range: range, key: key, meter: meter, harmonies: harmonies, rhythm: demand.rhythm, focus: focus, using: &rng)
        let upper = events(melody, staff: staff, clef: clef, key: key, meter: meter, harmonies: harmonies, range: range, using: &rng)
        let lower = accompaniment(kind, staff: 1 - staff, key: key, meter: meter, harmonies: harmonies, using: &rng)
        return item(upper + lower, key: key, meter: meter, news: news)
    }

    private func isSigns(_ change: ReadingChange?) -> Bool { if case .signs = change { true } else { false } }
    private func isAccompaniment(_ change: ReadingChange?) -> Bool { if case .accompaniment = change { true } else { false } }

    private func item(_ events: [Score.Event], key: KeySignature, meter: Meter, news: [ReadingChange]) -> ReadingItem {
        let score = Score(clefs: track.clefs, key: key, beatsPerBar: meter.beats, beatUnit: meter.unit,
                          barLines: (0...demand.bars).map { $0 * meter.ticks }, events: Self.signed(events, key: key, barTicks: meter.ticks))
        return ReadingItem(track: track, step: step.number, score: score, news: news)
    }

    /// Whether what's new has really come up. What's decided beforehand always has.
    private func shows(_ change: ReadingChange?, _ item: ReadingItem) -> Bool {
        let events = item.score.events.filter { !$0.isRest }
        switch change {
        case .range(let range):
            guard let before = ReadingRange(rawValue: range.rawValue - 1) else { return true }
            return events.contains { event in !before.notes(track.clefs[event.staff]).contains(event.notes.last!.pitch) }
        case .leap(let leap):
            return track.clefs.indices.contains { staff in
                let line = events.filter { $0.staff == staff }.map { $0.notes.last!.pitch.diatonicIndex }
                return zip(line, line.dropFirst()).contains { abs($0 - $1) == leap }
            }
        case .rhythm(.eighths): return events.contains { $0.symbol.value == .eighth }
        case .rhythm(.offbeats): return events.contains { $0.start % 12 == 6 && $0.symbol.value != .sixteenth } && events.contains { $0.symbol.value == .quarter && ($0.symbol.isDotted || $0.start % 12 == 6) }
        case .rhythm(.sixteenths): return events.contains { $0.symbol.value == .sixteenth }
        case .triplets: return events.contains(where: \.symbol.isTriplet)
        case .accidentals: return events.contains { $0.notes.contains { $0.sign != nil } }
        case .together(let count): return events.contains { $0.notes.count >= count }
        default: return true
        }
    }

    // MARK: Harmony

    private func harmonies(using rng: inout some RandomNumberGenerator) -> [Harmony] {
        (0..<demand.bars).map { bar in
            // Home at both ends and at the start of each line, with the 5th leading back to it.
            if bar == 0 || bar == demand.bars - 1 || bar.isMultiple(of: 8) { return Harmony(root: 0) }
            if bar == demand.bars - 2 { return Harmony(root: 4) }
            return Harmony(root: [0, 3, 3, 4, 4, 5, 1].randomElement(using: &rng)!)
        }
    }

    // MARK: Rhythm

    private func rhythm(_ level: RhythmLevel, meter: Meter, focus: ReadingChange?, using rng: inout some RandomNumberGenerator) -> [[RhythmSymbol]] {
        var bars: [[RhythmSymbol]] = []
        for bar in 0..<demand.bars {
            if bar == demand.bars - 1 {
                bars.append(lastBar(meter, using: &rng))
            } else if bar >= 2, Int.random(in: 0..<10, using: &rng) < 5 {
                bars.append(bars[bar - 2])
            } else {
                bars.append(fullBar(level, meter: meter, isFirst: bar == 0, focus: focus, using: &rng))
            }
        }
        return bars
    }

    private func lastBar(_ meter: Meter, using rng: inout some RandomNumberGenerator) -> [RhythmSymbol] {
        let quarter = RhythmSymbol(.quarter), half = RhythmSymbol(.half), dotted = RhythmSymbol(.quarter, dotted: true)
        let choices: [[RhythmSymbol]] = switch meter {
        case .four: [[half, half], [quarter, quarter, half], [RhythmSymbol(.whole)]]
        case .three: [[quarter, half], [RhythmSymbol(.half, dotted: true)]]
        case .sixEight: [[dotted, dotted], [RhythmSymbol(.half, dotted: true)]]
        }
        return choices.randomElement(using: &rng)!
    }

    private func fullBar(_ level: RhythmLevel, meter: Meter, isFirst: Bool, focus: ReadingChange?,
                         using rng: inout some RandomNumberGenerator) -> [RhythmSymbol] {
        let eighth = RhythmSymbol(.eighth), quarter = RhythmSymbol(.quarter)
        let busy = 1 + 2 * demand.busyness
        if meter == .sixEight {
            let groups: [([RhythmSymbol], Double)] = [([RhythmSymbol(.quarter, dotted: true)], 1), ([eighth, eighth, eighth], busy), ([quarter, eighth], 1), ([eighth, quarter], 0.3)]
            return (0..<2).flatMap { _ in Self.pick(groups, using: &rng) }
        }
        var symbols: [RhythmSymbol] = [], beat = 0
        while beat < meter.beats {
            var choices = level.figures.filter { $0.fits(atBeat: beat, beatsPerBar: meter.beats) && !(isFirst && beat == 0 && $0.symbols[0].isRest) }
                .map { figure in (figure.symbols, weight(figure) * (figure.noteCount > figure.beats ? busy : 1) * (focus == .rhythm(level) && level.newFigures.contains(figure) ? 3 : 1)) }
            if demand.hasTriplets, level == demand.rhythm { choices.append((Array(repeating: RhythmSymbol(.eighth, triplet: true), count: 3), 0.7 * busy)) }
            let figure = Self.pick(choices, using: &rng)
            symbols += figure
            beat += figure.reduce(0) { $0 + $1.ticks } / 12
        }
        return symbols
    }

    private func weight(_ figure: RhythmFigure) -> Double {
        switch figure {
        case .quarter: 1.6
        case .half: 0.7
        case .dottedHalf: 0.3
        case .whole: 0.08
        case .quarterRest: 0.2
        case .eighths: 1.2
        case .offbeatEighth: 0.3
        case .dottedQuarterEighth: 0.8
        case .eighthQuarterEighth: 0.4
        case .sixteenths: 0.4
        case .eighthTwoSixteenths, .twoSixteenthsEighth: 0.5
        case .dottedEighthSixteenth: 0.4
        case .sixteenthEighthSixteenth: 0.15
        case .eighthTriplet, .quarterEighthTriplet, .quarterTriplet: 0
        case .compoundBeat, .compoundHold, .compoundRest, .compoundEighths, .compoundLongShort, .compoundDotted: 0
        }
    }

    // MARK: Melody

    private func melody(clef: Clef, range: NoteRange, key: KeySignature, meter: Meter, harmonies: [Harmony], rhythm level: RhythmLevel,
                        focus: ReadingChange?, using rng: inout some RandomNumberGenerator) -> [Written] {
        var line: [Written] = []
        for (bar, symbols) in rhythm(level, meter: meter, focus: focus, using: &rng).enumerated() {
            var start = bar * meter.ticks
            for symbol in symbols {
                line.append(Written(start: start, symbol: symbol))
                start += symbol.ticks
            }
        }
        let pitches = PhraseGenerator(clef: clef, key: key, range: range).pitches
        let degrees = pitches.map { Self.degree($0, key) }
        let known = WeightedSelector().weights(for: pitches.map { PracticeItem(pitch: $0, clef: clef) }, stats: stats, excluding: nil)
        let homes = degrees.indices.filter { degrees[$0] == 0 }
        func distanceHome(_ index: Int) -> Int { homes.map { abs($0 - index) }.min() ?? 0 }

        let notes = line.indices.filter { !line[$0].symbol.isRest }
        var path: [Int] = []
        for (position, note) in notes.enumerated() {
            let harmony = harmonies[line[note].start / meter.ticks], isStrong = line[note].start % meter.strong == 0
            let left = notes.count - position - 1
            var choices: [(Int, Double)] = []
            for index in pitches.indices {
                guard distanceHome(index) <= left * demand.leap else { continue }
                var weight = known[index]
                if let last = path.last {
                    let move = index - last
                    guard abs(move) <= demand.leap, let likely = moveWeight(abs(move), focus: focus) else { continue }
                    weight *= likely
                    // F to B.
                    if abs(pitches[index].midiNumber - pitches[last].midiNumber) == 6 { continue }
                    if path.count > 1 {
                        let arrival = last - path[path.count - 2]
                        if abs(arrival) >= 3, move.signum() != -arrival.signum() { weight *= 0.1 }
                        if path.count > 2, index == path[path.count - 2], last == path[path.count - 3] { weight *= 0.1 }
                    }
                }
                if isStrong || path.isEmpty { weight *= harmony.contains(degrees[index]) ? 4 : path.isEmpty ? 0.05 : 0.5 }
                choices.append((index, weight))
            }
            // Only a tritone was in the way: the nearest way home.
            path.append(choices.isEmpty ? pitches.indices.filter { abs($0 - (path.last ?? $0)) <= demand.leap }.min { distanceHome($0) < distanceHome($1) }! : Self.pick(choices, using: &rng))
        }
        for (note, index) in zip(notes, path) { line[note].pitch = pitches[index] }
        if demand.hasAccidentals { addAccidentals(to: &line, notes: notes, meter: meter, using: &rng) }
        return line
    }

    /// Steps most of all. The newest jump comes up more while it's new.
    private func moveWeight(_ size: Int, focus: ReadingChange?) -> Double? {
        let weight = [0: 0.12, 1: 1.0, 2: 0.4, 3: 0.14, 4: 0.12, 5: 0.07, 7: 0.06][size]
        return weight.map { size < 2 ? $0 : $0 * (1 + demand.busyness) * (focus == .leap(size) ? 3 : 1) }
    }

    /// Between two notes a whole step apart there's a key: a passing note leads up to the next one from just below.
    private func addAccidentals(to line: inout [Written], notes: [Int], meter: Meter, using rng: inout some RandomNumberGenerator) {
        for (position, note) in notes.enumerated().dropFirst().dropLast() {
            guard line[note].start % meter.strong != 0, line[note].symbol.ticks <= 12, let pitch = line[note].pitch, let next = line[notes[position + 1]].pitch,
                  next.diatonicIndex == pitch.diatonicIndex + 1, next.midiNumber == pitch.midiNumber + 2, line[notes[position - 1]].pitch != pitch,
                  let raised = Accidental(rawValue: pitch.accidental.rawValue + 1), Int.random(in: 0..<10, using: &rng) < 4 else { continue }
            line[note].pitch = SpelledPitch(pitch.letter, raised, octave: pitch.octave)
        }
    }

    /// The melody as events, some with notes of the chord below.
    private func events(_ line: [Written], staff: Int, clef: Clef, key: KeySignature, meter: Meter, harmonies: [Harmony], range: NoteRange,
                        using rng: inout some RandomNumberGenerator) -> [Score.Event] {
        line.map { written in
            guard let pitch = written.pitch else { return Score.Event(staff: staff, start: written.start, symbol: written.symbol, notes: []) }
            var chord = [pitch]
            // Only under notes that last and belong to the bar's chord, and with more of that chord.
            let harmony = harmonies[written.start / meter.ticks]
            if demand.together > 1, written.symbol.ticks >= 12, pitch.accidental == key.accidental(for: pitch.letter),
               harmony.contains(Self.degree(pitch, key)), Int.random(in: 0..<10, using: &rng) < 4 {
                let count = Int.random(in: 2...demand.together, using: &rng)
                chord += (1...6).map { pitch.natural(offsetBy: -$0) }.filter { harmony.contains(Self.degree($0, key)) }.prefix(count - 1)
                    .filter { range.contains($0) }.map { SpelledPitch($0.letter, key.accidental(for: $0.letter), octave: $0.octave) }
            }
            return Score.Event(staff: staff, start: written.start, symbol: written.symbol, notes: chord.reversed().map { Score.Note($0) })
        }
    }

    // MARK: The other hand

    private func accompaniment(_ kind: ReadingAccompaniment, staff: Int, key: KeySignature, meter: Meter, harmonies: [Harmony],
                               using rng: inout some RandomNumberGenerator) -> [Score.Event] {
        let clef = track.clefs[staff]
        if kind == .secondMelody {
            let range = NoteRange(low: SpelledPitch(.f, octave: 2), high: SpelledPitch(.b, octave: 3))
            let line = melody(clef: clef, range: range, key: key, meter: meter, harmonies: harmonies, rhythm: .quarters, focus: nil, using: &rng)
            return line.map { Score.Event(staff: staff, start: $0.start, symbol: $0.symbol, notes: $0.pitch.map { [Score.Note($0)] } ?? []) }
        }
        // An octave to find chord notes in, near the middle of the hand's staff.
        let near = PhraseGenerator(clef: clef, key: key, range: NoteRange(low: SpelledPitch(.c, octave: staff == 1 ? 3 : 4), high: SpelledPitch(.b, octave: staff == 1 ? 3 : 4))).pitches
        // Roots low enough that the 5th above is still on this side of middle C.
        let roots = staff == 0 ? near
            : PhraseGenerator(clef: clef, key: key, range: NoteRange(low: SpelledPitch(.f, octave: 2), high: SpelledPitch(.e, octave: 3))).pitches
        func above(_ root: SpelledPitch, _ steps: Int) -> SpelledPitch {
            let natural = root.natural(offsetBy: steps)
            return SpelledPitch(natural.letter, key.accidental(for: natural.letter), octave: natural.octave)
        }

        var events: [Score.Event] = []
        var last = near.first { Self.degree($0, key) == 0 } ?? near[0]
        func add(_ start: Int, _ symbol: RhythmSymbol, _ pitches: [SpelledPitch]) {
            events.append(Score.Event(staff: staff, start: start, symbol: symbol, notes: pitches.map { Score.Note($0) }))
        }
        /// A note of the chord close to the one before: the hand hardly moves.
        func close(_ harmony: Harmony, isHome: Bool, avoiding other: SpelledPitch? = nil) -> SpelledPitch {
            let reach = demand.range == .fiveNotes ? near.filter { $0.letter.rawValue <= Letter.g.rawValue } : near
            let choices = reach.filter { (isHome ? Self.degree($0, key) == 0 : harmony.contains(Self.degree($0, key))) && $0 != other }
            last = choices.min { (abs($0.diatonicIndex - last.diatonicIndex), $0.diatonicIndex) < (abs($1.diatonicIndex - last.diatonicIndex), $1.diatonicIndex) } ?? last
            return last
        }

        for (bar, harmony) in harmonies.enumerated() {
            let start = bar * meter.ticks, isLast = bar == harmonies.count - 1
            let root = roots.filter { Self.degree($0, key) == harmony.root }.min { abs($0.diatonicIndex - last.diatonicIndex) < abs($1.diatonicIndex - last.diatonicIndex) } ?? roots[0]
            let chord = [root, above(root, 2), above(root, 4)]
            if isLast {
                add(start, meter.wholeBar, kind == .fifths ? [chord[0], chord[2]] : kind == .triads ? chord : [kind.isHeld ? close(harmony, isHome: true) : root])
                continue
            }
            switch kind {
            case .wholeBars: add(start, meter.wholeBar, [close(harmony, isHome: bar == 0)])
            case .halfBars:
                let half = meter == .sixEight ? RhythmSymbol(.quarter, dotted: true) : RhythmSymbol(.half)
                let first = close(harmony, isHome: bar == 0)
                add(start, half, [first])
                add(start + half.ticks, meter == .three ? RhythmSymbol(.quarter) : half, [close(harmony, isHome: false, avoiding: first)])
            case .fifths: add(start, meter.wholeBar, [chord[0], chord[2]])
            case .triads: add(start, meter.wholeBar, chord)
            case .brokenChords, .fastBrokenChords:
                let isFast = kind == .fastBrokenChords || meter == .sixEight, symbol = RhythmSymbol(isFast ? .eighth : .quarter)
                let order = meter == .sixEight ? [0, 1, 2, 0, 1, 2]
                    : isFast ? (meter == .three ? [0, 2, 1, 2, 1, 2] : [0, 2, 1, 2, 0, 2, 1, 2]) : (meter == .three ? [0, 1, 2] : [0, 1, 2, 1])
                for (index, note) in order.enumerated() { add(start + index * symbol.ticks, symbol, [chord[note]]) }
            case .secondMelody: break
            }
        }
        return events
    }

    // MARK: Helpers

    private static func degree(_ pitch: SpelledPitch, _ key: KeySignature) -> Int { (pitch.letter.rawValue - key.majorTonic.letter.rawValue + 7) % 7 }

    /// A sign where a note differs from the key, or from the same place earlier in the bar.
    private static func signed(_ events: [Score.Event], key: KeySignature, barTicks: Int) -> [Score.Event] {
        var now: [[Int]: Accidental] = [:]
        return events.sorted { ($0.start, $0.staff) < ($1.start, $1.staff) }.map { event in
            var event = event
            for index in event.notes.indices {
                let pitch = event.notes[index].pitch, place = [event.start / barTicks, event.staff, pitch.diatonicIndex]
                guard pitch.accidental != now[place] ?? key.accidental(for: pitch.letter) else { continue }
                event.notes[index].sign = AccidentalSign(pitch.accidental) ?? .natural
                now[place] = pitch.accidental
            }
            return event
        }
    }

    private static func pick<T>(_ choices: [(T, Double)], using rng: inout some RandomNumberGenerator) -> T {
        var pick = Double.random(in: 0..<choices.reduce(0) { $0 + $1.1 }, using: &rng)
        for (value, weight) in choices {
            if pick < weight { return value }
            pick -= weight
        }
        return choices.last!.0
    }
}
