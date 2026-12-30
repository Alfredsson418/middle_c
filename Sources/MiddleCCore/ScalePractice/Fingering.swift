/// What's played on the notes of a scale. Raw values are in stats keys: don't rename.
public enum RunFigure: String, CaseIterable, Codable, Sendable {
    case scale, arpeggio
    /// The triad and its inversions, one note at a time.
    case brokenChords = "broken"
    /// For one hand: two notes at once, or the same key three times.
    case thirds, octaves, repeated

    public var title: String {
        switch self {
        case .scale: "Scales"
        case .arpeggio: "Arpeggios"
        case .brokenChords: "Broken Chords"
        case .thirds: "Thirds"
        case .octaves: "Octaves"
        case .repeated: "Repeated Notes"
        }
    }

    /// Made of a scale's notes rather than a chord's.
    public var isScale: Bool { self != .arpeggio && self != .brokenChords }
    /// Two keys at once in one hand.
    public var isDoubled: Bool { self == .thirds || self == .octaves }
    public var isForOneHand: Bool { isDoubled || self == .repeated }
    /// How often each key is played.
    public var times: Int { self == .repeated ? 3 : 1 }

    public var allowedHands: [RunHands] { isForOneHand ? [.right, .left] : RunHands.allCases }
}

/// Raw values are in stats keys: don't rename.
public enum RunHands: String, CaseIterable, Codable, Sendable {
    case right, left, both

    public var title: String {
        switch self {
        case .right: "Right Hand"
        case .left: "Left Hand"
        case .both: "Both Hands"
        }
    }
}

/// The usual fingers for scales, arpeggios and broken chords: the thumb on white keys, and the same finger on the same key in every octave.
/// Only for the scales that have a usual fingering; there are other good ones.
public enum RunFingering {
    /// One octave from the tonic, the first note, and the very last one at the top.
    private struct Pattern {
        /// Fingers from the tonic up, as they're used in every octave after the first.
        let cycle: [Int]
        /// The first note, where nothing comes before it.
        let first: Int
        /// The top note, where nothing comes after it.
        let top: Int

        init(_ cycle: [Int], first: Int? = nil, top: Int? = nil) {
            self.cycle = cycle
            self.first = first ?? cycle[0]
            self.top = top ?? cycle[0]
        }

        func fingers(octaves: Int) -> [Int] {
            var fingers = Array(repeatElement(cycle, count: octaves).joined()) + [top]
            fingers[0] = first
            return fingers
        }
    }

    /// For the notes on the way up; they're the same coming down. Nil without a usual fingering.
    public static func fingers(_ figure: RunFigure, _ scale: Scale, isLeft: Bool, octaves: Int) -> [Int]? {
        guard let isMinor = scale.type.isMinorKey else { return nil }
        let tonic = scale.tonic.pitchClass
        switch figure {
        case .scale:
            // Its seventh is a black key, where the harmonic minor has a white one for the thumb.
            if isLeft, tonic == 8, scale.type == .naturalMinor { return Pattern([3, 2, 1, 3, 2, 1, 4]).fingers(octaves: octaves) }
            // Its sixth is black, where the other minors have a white one for the thumb.
            if !isLeft, tonic == 1 || tonic == 6, scale.type == .melodicMinor { return Pattern([2, 3, 1, 2, 3, 4, 1]).fingers(octaves: octaves) }
            return Self.scale(tonic, isMinor: isMinor, isLeft: isLeft).fingers(octaves: octaves)
        case .arpeggio: return arpeggio(tonic, isMinor: isMinor, isLeft: isLeft).fingers(octaves: octaves)
        case .brokenChords:
            // Root position, first and second inversion.
            let shapes = isLeft ? [[5, 3, 1], [5, 3, 1], [5, 2, 1]] : [[1, 3, 5], [1, 2, 5], [1, 3, 5]]
            return (0...3 * octaves).flatMap { shapes[$0 % 3] }
        case .thirds: return thirds(scale, isLeft: isLeft)?.map(\.lower)
        // The 4th finger on a black key is easier for many hands.
        case .octaves: return Array(repeating: isLeft ? 5 : 1, count: 8)
        case .repeated: return nil
        }
    }

    /// For the upper of two notes.
    public static func upperFingers(_ figure: RunFigure, _ scale: Scale, isLeft: Bool) -> [Int]? {
        switch figure {
        case .thirds: thirds(scale, isLeft: isLeft)?.map(\.upper)
        case .octaves: scale.type.isMinorKey == nil ? nil : Array(repeating: isLeft ? 1 : 5, count: 8)
        default: nil
        }
    }

    /// 1 and 3, 2 and 4, 3 and 5, and the hand moves on: over three thirds, two and three. Only where that leaves the thumb on white keys.
    private static func thirds(_ scale: Scale, isLeft: Bool) -> [(lower: Int, upper: Int)]? {
        guard scale.type.isMinorKey != nil, let names = scale.notes, names.count == 7 else { return nil }
        let shape = isLeft ? [(5, 3), (4, 2), (3, 1), (4, 2), (3, 1), (5, 3), (4, 2), (3, 1)] : [(1, 3), (2, 4), (3, 5), (1, 3), (2, 4), (1, 3), (2, 4), (3, 5)]
        let black: Set = [1, 3, 6, 8, 10]
        let isPlayable = shape.enumerated().allSatisfy { index, fingers in
            let thumb = isLeft ? names[(index + 2) % 7] : names[index % 7]
            return (isLeft ? fingers.1 : fingers.0) != 1 || !black.contains(thumb.pitchClass)
        }
        return isPlayable ? shape.map { (lower: $0.0, upper: $0.1) } : nil
    }

    private static func scale(_ tonic: Int, isMinor: Bool, isLeft: Bool) -> Pattern {
        if isLeft {
            switch tonic {
            case 11: return Pattern([1, 3, 2, 1, 4, 3, 2], first: 4, top: 1)
            case 6: return Pattern([4, 3, 2, 1, 3, 2, 1])
            case 3 where isMinor, 10 where isMinor:
                return tonic == 3 ? Pattern([2, 1, 4, 3, 2, 1, 3]) : Pattern([2, 1, 3, 2, 1, 4, 3])
            case 1, 3, 8, 10: return Pattern([3, 2, 1, 4, 3, 2, 1])
            default: return Pattern([1, 4, 3, 2, 1, 3, 2], first: 5, top: 1)
            }
        }
        switch tonic {
        case 5: return Pattern([1, 2, 3, 4, 1, 2, 3], top: 4)
        case 10: return Pattern([4, 1, 2, 3, 1, 2, 3], first: 2, top: 4)
        case 3: return Pattern([3, 1, 2, 3, 4, 1, 2])
        case 1 where !isMinor: return Pattern([2, 3, 1, 2, 3, 4, 1])
        case 6 where !isMinor: return Pattern([2, 3, 4, 1, 2, 3, 1])
        case 1, 6, 8: return Pattern([3, 4, 1, 2, 3, 1, 2])
        default: return Pattern([1, 2, 3, 1, 2, 3, 4], top: 5)
        }
    }

    private static func arpeggio(_ tonic: Int, isMinor: Bool, isLeft: Bool) -> Pattern {
        let isBlack = [1, 3, 6, 8, 10].contains(tonic)
        // Only black keys: as if they were all white.
        let isAllBlack = tonic == 6 && !isMinor || tonic == 3 && isMinor
        guard isBlack, !isAllBlack else {
            if !isLeft { return Pattern([1, 2, 3], top: 5) }
            // A wide gap up to a black key suits the 3rd finger.
            let widens = !isMinor && [2, 4, 6, 9, 11].contains(tonic)
            return Pattern([1, widens ? 3 : 4, 2], first: 5, top: 1)
        }
        // B♭ has its thumb on the fifth or the third, the others where the only white key is.
        if tonic == 10 { return isLeft ? Pattern([3, 2, 1]) : isMinor ? Pattern([2, 3, 1]) : Pattern([4, 1, 2], first: 2, top: 4) }
        return isLeft ? Pattern([2, 1, 4]) : Pattern([4, 1, 2], first: 2, top: 4)
    }
}

extension ScaleType {
    /// Nil for scales that aren't a major or minor key's.
    var isMinorKey: Bool? {
        switch self {
        case .major: false
        case .naturalMinor, .harmonicMinor, .melodicMinor: true
        default: nil
        }
    }
}
