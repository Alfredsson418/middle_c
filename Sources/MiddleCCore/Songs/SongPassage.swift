import Foundation

/// Which hands play. On one staff there is only `both`.
public enum SongHands: String, CaseIterable, Codable, Sendable {
    case both, right, left

    public var title: String {
        switch self {
        case .both: "Both Hands"
        case .right: "Right Hand"
        case .left: "Left Hand"
        }
    }

    func plays(staff: Int) -> Bool { self == .both || (self == .right) == (staff == 0) }
}

/// The part of a song that's being practised, as keys to press: some bars, for one hand or both.
public struct SongPassage: Sendable, Equatable {
    public struct NoteRef: Sendable, Hashable {
        /// Indices into the score's events, and into that event's notes.
        public let event: Int, note: Int
    }

    /// Keys that go down together.
    public struct Moment: Sendable, Equatable {
        public let tick: Int
        public fileprivate(set) var keys: [Int]
        /// The written notes each key stands for: more than one when both hands or voices have the same.
        public fileprivate(set) var notes: [[NoteRef]]
        /// How long each key sounds, ties included.
        public fileprivate(set) var ticks: [Int]
        /// Keys played with an ornament or small notes.
        public fileprivate(set) var decorations: [Int: Decoration] = [:]

        /// Keys that aren't asked for, and aren't wrong either.
        public var free: Set<Int> { Set(decorations.values.flatMap(\.keys)).union(decorations.keys) }

        /// Everything that sounds, ornaments played out, in ticks from the moment.
        public var strikes: [Decoration.Strike] {
            zip(keys, ticks).flatMap { key, ticks in
                decorations[key]?.strikes(key, ticks: ticks) ?? [Decoration.Strike(key: key, start: 0, length: Double(ticks))]
            }
        }
    }

    public let score: Score
    public let hands: SongHands
    public let bars: Range<Int>
    public let moments: [Moment]

    /// `bars` must be bars of the score.
    public init(_ score: Score, hands: SongHands = .both, bars: Range<Int>? = nil) {
        self.score = score
        self.hands = score.clefs.count > 1 ? hands : .both
        let bars = bars ?? 0..<score.barCount
        self.bars = bars
        let range = score.barLines[bars.lowerBound]..<score.barLines[bars.upperBound]
        var moments: [Moment] = []
        // Tied notes still sounding, by staff and key: where they end, and the moment they began in.
        var held: [[Int]: (end: Int, moment: Int, key: Int)] = [:]
        for (index, event) in score.events.enumerated() where range.contains(event.start) && self.hands.plays(staff: event.staff) {
            for (note, written) in event.notes.enumerated() {
                let key = written.pitch.midiNumber, ref = NoteRef(event: index, note: note), end = event.start + event.symbol.ticks
                let id = [event.staff, key]
                if let tie = held[id], tie.end == event.start {
                    moments[tie.moment].ticks[tie.key] = max(moments[tie.moment].ticks[tie.key], end - moments[tie.moment].tick)
                    moments[tie.moment].notes[tie.key].append(ref)
                    held[id] = written.isTiedToNext ? (end, tie.moment, tie.key) : nil
                    continue
                }
                if moments.last?.tick != event.start { moments.append(Moment(tick: event.start, keys: [], notes: [], ticks: [])) }
                let moment = moments.count - 1
                let at: Int
                if let same = moments[moment].keys.firstIndex(of: key) {
                    at = same
                    moments[moment].notes[same].append(ref)
                    moments[moment].ticks[same] = max(moments[moment].ticks[same], event.symbol.ticks)
                } else {
                    at = moments[moment].keys.count
                    moments[moment].keys.append(key)
                    moments[moment].notes.append([ref])
                    moments[moment].ticks.append(event.symbol.ticks)
                }
                held[id] = written.isTiedToNext ? (end, moment, at) : nil
                if note == event.notes.count - 1 { moments[moment].decorations[key] = score.decoration(of: event) }
            }
        }
        self.moments = moments
    }

    public var isWholeSong: Bool { bars == 0..<score.barCount }

    // MARK: In time

    /// Where beat 0 is: a whole number of beats before the first full bar, so that bars begin on beats after any pickup.
    private var origin: Int {
        let start = score.barLines[bars.lowerBound], pickup = pickupTicks
        guard pickup > 0 else { return start }
        return start + pickup - pickupBeats * score.ticksPerBeat
    }

    private var pickupTicks: Int {
        guard bars.lowerBound == 0, score.barCount > 1 else { return 0 }
        let first = score.barLines[1]
        return first < score.ticksPerBar ? first : 0
    }

    private var pickupBeats: Int { (pickupTicks + score.ticksPerBeat - 1) / score.ticksPerBeat }

    public func beat(atTick tick: Int) -> Double { Double(tick - origin) / Double(score.ticksPerBeat) }

    public var plan: BeatPlan {
        BeatPlan(beatsPerBar: score.beatsPerBar, beatCount: Int(beat(atTick: score.barLines[bars.upperBound]).rounded(.up)),
                 onsets: moments.map { beat(atTick: $0.tick) }, pickupBeats: pickupBeats % score.beatsPerBar)
    }

    public var keyMoments: [KeyRun.Moment] { moments.map { KeyRun.Moment(beat: beat(atTick: $0.tick), notes: $0.keys, free: $0.free) } }
}

/// Playing a passage at your own pace: it waits until every key of a moment has been found, in any order.
public struct SongWalk: Sendable, Equatable {
    public enum Outcome: Sendable, Equatable { case right, wrong, ignored }

    public let passage: SongPassage
    /// The moment to play next; past the last one when done.
    public private(set) var next = 0
    private var found: Set<Int> = []
    /// Moments with a wrong key before they were complete.
    public private(set) var missed: Set<Int> = []
    public private(set) var wrongKeys = 0

    public init(_ passage: SongPassage) { self.passage = passage }

    public var isFinished: Bool { next >= passage.moments.count }
    public var hasBegun: Bool { next > 0 || !found.isEmpty || wrongKeys > 0 }

    public mutating func play(_ key: Int) -> Outcome {
        guard !isFinished else { return .ignored }
        let keys = passage.moments[next].keys
        if found.contains(key) { return .ignored }
        guard keys.contains(key) else {
            // Part of an ornament, of this note or still of the last. One before that too: an ornament can touch the note that comes after it,
            // which then counts as found while the ornament goes on.
            if (next - 2...next).contains(where: { passage.moments.indices.contains($0) && passage.moments[$0].free.contains(key) }) { return .ignored }
            wrongKeys += 1
            missed.insert(next)
            return .wrong
        }
        found.insert(key)
        if found.count == keys.count {
            next += 1
            found = []
        }
        return .right
    }

    /// How each written note went; nothing for those still to come.
    public var marks: [SongPassage.NoteRef: TempoResult.Mark] {
        var marks: [SongPassage.NoteRef: TempoResult.Mark] = [:]
        for (index, moment) in passage.moments.enumerated().prefix(next + 1) {
            for (key, notes) in zip(moment.keys, moment.notes) where index < next || found.contains(key) {
                for note in notes { marks[note] = missed.contains(index) ? .wrongKey : .right }
            }
        }
        return marks
    }

    /// Moments played without a wrong key, of all there are.
    public var share: Double { passage.moments.isEmpty ? 0 : Double(passage.moments.count - missed.count) / Double(passage.moments.count) }
}

extension SongPassage {
    /// How each written note went in time.
    public func marks(_ run: KeyRun) -> [NoteRef: TempoResult.Mark] {
        var marks: [NoteRef: TempoResult.Mark] = [:]
        for (moment, results) in zip(moments, run.marks) {
            for (notes, mark) in zip(moment.notes, results) { for note in notes { marks[note] = mark } }
        }
        return marks
    }
}

/// The best time through a whole song.
public struct SongBest: Codable, Sendable, Equatable {
    /// Of the notes, how many were right (0…1).
    public var share: Double
    /// Nil at your own pace.
    public var bpm: Int?
    public var date: Date

    public init(share: Double, bpm: Int?, date: Date) {
        self.share = share
        self.bpm = bpm
        self.date = date
    }

    /// More right notes, or as many at a higher tempo.
    public func beats(_ other: SongBest?) -> Bool {
        guard let other else { return true }
        return (share, bpm ?? 0) > (other.share, other.bpm ?? 0)
    }

    /// The song's file name, the hands, and whether it was in time.
    public static func key(song: String, hands: SongHands, inTime: Bool) -> String { "\(hands.rawValue)|\(inTime ? "tempo" : "own")|\(song)" }
}
