/// Playing written notes with the beat: how each went, by key and by timing, in the order of the `KeyRun`'s notes.
public struct TempoResult: Sendable, Equatable {
    public enum Mark: Sendable, Equatable {
        case right
        /// The right key, too early or too late.
        case early, late
        /// Another key, whenever it was played.
        case wrongKey
        case missed

        public var isRightKey: Bool { self == .right || self == .early || self == .late }
    }

    /// One per note; nil while it's still to come.
    public let marks: [Mark?]
    /// Keys played that no note asked for.
    public let extras: Int

    public init(_ run: KeyRun) {
        marks = run.marks.flatMap { $0 }
        extras = run.extras
    }

    /// The note to play next; nil once they're all past.
    public var next: Int? { marks.firstIndex { $0 == nil } }

    public var isClean: Bool { extras == 0 && marks.allSatisfy { $0 == .right } }

    /// Every note found, whenever it came, and nothing else played.
    public var isComplete: Bool { extras == 0 && marks.allSatisfy { $0?.isRightKey == true } }

    /// How many of the notes were found, 0…1.
    public var foundShare: Double { marks.isEmpty ? 0 : Double(marks.count { $0?.isRightKey == true }) / Double(marks.count) }

    public var mistakes: Int { extras + marks.count { $0 != .right } }

    /// "5 right, 1 late, 1 wrong key".
    public var summary: String { summary(keyName: "key") }

    /// `keyName` is what's played on: a key or a pad.
    public func summary(keyName: String) -> String {
        if isClean { return "Every note right, and on the beat" }
        func count(_ mark: Mark) -> Int { marks.count { $0 == mark } }
        let parts = [(count(.right), "right"), (count(.early), "early"), (count(.late), "late"),
                     (count(.wrongKey), count(.wrongKey) == 1 ? "wrong \(keyName)" : "wrong \(keyName)s"), (count(.missed), "missed"), (extras, "extra")]
        return parts.filter { $0.0 > 0 }.map { "\($0.0) \($0.1)" }.joined(separator: ", ")
    }
}

/// One time through written notes with the beat, judging key and timing. Several notes can fall together (a chord, or both
/// hands); each is judged by itself.
public struct KeyRun: TimedRun {
    /// Notes that start together.
    public struct Moment: Sendable, Hashable {
        /// From the start, after the count-in.
        public var beat: Double
        public var notes: [Int]
        /// Keys that may be played around them or not: an ornament's.
        public var free: Set<Int>

        public init(beat: Double, notes: [Int], free: Set<Int> = []) {
            self.beat = beat
            self.notes = notes
            self.free = free
        }
    }

    public let moments: [Moment]
    public let anyOctave: Bool
    /// When the player is expected on each beat: the click, moved by their calibration.
    public let grid: BeatGrid
    public let end: ContinuousClock.Instant
    /// One per note of each moment; nil while it's still to come.
    public private(set) var marks: [[TempoResult.Mark?]]
    /// How far off each right key was, on time or not; negative is early.
    public private(set) var offsets: [[Duration?]]
    /// Keys no note asked for.
    public private(set) var extras = 0
    /// A note that was found: which one, and when its key went down.
    public struct Found: Sendable, Hashable {
        public let moment: Int, key: Int, time: ContinuousClock.Instant
    }

    /// Every right key, on time or not, in order.
    public private(set) var found: [Found] = []
    /// Every key that counted, in order.
    public private(set) var played: [Int] = []
    /// Only for which moment a key belongs to; what happens there is in `marks`.
    private let times: RhythmJudge

    public init(moments: [Moment], beatCount: Int, anyOctave: Bool, grid: BeatGrid,
                tolerance: Duration = RhythmJudge.defaultTolerance, calibration: Duration = .zero) {
        self.moments = moments
        self.anyOctave = anyOctave
        self.grid = BeatGrid(start: grid.start + calibration, bpm: grid.bpm)
        end = self.grid.time(ofBeat: Double(beatCount))
        marks = moments.map { Array(repeating: nil, count: $0.notes.count) }
        offsets = moments.map { Array(repeating: nil, count: $0.notes.count) }
        times = RhythmJudge(beats: moments.map(\.beat), grid: self.grid, tolerance: tolerance)
    }

    public mutating func handle(noteOnAt time: ContinuousClock.Instant, key: Int) {
        // Playing along with the count-in is fine.
        guard time >= grid.start - times.window else { return }
        advance(to: time)
        guard let index = times.index(at: time) else {
            if isFree(key, at: time) { return }
            if time < end - times.tolerance { extras += 1 }
            return
        }
        if isFree(key, at: time), !moments[index].notes.indices.contains(where: { marks[index][$0] == nil && moments[index].notes[$0] == key }) { return }
        played.append(key)
        let notes = moments[index].notes
        let open = notes.indices.filter { marks[index][$0] == nil }
        if let note = open.first(where: { AnswerJudge.matches(key, notes[$0], anyOctave: anyOctave) }) {
            let offset = times.due[index].duration(to: time)
            offsets[index][note] = offset
            found.append(Found(moment: index, key: notes[note], time: time))
            marks[index][note] = switch times.timing(offset) {
            case .onTime: .right
            case .early: .early
            case .late: .late
            }
        } else if let note = open.min(by: { abs(notes[$0] - key) < abs(notes[$1] - key) }),
                  !notes.contains(where: { AnswerJudge.matches(key, $0, anyOctave: anyOctave) }) {
            // Most likely a slip for the nearest note.
            marks[index][note] = .wrongKey
        } else {
            extras += 1
        }
    }

    /// It belongs to an ornament of the last moment that was due, or the next.
    private func isFree(_ key: Int, at time: ContinuousClock.Instant) -> Bool {
        let next = times.due.firstIndex { $0 > time } ?? moments.count
        return [next - 1, next].contains { moments.indices.contains($0) && moments[$0].free.contains(key) }
    }

    public mutating func advance(to time: ContinuousClock.Instant) {
        for index in moments.indices where times.hasPassed(index, at: time) {
            for note in marks[index].indices where marks[index][note] == nil { marks[index][note] = .missed }
        }
    }

    public var isSettled: Bool { marks.allSatisfy { !$0.contains(nil) } }
    public var hasBegun: Bool { marks.contains { $0.contains { $0 != nil } } }
}

extension RhythmPattern {
    /// Notes on every beat in 4/4, with rests to fill the last bar.
    public static func steady(noteCount: Int) -> RhythmPattern {
        precondition(noteCount > 0, "something to play")
        let bars = stride(from: 0, to: noteCount, by: 4).map { start in
            (0..<4).map { start + $0 < noteCount ? RhythmFigure.quarter : .quarterRest }
        }
        return RhythmPattern(beatsPerBar: 4, bars: bars)!
    }
}

/// Playing with the beat, in the modes that offer it.
public struct TempoSettings: Codable, Sendable, Equatable {
    /// Off: at your own pace, the app waits.
    public var isOn = false
    /// One note per beat, within `MetronomeSettings.tempoRange`.
    public var bpm = 60

    public init() {}

    private enum CodingKeys: String, CodingKey { case isOn, bpm }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = TempoSettings()
        isOn = (try? c.decodeIfPresent(Bool.self, forKey: .isOn)) ?? d.isOn
        bpm = ((try? c.decodeIfPresent(Int.self, forKey: .bpm)) ?? d.bpm).clamped(to: MetronomeSettings.tempoRange)
    }
}
