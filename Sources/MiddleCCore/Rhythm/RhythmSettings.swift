/// Rhythm Reading's own settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct RhythmSettings: Codable, Sendable, Equatable {
    public var level: RhythmLevel = .quarters
    /// Quarter-note beats in a bar.
    public var beatsPerBar = 4
    public var bars = 2
    /// Within `MetronomeSettings.tempoRange`. Separate from the Piano screen's metronome.
    public var bpm = 70

    public static let beatsPerBarChoices = [2, 3, 4]
    public static let barChoices = [2, 4]

    public init() {}

    private enum CodingKeys: String, CodingKey { case level, beatsPerBar, bars, bpm }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = RhythmSettings()
        level = (try? c.decodeIfPresent(RhythmLevel.self, forKey: .level)) ?? d.level
        let beats = (try? c.decodeIfPresent(Int.self, forKey: .beatsPerBar)) ?? d.beatsPerBar
        beatsPerBar = Self.beatsPerBarChoices.contains(beats) ? beats : d.beatsPerBar
        let savedBars = (try? c.decodeIfPresent(Int.self, forKey: .bars)) ?? d.bars
        bars = Self.barChoices.contains(savedBars) ? savedBars : d.bars
        bpm = ((try? c.decodeIfPresent(Int.self, forKey: .bpm)) ?? d.bpm).clamped(to: MetronomeSettings.tempoRange)
    }

    public var generator: RhythmGenerator { RhythmGenerator(level: level, beatsPerBar: beatsPerBar, barCount: bars) }

    /// Whether a rhythm on screen still matches after a change (the tempo doesn't matter).
    public func allows(_ pattern: RhythmPattern) -> Bool {
        pattern.beatsPerBar == beatsPerBar && pattern.bars.count == bars
            && pattern.placed.allSatisfy { level.figures.contains($0.figure) }
    }
}
