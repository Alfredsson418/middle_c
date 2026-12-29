/// A way to shape a line by how hard the keys are pressed.
public enum Shaping: String, CaseIterable, Codable, Sendable {
    case soft, loud, echo, louder, softer, swell, accents

    public var title: String {
        switch self {
        case .soft: "Softly"
        case .loud: "Strongly"
        case .echo: "Strong, Then an Echo"
        case .louder: "Louder and Louder"
        case .softer: "Softer and Softer"
        case .swell: "Up and Down Again"
        case .accents: "With Accents"
        }
    }

    public var instruction: String {
        switch self {
        case .soft: "Every note gently, and still clear"
        case .loud: "Every note full, from the arm and not the finger"
        case .echo: "Three strong notes, and the same three softly"
        case .louder: "Start softly, and let each note be a little louder"
        case .softer: "Start strongly, and let each note be a little softer"
        case .swell: "Louder to the middle, and softer to the end"
        case .accents: "The marked notes stronger than the others"
        }
    }

    /// Steady ones hold a level; the others change along the way.
    public var isGradual: Bool { [.louder, .softer, .swell].contains(self) }

    /// White keys to play it on, five of them at most, so nobody has to think about the notes.
    var lines: [[Letter]] {
        switch self {
        case .soft, .loud: [[.c, .d, .e, .f, .g], [.e, .d, .c, .d, .e, .e, .e], [.g, .e, .c, .e, .g]]
        case .echo: [[.c, .d, .e, .c, .d, .e], [.g, .f, .e, .g, .f, .e]]
        case .louder: [[.c, .d, .e, .f, .g], [.c, .e, .d, .f, .e, .g]]
        case .softer: [[.g, .f, .e, .d, .c], [.g, .e, .f, .d, .e, .c]]
        case .swell: [[.c, .d, .e, .f, .g, .f, .e, .d, .c], [.c, .d, .e, .g, .e, .d, .c]]
        case .accents: [[.c, .d, .e, .c, .d, .e], [.g, .e, .g, .e, .g, .e], [.c, .d, .e, .f, .g, .f, .e, .d]]
        }
    }
}

/// How hard the player's own keyboard says soft and strong are. Keyboards differ a lot, and so do hands.
public struct TouchRange: Codable, Sendable, Equatable {
    /// MIDI velocities, 1…127.
    public private(set) var soft: Int
    public private(set) var strong: Int

    /// Closer together than this, there's nothing to tell apart.
    static let least = 25
    public static let usual = TouchRange(soft: 35, strong: 100)!

    /// Nil when there's too little between them.
    public init?(soft: Int, strong: Int) {
        guard soft >= 1, strong <= 127, strong - soft >= Self.least else { return nil }
        self.soft = soft
        self.strong = strong
    }

    /// From notes played as softly and as strongly as is comfortable: the middle one of each.
    public init?(soft: [Int], strong: [Int]) {
        guard !soft.isEmpty, !strong.isEmpty else { return nil }
        self.init(soft: soft.sorted()[soft.count / 2], strong: strong.sorted()[strong.count / 2])
    }

    private enum CodingKeys: String, CodingKey { case soft, strong }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        guard let range = TouchRange(soft: try c.decode(Int.self, forKey: .soft), strong: try c.decode(Int.self, forKey: .strong)) else {
            throw DecodingError.dataCorrupted(.init(codingPath: c.codingPath, debugDescription: "Soft and strong too close"))
        }
        self = range
    }

    /// 0 is softly and 1 strongly.
    public func level(_ velocity: Int) -> Double { min(1, max(0, Double(velocity - soft) / Double(strong - soft))) }
}

/// A line to shape. Stats are per way of shaping it (`dynamics:louder`), whichever line it was.
public struct DynamicsItem: QuizItem {
    public static let mode = "dynamics"

    public var shaping: Shaping
    var line: Int

    public init(_ shaping: Shaping, line: Int = 0) {
        self.shaping = shaping
        self.line = line % shaping.lines.count
    }

    public var statsKey: String { "\(Self.mode):\(shaping.rawValue)" }
    public var pitches: [SpelledPitch] { shaping.lines[line].map { SpelledPitch($0, octave: 4) } }
    public var pitch: SpelledPitch { pitches[0] }
    public var timedNoteCount: Int { pitches.count }
    /// Speed isn't what this is about.
    public func statsTime(responseTime: Duration, onsets: [ContinuousClock.Instant]) -> Duration? { nil }
    /// In any octave, as it's about the touch.
    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer { .run(pitches.map(\.midiNumber)) }

    /// Notes with an accent: every other one, or the first of three or four.
    public var accents: Set<Int> {
        guard shaping == .accents else { return [] }
        let step = [3, 2, 4][line]
        return Set(stride(from: 0, to: pitches.count, by: step))
    }

    /// Roughly how loud each note is meant to be, 0…1.
    public var targets: [Double] {
        let last = Double(pitches.count - 1), low = 0.15, high = 0.85
        return pitches.indices.map { index in
            let along = Double(index) / last
            return switch shaping {
            case .soft: low
            case .loud: high
            case .echo: index < 3 ? high : low
            case .louder: low + (high - low) * along
            case .softer: high - (high - low) * along
            case .swell: low + (high - low) * (1 - abs(2 * along - 1))
            case .accents: accents.contains(index) ? high : 0.35
            }
        }
    }
}

extension DynamicsItem: HintingItem {
    public func hint(_ miss: Miss) -> String {
        let hint = NoteHint(pitches[min(miss.position, pitches.count - 1)], played: miss.key, anyOctave: true)
        return miss.isShown ? hint.answer(nil) : hint.onTheStaff(nil)
    }
}

/// What a line sounded like: whether it had the shape, and in words what to try if it hadn't.
public struct ShapeReading: Sendable, Equatable {
    public let levels: [Double]
    public let hasShape: Bool
    public let text: String

    /// `velocities`: one per note.
    public init(_ item: DynamicsItem, velocities: [Int], range: TouchRange) {
        precondition(velocities.count == item.pitches.count, "a velocity for each note")
        let levels = velocities.map(range.level)
        self.levels = levels
        if Set(velocities).count == 1, item.shaping != .soft, item.shaping != .loud {
            hasShape = false
            text = "Every note was equally strong. If they always are, your keyboard may not sense how hard you press."
            return
        }
        (hasShape, text) = switch item.shaping {
        case .soft: Self.steady(levels, toward: 0)
        case .loud: Self.steady(levels, toward: 1)
        case .echo: Self.echo(levels)
        case .louder: Self.climb(levels, "louder", fromStart: true)
        case .softer: Self.climb(levels.reversed(), "softer", fromStart: false)
        case .swell: Self.swell(levels)
        case .accents: Self.accents(levels, item.accents)
        }
    }

    /// How far a note may be off, as a share of the way from soft to strong. Fingers aren't machines.
    private static let slack = 0.15

    private static func mean(_ values: some Collection<Double>) -> Double { values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count) }
    private static func ordinal(_ index: Int) -> String { ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth"][index] }

    private static func steady(_ levels: [Double], toward end: Double) -> (Bool, String) {
        // 0 is right there, 1 the other end.
        let off = levels.map { abs($0 - end) }, isSoft = end == 0
        if mean(off) > 0.4 {
            return (false, isSoft ? "Louder than your soft. Let the key sink more slowly." : "Softer than your strong. Let the weight of the arm go into the key.")
        }
        if let index = off.indices.max(by: { off[$0] < off[$1] }), off[index] > 0.6 {
            return (false, "The \(ordinal(index)) note was \(isSoft ? "louder" : "softer") than the others.")
        }
        return (true, isSoft ? "Soft all the way" : "Strong all the way")
    }

    private static func echo(_ levels: [Double]) -> (Bool, String) {
        let strong = levels.prefix(3), soft = levels.suffix(3)
        if mean(strong) - mean(soft) < 0.3 { return (false, "The echo was nearly as strong as the call. Put more between them.") }
        if strong.min()! <= soft.max()! { return (false, "There’s a difference. Now let every note of the echo be softer than the call.") }
        return (true, "A clear echo")
    }

    /// Steps back count only when they can be heard. `levels` go from soft to strong.
    private static func climb(_ levels: [Double], _ word: String, fromStart: Bool) -> (Bool, String) {
        let third = max(1, levels.count / 3)
        let rise = mean(levels.suffix(third)) - mean(levels.prefix(third))
        if rise < 0.1 { return (false, "It stayed about the same. \(fromStart ? "Start softly, so there’s somewhere to go." : "Start strongly, so there’s somewhere to go.")") }
        if rise < 0.35 { return (false, "It got a little \(word). \(fromStart ? "Start softer, and end stronger." : "Start stronger, and end softer.")") }
        if let index = levels.indices.dropFirst().first(where: { levels[$0] < levels[$0 - 1] - slack }) {
            let place = fromStart ? index : levels.count - index
            return (false, "On its way. The \(ordinal(place)) note was \(fromStart ? "softer" : "louder") than the one before.")
        }
        return (true, "\(word.prefix(1).uppercased())\(word.dropFirst()) all the way")
    }

    private static func swell(_ levels: [Double]) -> (Bool, String) {
        let middle = levels.count / 2
        let up = climb(Array(levels[...middle]), "louder", fromStart: true)
        let down = climb(levels[middle...].reversed(), "softer", fromStart: false)
        if up.0, down.0 { return (true, "Up to the middle, and down again") }
        if up.0 { return (false, "A good way up. Now let the way down be as long: softer to the very end.") }
        if down.0 { return (false, "A good way down. Start softer, so that the middle stands out.") }
        return (false, "Not much of a hill yet. Start softly, lean into the middle, and let go again.")
    }

    private static func accents(_ levels: [Double], _ marked: Set<Int>) -> (Bool, String) {
        let strong = marked.map { levels[$0] }, others = levels.indices.filter { !marked.contains($0) }.map { levels[$0] }
        if mean(strong) - mean(others) < 0.2 { return (false, "The accents hardly stood out. Keep the other notes light.") }
        if let index = marked.sorted().first(where: { at in [at - 1, at + 1].contains { levels.indices.contains($0) && levels[$0] >= levels[at] } }) {
            return (false, "Nearly. The accent on the \(ordinal(index)) note got lost.")
        }
        return (true, "The accents stand out")
    }
}

/// Loud and Soft's settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct DynamicsSettings: Codable, Sendable, Equatable {
    public var shapings = Set(Shaping.allCases)
    /// Nil until the player has shown how soft and strong their hands and keyboard are.
    public var touch: TouchRange?

    public init() {}

    /// Every one if none are picked.
    public func candidates() -> [DynamicsItem] {
        Shaping.allCases.filter { shapings.isEmpty || shapings.contains($0) }.map { DynamicsItem($0) }
    }

    /// Another line each time, so it doesn't become a tune.
    public func next(stats: StatsBook, excluding previous: DynamicsItem?, using rng: inout some RandomNumberGenerator) -> DynamicsItem? {
        let item = WeightedSelector().select(from: candidates(), stats: stats, excluding: previous.map { DynamicsItem($0.shaping) }, using: &rng)
        return item.map { DynamicsItem($0.shaping, line: Int.random(in: 0..<$0.shaping.lines.count, using: &rng)) }
    }

    private enum CodingKeys: String, CodingKey { case shapings, touch }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = DynamicsSettings()
        shapings = (try? c.decodeIfPresent(Set<Shaping>.self, forKey: .shapings)) ?? d.shapings
        touch = try? c.decodeIfPresent(TouchRange.self, forKey: .touch)
    }
}
