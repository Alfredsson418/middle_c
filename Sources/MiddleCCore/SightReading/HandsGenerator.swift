/// Makes up phrases for both hands, from the melodies of `PhraseGenerator`:
///
/// - **Taking turns:** four bars, a melody in each hand, the hands changing at every bar line.
/// - **Together:** two bars of melody in one hand (the right, two times out of three), over long notes in the other. Each
///   long note belongs to a chord of the key (I, IV or V, or vi) that has the melody's note in it, and the last is the tonic.
struct HandsGenerator {
    let hands: PhraseHands
    let key: KeySignature
    let treble: NoteRange
    let bass: NoteRange
    let lengths: ClosedRange<Int>
    let level: RhythmLevel

    private static let clefs: [Clef] = [.treble, .bass]

    func phrase(stats: StatsBook, using rng: inout some RandomNumberGenerator) -> PhraseItem? {
        // In 3/4, two bars of quarters have room for six notes.
        let beats = lengths.upperBound > 6 && level == .quarters ? 4 : [4, 4, 3].randomElement(using: &rng)!
        return hands == .turns ? takingTurns(beats: beats, stats: stats, using: &rng) : together(beats: beats, stats: stats, using: &rng)
    }

    private func range(_ staff: Int) -> NoteRange { staff == 0 ? treble : bass }

    /// Two bars for one hand.
    private func melody(staff: Int, beats: Int, stats: StatsBook,
                        using rng: inout some RandomNumberGenerator) -> (pitches: [SpelledPitch], rhythm: RhythmPattern)? {
        guard let phrase = PhraseGenerator(clef: Self.clefs[staff], key: key, range: range(staff), lengths: lengths)
            .phrase(stats: stats, using: &rng) else { return nil }
        let rhythm = RhythmGenerator.melodyRhythm(level: level, noteCount: phrase.pitches.count, beatsPerBar: beats, barCount: 2,
                                                  stats: stats, using: &rng)
        return rhythm.beatsPerBar == beats && rhythm.bars.count == 2 ? (phrase.pitches, rhythm) : nil
    }

    private func events(_ melody: (pitches: [SpelledPitch], rhythm: RhythmPattern), staff: Int) -> [Score.Event] {
        Score(clef: Self.clefs[staff], key: key, pitches: melody.pitches, rhythm: melody.rhythm).events.map {
            Score.Event(staff: staff, start: $0.start, symbol: $0.symbol, notes: $0.notes)
        }
    }

    private func barRest(staff: Int, bar: Int, beats: Int) -> Score.Event {
        Score.Event(staff: staff, start: bar * beats * Score.ticksPerQuarter, symbol: RhythmSymbol(.whole, rest: true), notes: [], isBarRest: true)
    }

    private func item(beats: Int, bars: Int, events: [Score.Event], figures: [RhythmPattern]) -> PhraseItem {
        PhraseItem(score: Score(clefs: Self.clefs, key: key, beatsPerBar: beats, barCount: bars, events: events), hands: hands,
                   figures: Set(figures.flatMap { $0.placed.map(\.figure) }))
    }

    private func takingTurns(beats: Int, stats: StatsBook, using rng: inout some RandomNumberGenerator) -> PhraseItem? {
        for _ in 0..<100 {
            guard let right = melody(staff: 0, beats: beats, stats: stats, using: &rng),
                  let left = melody(staff: 1, beats: beats, stats: stats, using: &rng) else { continue }
            let first = Bool.random(using: &rng) ? 0 : 1
            let ticks = beats * Score.ticksPerQuarter
            var all: [Score.Event] = []
            for (staff, part) in [right, left].enumerated() {
                for var event in events(part, staff: staff) {
                    // Bars 1 and 2 of the melody go to this hand's own bars: every other one.
                    let bar = event.start / ticks
                    event.start += (bar + (staff == first ? 0 : 1)) * ticks
                    all.append(event)
                }
                all += [0, 2].map { barRest(staff: staff, bar: $0 + (staff == first ? 1 : 0), beats: beats) }
            }
            return item(beats: beats, bars: 4, events: all, figures: [right.rhythm, left.rhythm])
        }
        return nil
    }

    private func together(beats: Int, stats: StatsBook, using rng: inout some RandomNumberGenerator) -> PhraseItem? {
        for _ in 0..<100 {
            let staff = Int.random(in: 0..<3, using: &rng) == 0 ? 1 : 0
            guard let part = melody(staff: staff, beats: beats, stats: stats, using: &rng) else { continue }
            let onsets = part.rhythm.onsets
            // One long note per bar, or two in 4/4.
            let spans = (0..<2).flatMap { bar -> [(beat: Int, symbol: RhythmSymbol)] in
                let start = bar * beats
                if beats == 3 { return [(start, RhythmSymbol(.half, dotted: true))] }
                return Bool.random(using: &rng) ? [(start, RhythmSymbol(.whole))]
                    : [(start, RhythmSymbol(.half)), (start + 2, RhythmSymbol(.half))]
            }
            var previous: SpelledPitch?
            var held: [Score.Event] = []
            for (index, span) in spans.enumerated() {
                // The melody's note at that moment, or the next one.
                let note = part.pitches[onsets.firstIndex { $0 >= Double(span.beat) } ?? part.pitches.count - 1]
                guard let pitch = longNote(under: note, isLast: index == spans.count - 1, staff: 1 - staff, after: previous, using: &rng) else { break }
                previous = pitch
                held.append(Score.Event(staff: 1 - staff, start: span.beat * Score.ticksPerQuarter, symbol: span.symbol, notes: [Score.Note(pitch)]))
            }
            guard held.count == spans.count else { continue }
            let all = events(part, staff: staff) + held
            // Both hands on one key at once can't be played as written.
            let starts = Dictionary(grouping: all.flatMap { event in event.notes.map { (event.start, $0.pitch.midiNumber) } }, by: \.0)
            guard starts.values.allSatisfy({ Set($0.map(\.1)).count == $0.count }), !collides(all) else { continue }
            return item(beats: beats, bars: 2, events: all, figures: [part.rhythm])
        }
        return nil
    }

    /// A key one hand holds is asked of the other.
    private func collides(_ events: [Score.Event]) -> Bool {
        events.contains { long in
            events.contains { other in
                other.staff != long.staff && other.start >= long.start && other.start < long.start + long.symbol.ticks
                    && !Set(other.notes.map(\.pitch.midiNumber)).isDisjoint(with: long.notes.map(\.pitch.midiNumber))
            }
        }
    }

    /// The root in the left hand, any note of the chord in the right, near the one before.
    private func longNote(under note: SpelledPitch, isLast: Bool, staff: Int, after previous: SpelledPitch?,
                          using rng: inout some RandomNumberGenerator) -> SpelledPitch? {
        let tonic = key.majorTonic.letter.rawValue
        func degree(_ pitch: SpelledPitch) -> Int { (pitch.letter.rawValue - tonic + 7) % 7 }
        let roots = (isLast ? [0] : [0, 3, 4, 5]).filter { root in [0, 2, 4].contains { (root + $0) % 7 == degree(note) } }
        guard let root = roots.randomElement(using: &rng) else { return nil }
        let wanted = staff == 1 ? [root] : [root, (root + 2) % 7, (root + 4) % 7]
        let clef = Self.clefs[staff]
        let choices = PhraseGenerator(clef: clef, key: key, range: range(staff)).pitches.filter { wanted.contains(degree($0)) }
        // The first one starts near the middle of the staff.
        let near = previous?.diatonicIndex ?? clef.pitch(atStaffPosition: 4).diatonicIndex
        return choices.min { abs($0.diatonicIndex - near) < abs($1.diatonicIndex - near) }
    }
}
