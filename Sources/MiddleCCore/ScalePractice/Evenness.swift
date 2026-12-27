/// How evenly a run of notes was played: compared with the steady pace that fits it best, so no click is needed.
public struct Evenness: Sendable, Equatable {
    /// The average time from one note to the next.
    public let pace: Duration
    /// How far the notes were from that steady pace on average, as a share of the time between two notes: 0 is perfect.
    public let unevenness: Double
    /// The time before each note but the first, as a share of the average.
    public let gaps: [Double]

    /// Nil with fewer than three notes, which can't be uneven, or when they aren't one after another.
    public init?(onsets: [ContinuousClock.Instant]) {
        guard onsets.count >= 3, zip(onsets, onsets.dropFirst()).allSatisfy(<) else { return nil }
        let times = onsets.map { onsets[0].duration(to: $0).seconds }
        let count = Double(times.count)
        let middle = (count - 1) / 2, mean = times.reduce(0, +) / count
        // The straight line through the notes: its slope is the steady pace.
        let slope = times.enumerated().reduce(0) { $0 + (Double($1.offset) - middle) * ($1.element - mean) }
            / times.indices.reduce(0) { $0 + (Double($1) - middle) * (Double($1) - middle) }
        let average = times.last! / (count - 1)
        pace = .seconds(average)
        unevenness = times.enumerated().reduce(0) { $0 + abs($1.element - mean - slope * (Double($1.offset) - middle)) } / count / slope
        gaps = zip(times, times.dropFirst()).map { ($1 - $0) / average }
    }

    public var notesPerSecond: Double { 1 / pace.seconds }

    /// The note that was waited for the longest, if it stands out: often where the thumb goes under.
    public var longestWait: Int? {
        guard let gap = gaps.indices.max(by: { gaps[$0] < gaps[$1] }), gaps[gap] >= 1.35 else { return nil }
        return gap + 1
    }

    public enum Rating: Int, CaseIterable, Sendable, Comparable {
        case uneven, aLittleUneven, even, veryEven

        public var title: String {
            switch self {
            case .uneven: "Uneven"
            case .aLittleUneven: "A little uneven"
            case .even: "Even"
            case .veryEven: "Very even"
            }
        }

        public static func < (a: Rating, b: Rating) -> Bool { a.rawValue < b.rawValue }
    }

    public var rating: Rating {
        switch unevenness {
        case ..<0.06: .veryEven
        case ..<0.12: .even
        case ..<0.22: .aLittleUneven
        default: .uneven
        }
    }
}
