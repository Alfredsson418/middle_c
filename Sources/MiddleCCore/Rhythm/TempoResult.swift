/// Playing written notes at a tempo, one per beat: how each went, by key and by timing. The timing comes from a
/// `RhythmRun`; this adds which key was played.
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

    public init(run: RhythmRun, notes: [Int], anyOctave: Bool) {
        marks = zip(run.judge.results, notes).enumerated().map { index, pair in
            switch pair.0 {
            case .pending: return nil
            case .missed: return .missed
            case .hit(let hit):
                guard let key = run.keys[index], AnswerJudge.matches(key, pair.1, anyOctave: anyOctave) else { return .wrongKey }
                return switch hit.timing {
                case .onTime: .right
                case .early: .early
                case .late: .late
                }
            }
        }
        extras = run.judge.extras
    }

    /// The note to play next; nil once they're all past.
    public var next: Int? { marks.firstIndex { $0 == nil } }

    public var isClean: Bool { extras == 0 && marks.allSatisfy { $0 == .right } }

    public var mistakes: Int { extras + marks.count { $0 != .right } }

    /// "5 right, 1 late, 1 wrong key".
    public var summary: String {
        if isClean { return "Every note right, and on the beat" }
        func count(_ mark: Mark) -> Int { marks.count { $0 == mark } }
        let parts = [(count(.right), "right"), (count(.early), "early"), (count(.late), "late"),
                     (count(.wrongKey), count(.wrongKey) == 1 ? "wrong key" : "wrong keys"), (count(.missed), "missed"), (extras, "extra")]
        return parts.filter { $0.0 > 0 }.map { "\($0.0) \($0.1)" }.joined(separator: ", ")
    }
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
