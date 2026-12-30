import Foundation

/// A way to join notes to each other, with the fingers or with the pedal.
public enum Joining: String, CaseIterable, Codable, Sendable {
    case legato, staccato, slurs, mixed
    case ring, changes, bass

    public var title: String {
        switch self {
        case .legato: "Legato"
        case .staccato: "Staccato"
        case .slurs: "Slurs of Two"
        case .mixed: "Joined, Then Short"
        case .ring: "One Long Pedal"
        case .changes: "Changing the Pedal"
        case .bass: "Bass, Then Chord"
        }
    }

    public var instruction: String {
        switch self {
        case .legato: "Let go of each key just as the next one goes down"
        case .staccato: "Let go of each key at once, with air between the notes"
        case .slurs: "Join two notes, lift, and join the next two"
        case .mixed: "Join the first half, and play the second half short"
        case .ring: "Press the pedal with the first note, let every key go, and keep the sound"
        case .changes: "Pedal up as each chord goes down, and down again while you hold it"
        case .bass: "Catch the bass note with the pedal, then reach for its chord"
        }
    }

    public var usesPedal: Bool { [.ring, .changes, .bass].contains(self) }

    /// What to play, white keys only. A list of harmonies, each a row of steps, each the keys of one moment. Without pedal a line is one
    /// harmony of single notes.
    var lines: [[[[Int]]]] {
        func line(_ keys: Int...) -> [[[Int]]] { [keys.map { [$0] }] }
        return switch self {
        case .legato: [line(60, 62, 64, 65, 67), line(67, 65, 64, 62, 60), line(60, 64, 62, 65, 64, 67)]
        case .staccato: [line(60, 62, 64, 65, 67), line(67, 64, 67, 64, 60), line(60, 60, 64, 64, 67, 67)]
        case .slurs: [line(64, 62, 65, 64, 67, 65), line(67, 65, 65, 64, 64, 62), line(60, 64, 62, 65, 64, 67)]
        case .mixed: [line(60, 62, 64, 65, 67, 65, 64, 62), line(67, 65, 64, 62, 60, 62, 64, 60)]
        case .ring: [line(60, 64, 67, 72), line(57, 60, 64, 69), line(55, 59, 62, 67)]
        case .changes: [[[[60, 64, 67]], [[60, 65, 69]], [[59, 62, 67]], [[60, 64, 67]]],
                        [[[57, 60, 64]], [[57, 60, 65]], [[55, 60, 64]], [[55, 59, 62]]]]
        case .bass: [[[[48], [60, 64, 67]], [[53], [60, 65, 69]], [[55], [59, 62, 67]]],
                     [[[45], [57, 60, 64]], [[50], [57, 62, 65]], [[45], [57, 60, 64]]]]
        }
    }

    /// Whether a note is joined to the one after it, in a line of so many.
    func joins(_ index: Int, of count: Int) -> Bool {
        switch self {
        case .legato: true
        case .slurs: index.isMultiple(of: 2)
        case .mixed: index < count / 2 - 1
        case .staccato, .ring, .changes, .bass: false
        }
    }

    /// Whether a note is short, rather than only let go before the next.
    func isShort(_ index: Int, of count: Int) -> Bool { self == .staccato || self == .mixed && index >= count / 2 }
}

/// A line to join. Stats are per way of joining (`connection:legato`), whichever line it was.
public struct ConnectionItem: QuizItem {
    public static let mode = "connection"

    public var joining: Joining
    var line: Int

    public init(_ joining: Joining, line: Int = 0) {
        self.joining = joining
        self.line = line % joining.lines.count
    }

    var harmonies: [[[Int]]] { joining.lines[line] }
    /// The keys of each moment.
    public var steps: [[Int]] { harmonies.flatMap { $0 } }
    /// The moments where the harmony changes, and the pedal with it.
    public var harmonyStarts: [Int] {
        harmonies.dropLast().reduce(into: [0]) { $0.append($0.last! + $1.count) }
    }

    public var statsKey: String { "\(Self.mode):\(joining.rawValue)" }
    public var pitch: SpelledPitch { SpelledPitch(midi: steps[0][0]) }
    public var timedNoteCount: Int { steps.count }
    /// Speed isn't what this is about.
    public func statsTime(responseTime: Duration, onsets: [ContinuousClock.Instant]) -> Duration? { nil }
    /// A line in any octave; chords where they're shown.
    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer {
        joining.usesPedal ? .groups(steps) : .run(steps.map { $0[0] })
    }

    /// How it could be played: to look at, to listen to, and to test with.
    public var example: ConnectionTake {
        let steps = steps, starts = harmonyStarts, beat = joining == .changes ? 1.2 : 0.6
        var take = ConnectionTake()
        for (index, keys) in steps.enumerated() {
            let on = Double(index) * beat
            let length = switch joining {
            case .ring, .bass: beat * 0.6
            case .changes: beat * 0.92
            default: joining.joins(index, of: steps.count) && index < steps.count - 1 ? beat + 0.03 : joining.isShort(index, of: steps.count) ? beat * 0.35 : beat * 0.75
            }
            take.notes += keys.map { .init(key: $0, step: index, on: on, off: on + length) }
        }
        guard joining.usesPedal else { return take }
        let end = Double(steps.count) * beat + 0.4
        for (index, start) in starts.enumerated() {
            let up = starts.indices.contains(index + 1) ? Double(starts[index + 1]) * beat + 0.03 : end
            take.pedal.append(.init(down: Double(start) * beat + (index == 0 ? 0.05 : 0.15), up: up))
        }
        return take
    }
}

extension ConnectionItem: HintingItem {
    public func hint(_ miss: Miss) -> String {
        let keys = steps[min(miss.position, steps.count - 1)]
        let nearest = keys.min { abs($0 - miss.key) < abs($1 - miss.key) } ?? keys[0]
        let hint = NoteHint(SpelledPitch(midi: nearest), played: miss.key, anyOctave: !joining.usesPedal)
        return miss.isShown ? hint.answer(nil) : hint.onTheStaff(nil)
    }
}

/// When keys and pedal went down and came up, in seconds from the first note.
public struct ConnectionTake: Sendable, Equatable {
    public struct Note: Sendable, Equatable {
        public var key: Int
        /// Which moment of the item it belongs to.
        public var step: Int
        public var on: Double
        /// Nil while it's held.
        public var off: Double?
    }

    public struct Pedal: Sendable, Equatable {
        public var down: Double
        public var up: Double?
    }

    public var notes: [Note] = []
    public var pedal: [Pedal] = []

    public init() {}

    public var end: Double { (notes.map { $0.off ?? $0.on } + pedal.map { $0.up ?? $0.down }).max() ?? 0 }
}

/// Takes in keys and pedal as they're played, until the line is over and everything has been let go.
public struct ConnectionRecorder: Sendable {
    public enum Outcome: Sendable, Equatable { case right, wrong, ignored }

    public let item: ConnectionItem
    public private(set) var judge: AnswerJudge
    private var start: ContinuousClock.Instant?
    private var recorded = ConnectionTake()
    private var pedalDownAt: ContinuousClock.Instant?

    /// `pedalDownAt`: when it went down, if it's down already.
    public init(_ item: ConnectionItem, pedalDownAt: ContinuousClock.Instant? = nil) {
        self.item = item
        self.pedalDownAt = pedalDownAt
        judge = AnswerJudge(item.expectation(acceptAnyOctave: true))
    }

    public var take: ConnectionTake {
        var take = recorded
        if let pedalDownAt, let start { take.pedal.append(.init(down: start.duration(to: pedalDownAt).seconds, up: nil)) }
        return take
    }

    public var hasBegun: Bool { start != nil }
    /// Every note was played.
    public var hasAllNotes: Bool { judge.isFinished }
    private var isHolding: Bool { recorded.notes.contains { $0.off == nil } }
    /// All played, and hands and foot off again.
    public var isOver: Bool { hasAllNotes && !isHolding && (!item.joining.usesPedal || pedalDownAt == nil) }
    /// Only the pedal is left to let go.
    public var waitsForPedal: Bool { hasAllNotes && !isHolding && !isOver }

    public mutating func handle(_ event: NoteEvent) -> Outcome {
        let key = Int(event.midiNote)
        guard event.isNoteOn else {
            guard let start, let index = recorded.notes.lastIndex(where: { $0.key == key && $0.off == nil }) else { return .ignored }
            recorded.notes[index].off = start.duration(to: event.timestamp).seconds
            return .ignored
        }
        guard !judge.isFinished else { return .ignored }
        let step = judge.progress
        switch judge.handle(noteOn: key) {
        case .step(_, correct: false): return .wrong
        case .pending: return .ignored
        case .step, .finished:
            let first = start ?? event.timestamp
            start = first
            recorded.notes.append(.init(key: key, step: step, on: first.duration(to: event.timestamp).seconds, off: nil))
            return .right
        }
    }

    public mutating func handle(_ event: PedalEvent) {
        if event.isDown {
            if pedalDownAt == nil { pedalDownAt = event.timestamp }
        } else if let down = pedalDownAt {
            pedalDownAt = nil
            // Before the first note it has nothing to hold.
            if let start { recorded.pedal.append(.init(down: start.duration(to: down).seconds, up: start.duration(to: event.timestamp).seconds)) }
        }
    }

    public var reading: ConnectionReading { ConnectionReading(item, take, except: judge.missedAt) }
}

/// What a take sounded like: whether the notes were joined as asked, and in words what to try if they weren't.
public struct ConnectionReading: Sendable, Equatable {
    public let isRight: Bool
    public let text: String

    /// `missed`: steps where another key came first. The time lost there says nothing about the touch.
    public init(_ item: ConnectionItem, _ take: ConnectionTake, except missed: Set<Int> = []) {
        (isRight, text) = item.joining.usesPedal ? Self.pedalled(item, take) : Self.fingered(item, take, missed)
    }

    /// Shorter than this, a gap isn't heard as one.
    static let gap = 0.045
    /// Keys may overlap a little. More than this, and it's two notes together.
    private static func overlap(_ step: Double) -> Double { max(0.13, step * 0.5) }
    /// Of the time to the next note, how long a short one may be held.
    private static let shortShare = 0.6
    /// With the pedal up and the keys let go for longer than this, there's a hole in the sound.
    static let hole = 0.07
    /// The old harmony may ring this far into the new one.
    static let blur = 0.3

    private static func ordinal(_ index: Int) -> String { ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth"][min(index, 7)] }

    private static func fingered(_ item: ConnectionItem, _ take: ConnectionTake, _ missed: Set<Int>) -> (Bool, String) {
        let notes = take.notes.sorted { $0.step < $1.step }, count = item.steps.count, joining = item.joining
        guard notes.count == count else { return (false, "Play every note once.") }
        let steps = zip(notes, notes.dropFirst()).map { $1.on - $0.on }
        let usual = steps.sorted()[steps.count / 2]
        for index in 0..<count - 1 where !missed.contains(index + 1) {
            let held = (notes[index].off ?? .infinity) - notes[index].on, silence = steps[index] - held
            let next = ordinal(index + 1)
            if joining.joins(index, of: count) {
                if silence > gap { return (false, "There was a gap before the \(next) note. Hold on until the next key is down.") }
                if -silence > overlap(steps[index]) { return (false, "The \(ordinal(index)) note rang on into the \(next). Let it go as soon as the next key is down.") }
            } else if joining.isShort(index, of: count) {
                if held > steps[index] * shortShare { return (false, "The \(ordinal(index)) note was held too long to be short. Let the key come straight up again.") }
            } else if silence < gap {
                return (false, "The \(ordinal(index)) and \(next) notes ran together. Lift the hand between them.")
            }
        }
        if joining.isShort(count - 1, of: count), (notes[count - 1].off ?? .infinity) - notes[count - 1].on > max(0.2, usual * shortShare) {
            return (false, "Nearly. Let the last note be short too.")
        }
        return switch joining {
        case .legato: (true, "Joined all the way")
        case .staccato: (true, "Short and light")
        case .slurs: (true, "Two and two, with a breath between")
        default: (true, "Joined, and then short")
        }
    }

    private static func pedalled(_ item: ConnectionItem, _ take: ConnectionTake) -> (Bool, String) {
        let starts = item.harmonyStarts, count = item.steps.count
        guard !take.pedal.isEmpty else { return (false, "The pedal wasn’t used. It’s the right one of the three, and ⇧ on the Mac’s keyboard.") }
        let what = item.joining == .bass ? "bass note" : item.joining == .ring ? "note" : "chord"
        /// Which time the pedal was down held each harmony.
        var caught: [Int] = []
        for (index, first) in starts.enumerated() {
            let steps = first..<(starts.indices.contains(index + 1) ? starts[index + 1] : count)
            let own = take.notes.filter { steps.contains($0.step) }
            guard let begin = own.map(\.on).min(), let last = own.map(\.on).max(),
                  // The first key let go is what the pedal has to be there for.
                  let release = own.filter({ $0.step == first }).compactMap(\.off).min() else { return (false, "Play every \(what).") }
            // Fingers that hold on to the next harmony, or to the end, do the pedal's work: it may come up before them.
            let next = take.notes.filter { $0.step >= steps.upperBound }.map(\.on).min()
            let isHeldByHand = release >= (next.map { $0 - hole } ?? last)
            guard let hold = take.pedal.lastIndex(where: {
                $0.down <= release + 0.02 && ($0.up ?? .infinity) >= (isHeldByHand ? begin : max(last, release) - 0.02)
            }) else {
                if take.pedal.contains(where: { $0.down <= release + 0.02 && ($0.up ?? .infinity) > begin + blur }) {
                    return (false, "The pedal came up too soon. Keep it down until the \(item.joining == .ring ? "last note has sounded" : "next \(what)").")
                }
                return (false, "The \(ordinal(index)) \(what) wasn’t caught. Press the pedal while its keys are still down.")
            }
            if let before = caught.last {
                if before == hold { return (false, "The pedal stayed down, so the \(ordinal(index - 1)) and \(ordinal(index)) harmonies ran together. Let it up with the new \(what).") }
                let old = take.notes.filter { $0.step < first }
                let up = take.pedal[before].up ?? .infinity, down = take.pedal[hold].down, oldKeys = old.compactMap(\.off).max() ?? begin
                if up > begin + blur { return (false, "The pedal came up late, so the old harmony rang into the \(ordinal(index)) \(what). Let it up as the keys go down.") }
                if max(up, oldKeys) < begin - hole { return (false, "The sound stopped before the \(ordinal(index)) \(what). Lift the pedal with it, not before.") }
                let shared = Set(own.map(\.key))
                if old.contains(where: { !shared.contains($0.key) && ($0.off ?? .infinity) > down + 0.02 }) {
                    return (false, "The pedal went down again while old keys were still held. Let go of them first.")
                }
            }
            caught.append(hold)
        }
        return switch item.joining {
        case .ring: (true, "Every note rang on")
        case .bass: (true, "Each bass note held under its chord")
        default: (true, "Clean changes, with no gap and no blur")
        }
    }
}

/// Legato and Pedal's settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct ConnectionSettings: Codable, Sendable, Equatable {
    public var joinings = Set(Joining.allCases)

    public init() {}

    /// Every one if none are picked.
    public func candidates() -> [ConnectionItem] {
        Joining.allCases.filter { joinings.isEmpty || joinings.contains($0) }.map { ConnectionItem($0) }
    }

    /// Another line each time, so it doesn't become a tune.
    public func next(stats: StatsBook, excluding previous: ConnectionItem?, using rng: inout some RandomNumberGenerator) -> ConnectionItem? {
        let item = WeightedSelector().select(from: candidates(), stats: stats, excluding: previous.map { ConnectionItem($0.joining) }, using: &rng)
        return item.map { ConnectionItem($0.joining, line: Int.random(in: 0..<$0.joining.lines.count, using: &rng)) }
    }

    private enum CodingKeys: String, CodingKey { case joinings }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // One by one, so a kind from a newer version doesn't lose the others.
        let read = (try? c.decodeIfPresent([String].self, forKey: .joinings))?.compactMap(Joining.init(rawValue:))
        joinings = read.map(Set.init) ?? ConnectionSettings().joinings
    }
}
