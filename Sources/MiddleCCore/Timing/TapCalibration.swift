/// Measures how far from the click someone's taps land when they tap along, so the constant part (Bluetooth headphones
/// add a delay the Mac can't fully report; keyboards add a little) can be taken out of the judging.
///
/// Pure: feed it each tap with the beat grid at that moment.
public struct TapCalibration: Sendable, Equatable {
    public enum Outcome: Sendable, Equatable {
        /// Positive: taps land after the click.
        case offset(milliseconds: Int)
        /// The taps were too far apart to say.
        case uneven
    }

    /// Slow enough that a tap long after its click still belongs to it.
    public static let bpm = 80
    /// The first taps are for finding the beat.
    public static let warmUpTaps = 4
    public static let measuredTaps = 12
    /// Offsets that can be kept.
    public static let range = -150...500
    /// The taps' typical distance from their median may be this much at most.
    static let allowedSpread = 0.04

    public private(set) var tapCount = 0
    /// In seconds, after the warm-up.
    private var offsets: [Double] = []

    public init() {}

    public var isComplete: Bool { offsets.count >= Self.measuredTaps }
    public static var totalTaps: Int { warmUpTaps + measuredTaps }

    public mutating func handle(noteOnAt time: ContinuousClock.Instant, grid: BeatGrid) {
        guard !isComplete else { return }
        let beat = grid.beat(at: time)
        let duration = 60 / grid.bpm
        // A delay is far likelier than tapping early, so a tap counts for the click up to 4/5 of a beat before it.
        let nearest = (beat + 0.2).rounded(.down)
        guard nearest >= 0 else { return }
        tapCount += 1
        if tapCount > Self.warmUpTaps { offsets.append((beat - nearest) * duration) }
    }

    /// Nil until there are enough taps. The median, so a stray tap doesn't matter.
    public var outcome: Outcome? {
        guard isComplete else { return nil }
        let median = Self.median(offsets)
        let spread = Self.median(offsets.map { abs($0 - median) })
        guard spread <= Self.allowedSpread else { return .uneven }
        return .offset(milliseconds: Int((median * 1000).rounded()).clamped(to: Self.range))
    }

    private static func median(_ values: [Double]) -> Double {
        let sorted = values.sorted(), middle = sorted.count / 2
        return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
    }
}
