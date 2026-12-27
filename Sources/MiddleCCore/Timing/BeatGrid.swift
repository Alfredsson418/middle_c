/// When each beat falls: a steady tempo from a starting instant. Beats count from 0 and may be fractional (1.5 is the
/// "and" of the second beat) or negative (a count-in).
public struct BeatGrid: Sendable, Equatable {
    /// When beat 0 is heard.
    public var start: ContinuousClock.Instant
    /// Beats per minute.
    public var bpm: Double

    public init(start: ContinuousClock.Instant, bpm: Double) {
        precondition(bpm > 0, "a tempo is positive")
        self.start = start
        self.bpm = bpm
    }

    public var beatDuration: Duration { .seconds(60 / bpm) }

    public func time(ofBeat beat: Double) -> ContinuousClock.Instant {
        start + .seconds(beat * 60 / bpm)
    }

    /// The (fractional) beat at an instant.
    public func beat(at time: ContinuousClock.Instant) -> Double {
        start.duration(to: time).seconds * bpm / 60
    }

    /// The first whole beat at or after an instant.
    public func nextBeat(at time: ContinuousClock.Instant) -> Int {
        // The small allowance keeps a beat's own instant from rounding up to the next one.
        Int((beat(at: time) - 1e-6).rounded(.up))
    }

    /// The same beats up to `beat`, then a new tempo from there, so a tempo change doesn't jump.
    public func changingTempo(to bpm: Double, atBeat beat: Int) -> BeatGrid {
        let pivot = time(ofBeat: Double(beat))
        return BeatGrid(start: pivot - .seconds(Double(beat) * 60 / bpm), bpm: bpm)
    }
}

/// The metronome's settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct MetronomeSettings: Codable, Sendable, Equatable {
    /// Beats per minute, within `tempoRange`.
    public var bpm = 80
    /// The first of every so many beats is accented; 1 means no accent.
    public var beatsPerBar = 4
    /// 0…1, separate from the instrument's volume.
    public var volume = 0.7

    public static let tempoRange = 40...208
    public static let beatsPerBarChoices = [1, 2, 3, 4, 5, 6]

    public init() {}

    /// Is this beat (counted from 0) the first of its bar? Works for a count-in's negative beats too.
    public func isAccented(_ beat: Int) -> Bool {
        beatsPerBar > 1 && beat.isMultiple(of: beatsPerBar)
    }

    private enum CodingKeys: String, CodingKey { case bpm, beatsPerBar, volume }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = MetronomeSettings()
        bpm = ((try? c.decodeIfPresent(Int.self, forKey: .bpm)) ?? d.bpm).clamped(to: Self.tempoRange)
        let beats = (try? c.decodeIfPresent(Int.self, forKey: .beatsPerBar)) ?? d.beatsPerBar
        beatsPerBar = Self.beatsPerBarChoices.contains(beats) ? beats : d.beatsPerBar
        volume = ((try? c.decodeIfPresent(Double.self, forKey: .volume)) ?? d.volume).clamped(to: 0...1)
    }
}
