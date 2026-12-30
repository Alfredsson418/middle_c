/// How close to the beat counts as on time.
public enum RhythmStrictness: String, CaseIterable, Codable, Sendable {
    case relaxed, normal, strict

    public var tolerance: Duration {
        switch self {
        case .relaxed: .milliseconds(90)
        case .normal: RhythmJudge.defaultTolerance
        case .strict: .milliseconds(35)
        }
    }

    /// "Normal (within 60 ms)".
    public var title: String {
        let name = switch self {
        case .relaxed: "Relaxed"
        case .normal: "Normal"
        case .strict: "Strict"
        }
        return "\(name) (within \(Int((tolerance.seconds * 1000).rounded())) ms)"
    }
}

/// Rhythm Reading's own settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct RhythmSettings: Codable, Sendable, Equatable {
    public var level: RhythmLevel = .quarters
    /// Only for the levels that can swing: see `heardFeel`.
    public var feel: RhythmFeel = .straight
    /// Beats in a bar: quarters, or dotted quarters in compound time.
    public var beatsPerBar = 4
    public var bars = 2
    /// Within `MetronomeSettings.tempoRange`. Separate from the Play Freely screen's metronome.
    public var bpm = 70
    public var strictness: RhythmStrictness = .normal
    /// Write the count ("1 & 2 &") under the notes.
    public var showsCounting = false
    /// Milliseconds the player's taps land after the click, by sound output (its Core Audio UID): headphones and
    /// speakers differ. Set by `TapCalibration`.
    public var calibrations: [String: Int] = [:]

    public static let beatsPerBarChoices = [2, 3, 4]
    public static let barChoices = [2, 4]

    public init() {}

    private enum CodingKeys: String, CodingKey { case level, feel, beatsPerBar, bars, bpm, strictness, showsCounting, calibrations }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = RhythmSettings()
        level = (try? c.decodeIfPresent(RhythmLevel.self, forKey: .level)) ?? d.level
        feel = (try? c.decodeIfPresent(RhythmFeel.self, forKey: .feel)) ?? d.feel
        let beats = (try? c.decodeIfPresent(Int.self, forKey: .beatsPerBar)) ?? d.beatsPerBar
        beatsPerBar = Self.beatsPerBarChoices.contains(beats) ? beats : d.beatsPerBar
        let savedBars = (try? c.decodeIfPresent(Int.self, forKey: .bars)) ?? d.bars
        bars = Self.barChoices.contains(savedBars) ? savedBars : d.bars
        bpm = ((try? c.decodeIfPresent(Int.self, forKey: .bpm)) ?? d.bpm).clamped(to: MetronomeSettings.tempoRange)
        strictness = (try? c.decodeIfPresent(RhythmStrictness.self, forKey: .strictness)) ?? d.strictness
        showsCounting = (try? c.decodeIfPresent(Bool.self, forKey: .showsCounting)) ?? d.showsCounting
        calibrations = ((try? c.decodeIfPresent([String: Int].self, forKey: .calibrations)) ?? d.calibrations)
            .mapValues { $0.clamped(to: TapCalibration.range) }
    }

    /// The correction for a sound output; zero before it's calibrated.
    public func calibration(forOutput uid: String?) -> Duration {
        .milliseconds(uid.flatMap { calibrations[$0] } ?? 0)
    }

    public var heardFeel: RhythmFeel { level.canSwing ? feel : .straight }

    public var generator: RhythmGenerator { RhythmGenerator(level: level, beatsPerBar: beatsPerBar, barCount: bars, feel: heardFeel) }

    /// Whether a rhythm on screen still matches after a change (the tempo doesn't matter).
    public func allows(_ pattern: RhythmPattern) -> Bool {
        pattern.beatsPerBar == beatsPerBar && pattern.isCompound == level.isCompound && pattern.bars.count == bars && pattern.feel == heardFeel
            && pattern.placed.allSatisfy { level.figures.contains($0.figure) }
    }
}
