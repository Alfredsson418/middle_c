/// A short phrase in a scale, one bar long, that's played to you to be played back.
public struct CallPhrase: Sendable, Hashable {
    public var notes: [Int]
    /// When each note starts, in beats from the start of the bar.
    public var beats: [Double]

    public static let lengths = 2...6
    /// Notes start before this beat, so there's time to see how the answer went before the next bar.
    static let lastStart = 3.0

    /// Whole beats at first, then with "ands". Each row is the first note's beat, the second's…
    private static func rhythms(_ length: Int) -> [[Double]] {
        switch length {
        case ...2: [[0, 1], [0, 2]]
        case 3: [[0, 1, 2]]
        case 4: [[0, 1, 1.5, 2], [0, 0.5, 1, 2], [0, 1, 2, 2.5]]
        case 5: [[0, 0.5, 1, 1.5, 2], [0, 1, 1.5, 2, 2.5], [0, 0.5, 1, 2, 2.5]]
        default: [[0, 0.5, 1, 1.5, 2, 2.5]]
        }
    }

    /// The scale's keys over an octave from its tonic, which is within a few keys of middle C.
    static func ladder(_ scale: Scale) -> [Int] {
        let tonic = 55 + (scale.tonic.pitchClass - 7 + 12) % 12
        return scale.type.semitones.map { tonic + $0 } + [tonic + 12]
    }

    /// Mostly steps, starting and ending where the scale is at rest. Short ones stay under one hand.
    public static func make(in scale: Scale, length: Int, style: BandStyle, using rng: inout some RandomNumberGenerator) -> CallPhrase {
        let length = length.clamped(to: lengths)
        let ladder = ladder(scale)
        let top = length <= 3 ? min(4, ladder.count - 1) : ladder.count - 1
        let restful = [0, 2, 4].filter { $0 <= top }
        var steps = [restful.randomElement(using: &rng)!]
        while steps.count < length {
            let size = Int.random(in: 0..<10, using: &rng) < 8 ? 1 : 2
            let way = Bool.random(using: &rng) ? size : -size
            let next = steps.last! + way
            steps.append((0...top).contains(next) ? next : steps.last! - way)
        }
        if length > 2, !restful.contains(steps[length - 1]) {
            // A step to where it's at rest, but not onto the note before it.
            let near = [steps[length - 1] - 1, steps[length - 1] + 1].filter { restful.contains($0) && $0 != steps[length - 2] }
            if let end = near.randomElement(using: &rng) { steps[length - 1] = end }
        }
        let beats = rhythms(length).randomElement(using: &rng)!.map { beat in
            beat.rounded(.down) == beat ? beat : beat.rounded(.down) + style.swing
        }
        return CallPhrase(notes: steps.map { ladder[$0] }, beats: beats)
    }

    /// For the band to play.
    public var bandNotes: [BandNote] {
        notes.indices.map { index in
            let end = index + 1 < notes.count ? min(beats[index + 1], beats[index] + 1) : beats[index] + 1
            return BandNote(part: .lead, beat: beats[index], length: (end - beats[index]) * 0.9, note: notes[index], velocity: index == 0 ? 104 : 96)
        }
    }

    /// The note sounding at a beat of the bar.
    public func note(at beat: Double) -> Int? {
        bandNotes.last { $0.beat <= beat && beat < $0.beat + $0.length }?.note
    }
}

/// Call and response: a phrase is played, and you play it back in the next bar while the band goes on. Two in a row make the
/// phrases longer. A phrase that wasn't found comes again, with more help each time, and never too often.
public struct CallAndResponse: Sendable, Equatable {
    public enum Outcome: Sendable, Equatable {
        /// Every note and nothing else; and whether it was with the beat.
        case clean(inTime: Bool)
        /// Every note in the end, with others among them.
        case found
        /// So many of them.
        case partly(Int)
        /// Nothing was played: maybe just listening.
        case silent
    }

    public let scale: Scale
    public let style: BandStyle
    public private(set) var length: Int
    /// The one being asked.
    public private(set) var phrase: CallPhrase
    /// The one after it, known early so its sound can be ready.
    public private(set) var upNext: CallPhrase
    /// How many of its notes have been found, in this answer.
    public private(set) var found = 0
    /// Answers to this phrase that didn't get there.
    public private(set) var misses = 0
    public private(set) var last: Outcome?
    /// Phrases played back, and how many of them in a row.
    public private(set) var answered = 0
    public private(set) var streak = 0

    private var extras = 0
    private var offsets: [Double] = []
    private var cleanAtLength = 0

    /// Then it's time for another one.
    static let patience = 4

    public init(scale: Scale, style: BandStyle, length: Int = CallPhrase.lengths.lowerBound, using rng: inout some RandomNumberGenerator) {
        self.scale = scale
        self.style = style
        self.length = length.clamped(to: CallPhrase.lengths)
        phrase = .make(in: scale, length: self.length, style: style, using: &rng)
        upNext = phrase
        upNext = another(using: &rng)
    }

    /// From the second miss on, the keys are shown as they're played.
    public var showsKeys: Bool { misses > 1 }

    /// The start of an answer.
    public mutating func begin() {
        found = 0
        extras = 0
        offsets = []
    }

    /// A key, at a beat of the answer's bar. In any octave: the ear is asked, not the hand.
    public mutating func play(_ note: Int, atBeat beat: Double) {
        guard found < phrase.notes.count, (note - phrase.notes[found]).isMultiple(of: 12) else {
            extras += 1
            return
        }
        offsets.append(abs(beat - phrase.beats[found]))
        found += 1
    }

    /// The end of the answer. `tolerance` is in beats. Decides what's asked next.
    public mutating func finish(tolerance: Double, using rng: inout some RandomNumberGenerator) -> Outcome {
        let outcome: Outcome = if found == phrase.notes.count {
            extras == 0 ? .clean(inTime: offsets.allSatisfy { $0 <= tolerance }) : .found
        } else {
            found == 0 && extras == 0 ? .silent : .partly(found)
        }
        last = outcome
        switch outcome {
        case .clean:
            answered += 1
            streak += 1
            cleanAtLength += 1
            if cleanAtLength == 2, length < CallPhrase.lengths.upperBound {
                length += 1
                cleanAtLength = 0
            }
            goOn(using: &rng)
        case .found:
            answered += 1
            streak += 1
            cleanAtLength = 0
            goOn(using: &rng)
        case .partly:
            streak = 0
            cleanAtLength = 0
            misses += 1
            if misses == Self.patience {
                length = max(CallPhrase.lengths.lowerBound, length - 1)
                upNext = another(using: &rng)
                goOn(using: &rng)
            }
        case .silent: break
        }
        return outcome
    }

    private mutating func goOn(using rng: inout some RandomNumberGenerator) {
        phrase = upNext
        misses = 0
        upNext = another(using: &rng)
    }

    private func another(using rng: inout some RandomNumberGenerator) -> CallPhrase {
        for _ in 0..<20 {
            let new = CallPhrase.make(in: scale, length: length, style: style, using: &rng)
            if new.notes != phrase.notes { return new }
        }
        return .make(in: scale, length: length, style: style, using: &rng)
    }
}
