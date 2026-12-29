/// How pairs of eighths are played: evenly, or long-short. It's written the same way; a sign or a word above the music tells.
public enum RhythmFeel: String, CaseIterable, Codable, Sendable {
    case straight, light, swing

    public var title: String {
        switch self {
        case .straight: "Straight"
        case .light: "Light Swing"
        case .swing: "Swing"
        }
    }

    public var isSwung: Bool { self != .straight }

    /// Where the "and" of a beat falls.
    public var offbeat: Double {
        switch self {
        case .straight: 0.5
        case .light: 0.6
        case .swing: 2.0 / 3
        }
    }

    /// The long and the short note as whole numbers: 2 to 1 is a triplet's.
    var ratio: (long: Int, short: Int) {
        switch self {
        case .straight: (1, 1)
        case .light: (3, 2)
        case .swing: (2, 1)
        }
    }

    /// When a written beat is heard: both halves of a beat are stretched or squeezed as a whole.
    public func heard(_ beat: Double) -> Double {
        guard isSwung else { return beat }
        let start = beat.rounded(.down), within = beat - start
        return start + (within <= 0.5 ? within * 2 * offbeat : offbeat + (within - 0.5) * 2 * (1 - offbeat))
    }
}

extension RhythmFigure {
    static let swungPrefix = statsPrefix + "swing:"

    /// It has an eighth off the beat, which is what swing moves.
    public var hasOffbeat: Bool {
        var sixteenth = 0
        return symbols.contains { symbol in
            defer { sixteenth += symbol.length }
            return !symbol.isRest && sixteenth % 4 == 2
        }
    }

    /// Swung, it's a skill of its own, with statistics of its own: `rhythm:swing:eighths`. What swing doesn't change is the same as ever.
    public func statsKey(_ feel: RhythmFeel) -> String {
        feel.isSwung && hasOffbeat ? Self.swungPrefix + rawValue : statsKey
    }

    /// Those that can come up with swing on.
    public static let swung = RhythmLevel.offbeats.figures.filter(\.hasOffbeat)
}

extension RhythmLevel {
    /// There are eighths to swing, and nothing shorter: swung sixteenths are another matter.
    public var canSwing: Bool { self == .eighths || self == .offbeats }
}

extension RhythmRun {
    /// How swung playing leaned.
    public enum SwingLean: Sendable, Equatable {
        /// Nearer to straight than to the swing asked for.
        case tooEven
        /// The short notes came much later than that.
        case tooLate
    }

    /// Where in the beat the notes off the beat came on average; nil without any.
    public var offbeatShare: Double? {
        let shares = zip(pattern.onsets, judge.results).compactMap { beat, result -> Double? in
            guard case .hit(let hit) = result, beat - beat.rounded(.down) == 0.5 else { return nil }
            return pattern.feel.offbeat + hit.offset.seconds / grid.beatDuration.seconds
        }
        return shares.isEmpty ? nil : shares.reduce(0, +) / Double(shares.count)
    }

    public var swingLean: SwingLean? {
        guard pattern.feel.isSwung, let share = offbeatShare else { return nil }
        let offbeat = pattern.feel.offbeat
        if share < (0.5 + offbeat) / 2 { return .tooEven }
        return share > offbeat + 0.1 ? .tooLate : nil
    }
}
