/// Written music with real note values: one staff or two, notes, chords and rests in full bars. Phrases with a rhythm are
/// drawn, judged and exported from this. Times are whole ticks, fine enough for sixteenths and triplets.
public struct Score: Sendable, Hashable {
    /// Ticks in a quarter note.
    public static let ticksPerQuarter = 12

    public struct Note: Sendable, Hashable {
        public var pitch: SpelledPitch
        /// The sign written in front, if any.
        public var sign: AccidentalSign?
        /// Held into the next event on its staff with this pitch, which isn't played again.
        public var isTiedToNext: Bool

        public init(_ pitch: SpelledPitch, sign: AccidentalSign? = nil, isTiedToNext: Bool = false) {
            self.pitch = pitch
            self.sign = sign
            self.isTiedToNext = isTiedToNext
        }
    }

    /// A note, a chord on one stem, or a rest.
    public struct Event: Sendable, Hashable {
        /// Index into `clefs`: 0 is the upper staff.
        public var staff: Int
        /// In ticks from the start of the piece.
        public var start: Int
        public var symbol: RhythmSymbol
        /// Low to high; empty for a rest.
        public var notes: [Note]
        /// A rest for the whole bar, whatever the meter: written as a whole rest in the middle.
        public var isBarRest: Bool

        public init(staff: Int, start: Int, symbol: RhythmSymbol, notes: [Note], isBarRest: Bool = false) {
            precondition(symbol.isRest == notes.isEmpty, "a rest has no notes, and anything else has")
            self.staff = staff
            self.start = start
            self.symbol = symbol
            self.notes = notes
            self.isBarRest = isBarRest
        }

        public var isRest: Bool { symbol.isRest }
    }

    /// One per staff, top to bottom.
    public let clefs: [Clef]
    public let key: KeySignature
    /// Quarter-note beats.
    public let beatsPerBar: Int
    public let barCount: Int
    /// By start, then by staff.
    public let events: [Event]

    public init(clefs: [Clef], key: KeySignature, beatsPerBar: Int, barCount: Int, events: [Event]) {
        self.clefs = clefs
        self.key = key
        self.beatsPerBar = beatsPerBar
        self.barCount = barCount
        self.events = events.sorted { ($0.start, $0.staff) < ($1.start, $1.staff) }
    }

    public var ticksPerBar: Int { beatsPerBar * Self.ticksPerQuarter }

    public func bar(of event: Event) -> Int { event.start / ticksPerBar }

    public func length(of event: Event) -> Int { event.isBarRest ? ticksPerBar : event.symbol.ticks }

    public static func beat(atTick tick: Int) -> Double { Double(tick) / Double(ticksPerQuarter) }

    // MARK: Beams

    public struct BeamGroup: Sendable, Hashable {
        /// Indices into `events`, in order.
        public let events: [Int]
        /// `first` and `last` are indices into the group.
        public let beams: [RhythmBeam]
    }

    /// Notes with flags that follow each other within a beat are joined.
    public var beamGroups: [BeamGroup] {
        var groups: [BeamGroup] = []
        for staff in clefs.indices {
            var run: [Int] = []
            func close() {
                if run.count > 1 {
                    groups.append(BeamGroup(events: run, beams: RhythmBeam.beams(for: run.map { events[$0].symbol })))
                }
                run = []
            }
            for index in events.indices where events[index].staff == staff {
                let event = events[index]
                guard !event.isRest, event.symbol.value.flagCount > 0 else { close(); continue }
                if let last = run.last {
                    let before = events[last]
                    if before.start / Self.ticksPerQuarter != event.start / Self.ticksPerQuarter
                        || before.start + length(of: before) != event.start { close() }
                }
                run.append(index)
            }
            close()
        }
        return groups
    }

    /// Which way each stem goes: by itself, or for a whole beam by its note furthest from the middle line.
    public func stems() -> [StemDirection] {
        let middle = (Clef.bottomLinePosition + Clef.topLinePosition) / 2
        func direction(_ positions: [Int]) -> StemDirection {
            guard let low = positions.min(), let high = positions.max() else { return .up }
            return middle - low > high - middle ? .up : .down
        }
        func positions(_ event: Event) -> [Int] { event.notes.map { clefs[event.staff].staffPosition(of: $0.pitch) } }
        var stems = events.map { direction(positions($0)) }
        for group in beamGroups {
            let shared = direction(group.events.flatMap { positions(events[$0]) })
            for index in group.events { stems[index] = shared }
        }
        return stems
    }
}

extension RhythmSymbol {
    /// Length in a `Score`.
    public var ticks: Int { length * Score.ticksPerQuarter / 4 }
}

extension RhythmBeam {
    /// The beams joining notes of one beat: one for all, and a second for its sixteenths (a stub for a lone one).
    static func beams(for symbols: [RhythmSymbol]) -> [RhythmBeam] {
        var beams = [RhythmBeam(level: 1, first: 0, last: symbols.count - 1, stubPointsRight: nil)]
        var index = 0
        while index < symbols.count {
            guard symbols[index].value == .sixteenth else { index += 1; continue }
            var last = index
            while last + 1 < symbols.count, symbols[last + 1].value == .sixteenth { last += 1 }
            beams.append(RhythmBeam(level: 2, first: index, last: last, stubPointsRight: index == last ? index == 0 : nil))
            index = last + 1
        }
        return beams
    }
}

extension Score {
    /// A melody on one staff with a written rhythm. `pitches` are for its notes, in order.
    public init(clef: Clef, key: KeySignature, pitches: [SpelledPitch], rhythm: RhythmPattern) {
        precondition(rhythm.onsets.count == pitches.count, "a pitch for every note")
        var events: [Event] = []
        var note = 0
        for place in rhythm.placed {
            var start = place.startBeat * Self.ticksPerQuarter
            for symbol in place.figure.symbols {
                if symbol.isRest {
                    events.append(Event(staff: 0, start: start, symbol: symbol, notes: []))
                } else {
                    events.append(Event(staff: 0, start: start, symbol: symbol,
                                        notes: [Note(pitches[note], sign: key.sign(for: pitches[note]))]))
                    note += 1
                }
                start += symbol.ticks
            }
        }
        self.init(clefs: [clef], key: key, beatsPerBar: rhythm.beatsPerBar, barCount: rhythm.bars.count, events: events)
    }
}
