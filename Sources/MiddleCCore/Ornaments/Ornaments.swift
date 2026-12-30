import Foundation

/// The ways of decorating a note that are practised.
public enum OrnamentKind: String, CaseIterable, Codable, Sendable {
    case crushed, leaning, upperMordent, mordent, turn, trill

    public var title: String {
        switch self {
        case .crushed: "Crushed Note"
        case .leaning: "Leaning Note"
        case .upperMordent: "Upper Mordent"
        case .mordent: "Mordent"
        case .turn: "Turn"
        case .trill: "Trill"
        }
    }

    public var instruction: String {
        switch self {
        case .crushed: "The small note as short as can be, right into the big one"
        case .leaning: "The small note leans on the big one and takes half of its time"
        case .upperMordent: "The note, the one above, and the note again, quickly"
        case .mordent: "The note, the one below, and the note again, quickly"
        case .turn: "Above, the note, below, and the note, all within its time"
        case .trill: "Back and forth with the note above, evenly, for as long as the note lasts"
        }
    }

    /// White keys near middle C, an ornament on the third note: see `IncludedSong` for how it's written. After a trill comes a note that isn't part of
    /// it, so it's clear where it ends.
    var lines: [String] {
        switch self {
        case .crushed: ["E4 F (F4)G4 E | C4=", "G4 E (E4)D4 E | C4=", "C4 D (D4)E4 F | G4="]
        case .leaning: ["C4 E {G4}F4- | E4 D C-", "G4 F {F4}E4- | D4 F E-", "C4 D {F4}E4- | F4 D C-"]
        case .upperMordent: ["C4 D E:i F | G4=", "G4 F E:i D | C4=", "E4 G F:i D | C4="]
        case .mordent: ["G4 F E:m F | G4=", "C4 E G:m E | C4=", "C4 E D:m E | C4="]
        case .turn: ["C4 D E-:s | F4 D C-", "G4 E F-:s | E4 D C-", "C4 E D-:s | E4 F E-"]
        case .trill: ["C4 F E-:tr | D4 E C-", "E4 C D-:tr | C4 D E-", "C4 E F-:tr | E4 D C-"]
        }
    }
}

/// A line with an ornament in it. Stats are per kind of ornament (`ornaments:trill`), whichever line it was.
public struct OrnamentItem: QuizItem {
    public static let mode = "ornaments"

    public var kind: OrnamentKind
    var line: Int
    /// On the treble staff: one event for each written note.
    public let score: Score
    /// What's played for each written note, in order. A trill can have more or fewer.
    public let steps: [[Int]]

    /// The written note that's decorated.
    public static let place = 2

    public init(_ kind: OrnamentKind, line: Int = 0) {
        self.kind = kind
        self.line = line % kind.lines.count
        score = ScoreIllustration(right: kind.lines[self.line]).score
        steps = SongPassage(score).moments.map { $0.strikes.map(\.key) }
    }

    public static func == (a: OrnamentItem, b: OrnamentItem) -> Bool { a.kind == b.kind && a.line == b.line }
    public func hash(into hasher: inout Hasher) {
        hasher.combine(kind)
        hasher.combine(line)
    }

    public var statsKey: String { "\(Self.mode):\(kind.rawValue)" }
    public var pitch: SpelledPitch { score.events[0].notes[0].pitch }
    public var timedNoteCount: Int { score.events.count }
    /// Speed isn't what this is about, only how the ornament sits in the tune.
    public func statsTime(responseTime: Duration, onsets: [ContinuousClock.Instant]) -> Duration? { nil }
    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer { .run(steps.flatMap(\.self)) }

    /// How long each written note is, in quarters.
    var lengths: [Double] { score.events.map { Double($0.symbol.ticks) / Double(Score.ticksPerQuarter) } }

    /// How it could be played: to look at, to listen to, and to test with.
    public var example: ConnectionTake {
        let tick = 0.65 / Double(Score.ticksPerQuarter)
        var take = ConnectionTake()
        for (index, moment) in SongPassage(score).moments.enumerated() {
            take.notes += moment.strikes.map {
                let on = (Double(moment.tick) + $0.start) * tick
                return .init(key: $0.key, step: index, on: on, off: on + $0.length * tick * 0.92)
            }
        }
        return take
    }
}

extension OrnamentItem: HintingItem {
    /// `miss.position` counts written notes.
    public func hint(_ miss: Miss) -> String {
        let index = min(miss.position, score.events.count - 1)
        let hint = NoteHint(score.events[index].notes[0].pitch, played: miss.key, anyOctave: true)
        guard index == Self.place else { return miss.isShown ? hint.answer(nil) : hint.onTheStaff(nil) }
        // Here the names help more than looking again: the ornament's notes aren't all on the page.
        let names = (kind == .trill ? Array(steps[index].prefix(4)) : steps[index]).map { SpelledPitch(midi: $0).letter.name }
        return "This one goes \(names.joined(separator: " "))\(kind == .trill ? " and so on" : "")."
    }
}

/// Takes in keys as they're played, until the line is over. It can be played in any octave.
public struct OrnamentRecorder: Sendable {
    public enum Outcome: Sendable, Equatable { case right, wrong, ignored }

    public let item: OrnamentItem
    /// `step` is the written note a key belongs to.
    public private(set) var take = ConnectionTake()
    /// The written note that's being played.
    public private(set) var position = 0
    /// How many of its keys were.
    private var count = 0
    /// Written notes where something else was played.
    public private(set) var missed: Set<Int> = []
    public private(set) var played: [Int] = []
    public private(set) var missesInARow = 0
    private var start: ContinuousClock.Instant?
    private var octave = 0

    public init(_ item: OrnamentItem) { self.item = item }

    public var hasBegun: Bool { start != nil }
    public var hasAllNotes: Bool { position >= item.steps.count }
    /// All played, and every key up again.
    public var isOver: Bool { hasAllNotes && !take.notes.contains { $0.off == nil } }

    private var isTrill: Bool { item.kind == .trill && position == OrnamentItem.place }

    /// Keys that would be right now. In a trill, the two of them, and then what comes after.
    public var nextKeys: [Int] {
        guard !hasAllNotes else { return [] }
        let step = item.steps[position]
        guard isTrill, let last = take.notes.last, last.step == position else { return [(isTrill ? step[0] : step[count]) + octave] }
        let other = step.first { $0 + octave != last.key }.map { $0 + octave }
        return [other].compactMap(\.self) + (count >= 6 ? [item.steps[position + 1][0] + octave] : [])
    }

    public mutating func handle(_ event: NoteEvent) -> Outcome {
        let key = Int(event.midiNote)
        guard event.isNoteOn else {
            if let start, let index = take.notes.lastIndex(where: { $0.key == key && $0.off == nil }) {
                take.notes[index].off = start.duration(to: event.timestamp).seconds
            }
            return .ignored
        }
        guard !hasAllNotes else { return .ignored }
        if start == nil, (key - item.steps[0][0]).isMultiple(of: 12) { octave = key - item.steps[0][0] }
        played.append(key)
        guard place(key) else {
            missesInARow += 1
            missed.insert(position)
            return .wrong
        }
        missesInARow = 0
        let first = start ?? event.timestamp
        start = first
        take.notes.append(.init(key: key, step: position, on: first.duration(to: event.timestamp).seconds, off: nil))
        count += 1
        if !isTrill, count == item.steps[position].count { goOn() }
        return .right
    }

    private mutating func goOn() {
        position += 1
        count = 0
    }

    /// Whether the key fits, going on from a trill if it's the note after.
    private mutating func place(_ key: Int) -> Bool {
        let step = item.steps[position].map { $0 + octave }
        guard isTrill else { return key == step[count] }
        // It may begin on either note.
        if step.contains(key) { return take.notes.last.map { $0.step != position || $0.key != key } ?? true }
        guard count > 0, key == item.steps[position + 1][0] + octave else { return false }
        goOn()
        return true
    }

    public var reading: OrnamentReading { OrnamentReading(item, take, missed: missed) }
}

/// How an ornament sounded: whether it was one, and whether the tune went on in time.
public struct OrnamentReading: Sendable, Equatable {
    public let isRight: Bool
    public let text: String

    public init(_ item: OrnamentItem, _ take: ConnectionTake, missed: Set<Int> = []) { (isRight, text) = Self.read(item, take, missed) }

    private static func read(_ item: OrnamentItem, _ take: ConnectionTake, _ missed: Set<Int>) -> (Bool, String) {
        let place = OrnamentItem.place, lengths = item.lengths
        let onsets = item.steps.indices.map { step in take.notes.filter { $0.step == step }.map(\.on).sorted() }
        guard onsets.allSatisfy({ !$0.isEmpty }) else { return (false, "Play every note of the line.") }
        guard missed.isDisjoint(with: [place, place + 1]) else { return (false, "Another key slipped in. Play the ornament slowly by itself a few times, and then in the line.") }

        // A quarter, from the plain notes. The player decides how long that is.
        let quarters = item.steps.indices.dropLast().filter { $0 != place && $0 + 1 != place && !missed.contains($0 + 1) }
            .map { (onsets[$0 + 1][0] - onsets[$0][0]) / lengths[$0] }.sorted()
        guard let quarter = quarters.isEmpty ? nil : quarters[quarters.count / 2], quarter > 0 else { return (false, "Play the line once more, in one go.") }
        let notes = onsets[place], begin = notes[0], whole = quarter * lengths[place]
        let gaps = zip(notes, notes.dropFirst()).map { $1 - $0 }, span = notes[notes.count - 1] - begin

        switch item.kind {
        case .crushed where gaps[0] > max(0.09, min(0.2, quarter * 0.35)):
            return (false, "The small note took too much time. Let both fingers fall nearly together.")
        case .leaning where gaps[0] < quarter * 0.5:
            return (false, "The small note was over too soon. This one has no line through it: give it half of the big note’s time.")
        case .leaning where gaps[0] > quarter * 1.6:
            return (false, "The small note stayed too long. The big one needs its half as well.")
        case .mordent where span > max(0.25, quarter * 0.6), .upperMordent where span > max(0.25, quarter * 0.6):
            return (false, "The three notes were a little slow. Think of them as one note with a twitch in it.")
        case .turn where span > whole * 0.9:
            return (false, "The turn took more time than its note has. Start it at once, and keep the four notes close.")
        case .turn where gaps.max()! > gaps.min()! * 2.8 + 0.05:
            return (false, "The notes of the turn came unevenly. Let the four of them run at one speed.")
        case .trill:
            let mean = span / Double(max(1, gaps.count))
            if notes.count < 6 { return (false, "Only \(notes.count) notes. Keep going back and forth until the note is over.") }
            if mean > max(0.16, quarter * 0.36) { return (false, "A slow trill. Stay close to the keys, and let the hand rock instead of lifting the fingers.") }
            let spread = (gaps.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(gaps.count)).squareRoot()
            if spread > mean * 0.38 + 0.01 { return (false, "The trill was uneven. A little slower, with both fingers alike.") }
        default: break
        }
        let time = (onsets[place + 1][0] - begin) / whole
        if time > 1.6 { return (false, "The tune had to wait for the ornament. Let the next note come when it would have without it.") }
        if time < 0.55 { return (false, "The next note came early. The ornament fits inside the note, which keeps its full time.") }
        return switch item.kind {
        case .crushed: (true, "Crisp, and right into the note")
        case .leaning: (true, "It leaned, and let go")
        case .mordent, .upperMordent: (true, "Quick and light, and the tune went on")
        case .turn: (true, "All the way round, in time")
        case .trill: (true, "\(notes.count) notes, nice and even")
        }
    }
}

/// The settings of Ornaments. Hand-written decoding with defaults, like `PracticeSettings`.
public struct OrnamentSettings: Codable, Sendable, Equatable {
    public var kinds = Set(OrnamentKind.allCases)

    public init() {}

    /// Every one if none are picked.
    public func candidates() -> [OrnamentItem] { OrnamentKind.allCases.filter { kinds.isEmpty || kinds.contains($0) }.map { OrnamentItem($0) } }

    /// Another line each time.
    public func next(stats: StatsBook, excluding previous: OrnamentItem?, using rng: inout some RandomNumberGenerator) -> OrnamentItem? {
        let item = WeightedSelector().select(from: candidates(), stats: stats, excluding: previous.map { OrnamentItem($0.kind) }, using: &rng)
        return item.map { OrnamentItem($0.kind, line: Int.random(in: 0..<$0.kind.lines.count, using: &rng)) }
    }

    private enum CodingKeys: String, CodingKey { case kinds }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // One by one, so a kind from a newer version doesn't lose the others.
        let read = (try? c.decodeIfPresent([String].self, forKey: .kinds))?.compactMap(OrnamentKind.init(rawValue:))
        kinds = read.map(Set.init) ?? OrnamentSettings().kinds
    }
}
