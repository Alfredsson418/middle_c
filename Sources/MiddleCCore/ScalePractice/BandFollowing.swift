/// Finds the chord in what's being played, for a band that goes along with it.
public struct ChordListener: Sendable, Equatable {
    public private(set) var chord: Chord?
    /// The keys that made it.
    private var keys: Set<UInt8> = []
    private var since: ContinuousClock.Instant?

    /// A hand's reach from the lowest key: what's further up is a melody.
    static let reach: UInt8 = 14
    /// Keys of one chord can come this far apart.
    static let gathering: Duration = .milliseconds(150)

    public init() {}

    /// The chord after a key went down or came up. It stays until there's another one, also with nothing held.
    /// A chord takes three notes; fewer are a melody.
    public mutating func hear(_ held: Set<UInt8>, at time: ContinuousClock.Instant) {
        guard let lowest = held.min() else { return keys = [] }
        let hand = held.filter { $0 - lowest <= Self.reach }
        // Notes added to a chord that's still held are played over it.
        if !keys.isEmpty, keys.isSubset(of: held), let since, since.duration(to: time) > Self.gathering { return }
        guard case .chord(let found, _) = ChordAnalyzer.analyze(hand) else { return }
        // Letting go of a few keys is no new chord.
        if hand.isSubset(of: keys) { return }
        if keys.isEmpty || !keys.isSubset(of: hand) { since = time }
        keys = hand
        chord = found
    }
}

extension Chord {
    /// As one of the kinds the app teaches; nil for the few it doesn't.
    public var spelled: SpelledChord? {
        ChordQuality.allCases.first { Set($0.template.tones.map { $0.semitones % 12 }) == template.intervals }.map { SpelledChord(root: root, quality: $0) }
    }

    /// Its bass notes, from F1 up. What the chord doesn't have (a sus4 has no third) is the fifth instead.
    func bassNote(_ tone: BandPatterns.BassTone) -> Int {
        let low = 29 + (rootPitchClass - 5 + 12) % 12, has = template.intervals
        let fifth = has.contains(7) ? 7 : has.contains(6) ? 6 : has.contains(8) ? 8 : 7
        return switch tone {
        case .root: low
        case .third: low + (has.contains(4) ? 4 : has.contains(3) ? 3 : fifth)
        case .fifth: low + fifth
        case .octave: low + 12
        }
    }
}

/// A bass that plays the style's pattern on whatever chord the player is on. It's decided note by note, just ahead of time. A
/// chord that comes a little late, as they do, moves the note that's sounding. Beats count from the first one, and don't go round.
public struct BassFollower: Sendable {
    public struct Event: Sendable, Equatable {
        /// When it's due; at once if that has been.
        public var beat: Double
        public var note: Int
        /// 0 lets go.
        public var velocity: Int
    }

    private struct Hit {
        var start: Double
        var end: Double
        var tone: BandPatterns.BassTone
        var velocity: Int
        var note: Int?
        var isEnding = false
    }

    private let tune: BandTune
    private var chord: Chord?
    private var bar = 0
    /// Started, or about to.
    private var hits: [Hit] = []
    /// The rest of the bar.
    private var waiting: [Hit] = []

    public init(_ tune: BandTune, chord: Chord? = nil) {
        self.tune = tune
        self.chord = chord
    }

    /// What's due before `horizon`.
    public mutating func advance(to now: Double, horizon: Double) -> [Event] {
        var events: [Event] = []
        while true {
            if waiting.isEmpty {
                guard Double(bar * tune.beatsPerBar) < horizon else { break }
                waiting = tune.bassHits(bar: bar % tune.chords.count).map {
                    let start = Double(bar * tune.beatsPerBar) + $0.beat
                    return Hit(start: start, end: start + $0.length, tone: $0.tone, velocity: $0.velocity)
                }
                bar += 1
            }
            guard let next = waiting.first, next.start < horizon else { break }
            waiting.removeFirst()
            // Nothing is caught up on after a pause.
            guard next.end > now else { continue }
            var hit = next
            hit.note = chord?.bassNote(hit.tone)
            if let note = hit.note { events.append(Event(beat: hit.start, note: note, velocity: hit.velocity)) }
            hits.append(hit)
        }
        for index in hits.indices where hits[index].end < horizon && !hits[index].isEnding {
            hits[index].isEnding = true
            if let note = hits[index].note { events.append(Event(beat: hits[index].end, note: note, velocity: 0)) }
        }
        hits.removeAll { $0.end <= now }
        return events.enumerated().sorted { ($0.element.beat, $0.element.velocity == 0 ? 0 : 1, $0.offset) < ($1.element.beat, $1.element.velocity == 0 ? 0 : 1, $1.offset) }
            .map(\.element)
    }

    /// Another chord: the note that's sounding goes along, and so does one that's already been sent ahead.
    public mutating func change(to new: Chord, at now: Double) -> [Event] {
        chord = new
        var events: [Event] = []
        for index in hits.indices where hits[index].end - now > 0.1 {
            let note = new.bassNote(hits[index].tone), old = hits[index].note, time = max(now, hits[index].start)
            guard note != old else { continue }
            if let old { events.append(Event(beat: time, note: old, velocity: 0)) }
            events.append(Event(beat: time, note: note, velocity: hits[index].velocity))
            hits[index].note = note
            hits[index].isEnding = false
        }
        return events
    }
}
