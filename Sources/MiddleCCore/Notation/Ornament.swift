/// A sign over a note that stands for several quick ones.
public enum Ornament: String, CaseIterable, Sendable, Hashable {
    /// To the note above and back, again and again.
    case trill
    /// To the note below and back, once: the zigzag with a line through it.
    case mordent
    /// To the note above and back, once: the zigzag by itself.
    case upperMordent
    /// Above, the note, below, and the note.
    case turn
}

/// How an ornamented key is played, as a list of strikes. There's more than one right way for all of these; this is a usual one.
public struct Decoration: Sendable, Equatable {
    /// Small notes before it.
    public var graces: [Int]
    /// They take next to no time, rather than leaning on the note.
    public var isCrushed: Bool
    public var ornament: Ornament?
    /// Its neighbours in the key.
    public var above: Int, below: Int

    /// A key going down, in ticks from the moment.
    public struct Strike: Sendable, Equatable {
        public var key: Int
        public var start: Double
        public var length: Double
    }

    /// Keys that belong to it besides the written one: in a song, playing them or not is up to the player.
    public var keys: Set<Int> {
        var keys = Set(graces)
        switch ornament {
        case .trill, .upperMordent: keys.insert(above)
        case .mordent: keys.insert(below)
        case .turn: keys.formUnion([above, below])
        case nil: break
        }
        return keys
    }

    /// A quick note: a thirty-second.
    static let quick = 1.5

    public func strikes(_ key: Int, ticks: Int) -> [Strike] {
        let total = Double(ticks)
        var strikes: [Strike] = [], at = 0.0
        func add(_ key: Int, _ length: Double) {
            strikes.append(Strike(key: key, start: at, length: length))
            at += length
        }
        if !graces.isEmpty {
            let each = isCrushed ? min(Self.quick, total / Double(2 * graces.count)) : total / 2 / Double(graces.count)
            for grace in graces { add(grace, each) }
        }
        let left = total - at
        switch ornament {
        case nil: add(key, left)
        case .mordent, .upperMordent:
            let each = min(Self.quick, left / 4)
            add(key, each)
            add(ornament == .mordent ? below : above, each)
            add(key, total - at)
        case .turn:
            let each = min(2 * Self.quick, left / 4)
            for note in [above, key, below] { add(note, each) }
            add(key, total - at)
        case .trill:
            let pairs = max(2, Int(left / (2 * Self.quick)))
            for _ in 0..<pairs {
                add(above, left / Double(2 * pairs))
                add(key, left / Double(2 * pairs))
            }
        }
        return strikes
    }
}

extension Score {
    /// Of the event's highest note; nil when it's played as written.
    func decoration(of event: Event) -> Decoration? {
        guard event.ornament != nil || !event.graces.isEmpty, let main = event.notes.last?.pitch else { return nil }
        return Decoration(graces: event.graces.map(\.pitch.midiNumber), isCrushed: event.hasCrushedGraces, ornament: event.ornament,
                          above: key.neighbour(of: main, steps: 1).midiNumber, below: key.neighbour(of: main, steps: -1).midiNumber)
    }
}

extension KeySignature {
    /// The next letter up or down, with the sign it has in this key. Around a note that isn't in the key it can come out more than two
    /// semitones away; then it's a whole step.
    public func neighbour(of pitch: SpelledPitch, steps: Int) -> SpelledPitch {
        let natural = pitch.natural(offsetBy: steps)
        let next = SpelledPitch(natural.letter, accidental(for: natural.letter), octave: natural.octave)
        let distance = (next.midiNumber - pitch.midiNumber) * steps
        return (1...2).contains(distance) ? next : SpelledPitch(midi: pitch.midiNumber + 2 * steps, preferring: steps > 0 ? .sharp : .flat)
    }
}
