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
        /// The one written in the piece, 1 for the thumb.
        public var finger: Int?

        public init(_ pitch: SpelledPitch, sign: AccidentalSign? = nil, isTiedToNext: Bool = false, finger: Int? = nil) {
            self.pitch = pitch
            self.sign = sign
            self.isTiedToNext = isTiedToNext
            self.finger = finger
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
        /// 1 for the lower of two voices that share a staff, whose stems then point down.
        public var voice: Int
        /// Over the highest note.
        public var ornament: Ornament?
        /// Small notes before it, one after another, which take their time from the note.
        public var graces: [Note] = []
        /// With a line through them: as short as can be.
        public var hasCrushedGraces = true

        public init(staff: Int, start: Int, symbol: RhythmSymbol, notes: [Note], isBarRest: Bool = false, voice: Int = 0) {
            precondition(symbol.isRest == notes.isEmpty, "a rest has no notes, and anything else has")
            self.staff = staff
            self.start = start
            self.symbol = symbol
            self.notes = notes
            self.isBarRest = isBarRest
            self.voice = voice
        }

        public var isRest: Bool { symbol.isRest }
    }

    /// One per staff, top to bottom.
    public let clefs: [Clef]
    public let key: KeySignature
    /// The upper number of the time signature.
    public let beatsPerBar: Int
    /// The lower one: 4 for quarter-note beats, 8 for eighths.
    public let beatUnit: Int
    /// Where each bar begins, in ticks, and where the last one ends. Bars can be shorter than the time signature says: a
    /// pickup, for one.
    public let barLines: [Int]
    /// By start, then by staff.
    public let events: [Event]
    /// How strong it's meant to be, by where they begin. Few pieces need them, so they're added after making the score.
    public var dynamics: [DynamicMark] = [] {
        didSet { dynamics.sort { ($0.tick, $0.end ?? 0) < ($1.tick, $1.end ?? 0) } }
    }

    public init(clefs: [Clef], key: KeySignature, beatsPerBar: Int, barCount: Int, events: [Event]) {
        self.init(clefs: clefs, key: key, beatsPerBar: beatsPerBar, beatUnit: 4,
                  barLines: (0...barCount).map { $0 * beatsPerBar * Self.ticksPerQuarter }, events: events)
    }

    /// Bars of any length.
    public init(clefs: [Clef], key: KeySignature, beatsPerBar: Int, beatUnit: Int, barLines: [Int], events: [Event]) {
        precondition(!barLines.isEmpty && zip(barLines, barLines.dropFirst()).allSatisfy(<), "bars one after another")
        self.clefs = clefs
        self.key = key
        self.beatsPerBar = beatsPerBar
        self.beatUnit = beatUnit
        self.barLines = barLines
        self.events = events.sorted { ($0.start, $0.staff, $0.voice) < ($1.start, $1.staff, $1.voice) }
    }

    public var barCount: Int { barLines.count - 1 }

    public var ticksPerBeat: Int { Self.ticksPerQuarter * 4 / beatUnit }

    /// A full bar.
    public var ticksPerBar: Int { beatsPerBar * ticksPerBeat }

    /// The first bar is shorter than the others: the notes before the first full bar.
    public var hasPickup: Bool { barCount > 1 && barLines[1] < ticksPerBar }

    public func bar(atTick tick: Int) -> Int {
        var low = 0, high = barLines.count
        while high - low > 1 {
            let middle = (low + high) / 2
            if barLines[middle] <= tick { low = middle } else { high = middle }
        }
        return low
    }

    public func bar(of event: Event) -> Int { bar(atTick: event.start) }

    public func length(of event: Event) -> Int {
        guard event.isBarRest else { return event.symbol.ticks }
        let bar = bar(of: event)
        return bar < barCount ? barLines[bar + 1] - barLines[bar] : ticksPerBar
    }

    public static func beat(atTick tick: Int) -> Double { Double(tick) / Double(ticksPerQuarter) }

    // MARK: Beams

    public struct BeamGroup: Sendable, Hashable {
        /// Indices into `events`, in order.
        public let events: [Int]
        /// `first` and `last` are indices into the group.
        public let beams: [RhythmBeam]
    }

    /// Notes with flags that follow each other within a beat are joined, never across a bar line.
    public var beamGroups: [BeamGroup] {
        // Eighths go in threes in 6/8, 9/8 and 12/8, and otherwise by the quarter.
        let span = beatUnit == 8 && beatsPerBar.isMultiple(of: 3) ? Self.ticksPerQuarter * 3 / 2 : Self.ticksPerQuarter
        func beat(_ event: Event) -> Int { (event.start - barLines[min(bar(of: event), barCount)]) / span }
        var groups: [BeamGroup] = []
        for (staff, voice) in clefs.indices.flatMap({ [($0, 0), ($0, 1)] }) {
            var run: [Int] = []
            func close() {
                if run.count > 1 {
                    groups.append(BeamGroup(events: run, beams: RhythmBeam.beams(for: run.map { events[$0].symbol })))
                }
                run = []
            }
            for index in events.indices where events[index].staff == staff && events[index].voice == voice {
                let event = events[index]
                guard !event.isRest, event.symbol.value.flagCount > 0 else { close(); continue }
                if let last = run.last {
                    let before = events[last]
                    if bar(of: before) != bar(of: event) || beat(before) != beat(event)
                        || before.start + length(of: before) != event.start { close() }
                }
                run.append(index)
            }
            close()
        }
        return groups
    }

    /// Triplets that belong together, as indices into `events`: as many as fill whole beats.
    public var tripletGroups: [[Int]] {
        var groups: [[Int]] = []
        for (staff, voice) in clefs.indices.flatMap({ [($0, 0), ($0, 1)] }) {
            var run: [Int] = [], ticks = 0
            for index in events.indices where events[index].staff == staff && events[index].voice == voice {
                guard events[index].symbol.isTriplet else { run = []; ticks = 0; continue }
                run.append(index)
                ticks += events[index].symbol.ticks
                if ticks.isMultiple(of: Self.ticksPerQuarter / 2), run.count > 1 {
                    groups.append(run)
                    run = []
                    ticks = 0
                }
            }
        }
        return groups
    }

    /// Bars where a staff has two voices, by staff.
    var sharedBars: Set<[Int]> { Set(events.filter { $0.voice == 1 }.map { [$0.staff, bar(of: $0)] }) }

    /// The events that start when this one does, itself included. They stand next to each other.
    private func together(with index: Int) -> ArraySlice<Event> {
        let start = events[index].start
        var first = index, last = index
        while first > 0, events[first - 1].start == start { first -= 1 }
        while last + 1 < events.count, events[last + 1].start == start { last += 1 }
        return events[first...last]
    }

    /// How many staff positions each rest is moved by, by event. Where two voices share a staff the upper one's rests go up and
    /// the lower one's down, as far as it takes to clear the other voice's notes at that moment.
    public func restShifts() -> [Int] {
        let shared = sharedBars
        var shifts = Array(repeating: 0, count: events.count)
        guard !shared.isEmpty else { return shifts }
        for (index, event) in events.enumerated() where event.isRest && shared.contains([event.staff, bar(of: event)]) {
            let isUpper = event.voice == 0
            var shift = 4
            // A bar's rest stands in the middle, away from the notes.
            let others = event.isBarRest ? [] : together(with: index).filter { $0.staff == event.staff && $0.voice != event.voice }
            let positions = others.flatMap { other in other.notes.map { clefs[event.staff].staffPosition(of: $0.pitch) } }
            let (rest, gap) = (event.symbol.value.restPositions, 2)
            if isUpper, let highest = positions.max() {
                while rest.lowerBound + shift < highest + gap { shift += 2 }
            } else if !isUpper, let lowest = positions.min() {
                while rest.upperBound - shift > lowest - gap { shift += 2 }
            }
            shifts[index] = isUpper ? shift : -shift
        }
        return shifts
    }

    /// Which way each stem goes: by itself, or for a whole beam by its note furthest from the middle line.
    public func stems() -> [StemDirection] {
        let middle = (Clef.bottomLinePosition + Clef.topLinePosition) / 2
        func direction(_ positions: [Int]) -> StemDirection {
            guard let low = positions.min(), let high = positions.max() else { return .up }
            return middle - low > high - middle ? .up : .down
        }
        func positions(_ event: Event) -> [Int] { event.notes.map { clefs[event.staff].staffPosition(of: $0.pitch) } }
        let shared = sharedBars
        func sharesStaff(_ event: Event) -> Bool { !shared.isEmpty && shared.contains([event.staff, bar(of: event)]) }
        var stems = events.map { direction(positions($0)) }
        for (index, event) in events.enumerated() where sharesStaff(event) { stems[index] = event.voice == 0 ? .up : .down }
        for group in beamGroups where !sharesStaff(events[group.events[0]]) {
            let common = direction(group.events.flatMap { positions(events[$0]) })
            for index in group.events { stems[index] = common }
        }
        return stems
    }
}

extension RhythmSymbol.Value {
    /// The staff positions a rest reaches over where it usually stands.
    public var restPositions: ClosedRange<Int> {
        switch self {
        case .whole: 5...6
        case .half: 4...5
        case .quarter: 1...7
        case .eighth: 2...6
        case .sixteenth: 0...6
        }
    }
}

extension RhythmSymbol {
    /// Length in a `Score`.
    public var ticks: Int { length * Score.ticksPerQuarter / 4 * (isTriplet ? 2 : 3) / 3 }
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
        precondition(!rhythm.isCompound, "melodies are in quarter-note beats")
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
