/// Playing freely in a scale: which of its notes were used, and how often something else was. Nothing is scored.
public struct ScaleImprovisation: Sendable, Equatable {
    public let scale: Scale
    /// How often each degree was played.
    public private(set) var counts: [Int]
    public private(set) var outsideCount = 0
    /// The last key played.
    public private(set) var last: Int?

    public init(scale: Scale) {
        self.scale = scale
        counts = Array(repeating: 0, count: scale.type.semitones.count)
    }

    public var noteCount: Int { counts.reduce(0, +) + outsideCount }

    public var shareInScale: Double? {
        noteCount == 0 ? nil : Double(noteCount - outsideCount) / Double(noteCount)
    }

    public mutating func play(_ note: Int) {
        last = note
        if let degree = scale.degree(of: note) { counts[degree] += 1 } else { outsideCount += 1 }
    }
}

extension Scale {
    /// The degree, from 0, of any key; nil outside the scale.
    public func degree(of note: Int) -> Int? {
        type.semitones.firstIndex(of: ((note - tonic.pitchClass) % 12 + 12) % 12)
    }

    /// "1", "♭3", "♯4": each degree compared with the major scale on the same tonic, as chord symbols and jazz players name them.
    public var degreeNames: [String] {
        zip(type.semitones, type.letterSteps).map { semitones, letters in
            switch semitones - ScaleType.major.semitones[letters] {
            case ..<0: "♭\(letters + 1)"
            case 1...: "♯\(letters + 1)"
            default: "\(letters + 1)"
            }
        }
    }
}
