/// What Endless practises.
public enum EndlessSkill: String, CaseIterable, Codable, Sendable {
    case reading, rhythm, ear, chords

    public var title: String {
        switch self {
        case .reading: "Reading"
        case .rhythm: "Rhythm"
        case .ear: "Ear"
        case .chords: "Chords"
        }
    }
}

/// Everything with a level of its own. Raw values are kept in the stats: don't rename.
public enum EndlessTrack: String, CaseIterable, Sendable {
    case right, left, both, rhythm, ear, chords

    public var skill: EndlessSkill {
        switch self {
        case .right, .left, .both: .reading
        case .rhythm: .rhythm
        case .ear: .ear
        case .chords: .chords
        }
    }

    /// What a step adds, in words; nil for the first.
    public func news(ofStep step: Int) -> EndlessNews? {
        switch self {
        case .right: ReadingStep(step, track: .right).change.map(EndlessNews.init)
        case .left: ReadingStep(step, track: .left).change.map(EndlessNews.init)
        case .both: ReadingStep(step, track: .both).change.map(EndlessNews.init)
        case .rhythm: RhythmStep(step).change.map(EndlessNews.init)
        case .ear: EarStep(step).change.map(EndlessNews.init)
        case .chords: ChordStep(step).change.map(EndlessNews.init)
        }
    }

    /// "Triplets", or what it starts with.
    public func title(ofStep step: Int) -> String { news(ofStep: step)?.title ?? start }

    private var start: String {
        switch self {
        case .right, .left, .both: ReadingChange.range(.fiveNotes).title
        case .rhythm: "Quarters and halves"
        case .ear: "C, D and E"
        case .chords: "C, F and G"
        }
    }
}

extension ReadingTrack {
    public var endless: EndlessTrack { EndlessTrack(rawValue: rawValue)! }
}

/// The one thing a step makes harder.
public protocol EndlessChange: Hashable, Sendable {
    associatedtype Demand: Sendable
    func apply(to demand: inout Demand)
    var title: String { get }
    /// What's new about it, and how to go about it.
    var tip: String { get }
    /// A lesson on it, if there is one, whose cheat sheet helps.
    var lesson: String? { get }
    /// Changes of a kind replace each other: 8 bars after 4.
    var kind: Int { get }
}

/// A change, for showing.
public struct EndlessNews: Hashable, Sendable {
    public let title: String, tip: String, lesson: String?

    public init(_ change: some EndlessChange) {
        title = change.title
        tip = change.tip
        lesson = change.lesson
    }
}

/// Step after step: first everything new in turn, and then more of the same without end.
struct EndlessPlan<Change: EndlessChange> {
    let start: Change.Demand
    let new: [Change]
    /// What comes after that, by how many there were already.
    let tail: (Int, Change.Demand) -> Change

    /// `number` counts from 1.
    func step(_ number: Int) -> (demand: Change.Demand, change: Change?) {
        var demand = start, change: Change?
        for index in 0..<max(1, number) - 1 {
            let next = index < new.count ? new[index] : tail(index - new.count, demand)
            next.apply(to: &demand)
            change = next
        }
        return (demand, change)
    }

    /// What's new after one step and up to another, latest last. Of two of a kind only the later.
    func news(after: Int, through: Int) -> [Change] {
        guard through > after else { return [] }
        return (after + 1...through).compactMap { step($0).change }.reduce(into: []) { news, change in
            news.removeAll { $0.kind == change.kind }
            news.append(change)
        }
    }
}

/// How far the player has come in one of them. It follows how it goes, both ways.
public struct EndlessLevel: Codable, Sendable, Equatable {
    public enum Move: Sendable, Equatable { case up, down }

    public private(set) var step = 1
    /// The furthest step that playing well has led to. It never gets smaller, and choosing a harder step isn't enough.
    public private(set) var furthest = 1
    /// The latest step whose news has been seen and played.
    public private(set) var introduced = 1
    /// How far the next good piece goes, until the first one that isn't: that finds the right place quickly.
    private var stride: Int? = 1
    private var good = 0
    private var rough = 0

    /// Questions with short answers count together, a round at a time: how much of each was right so far.
    public private(set) var answers: [Double] = []

    /// When it moves on, and when back: by shares of what was right at the first try.
    struct Rule {
        var good: Double, rough: Double
        /// This many good ones in a row for the next step, or rough ones for the one before.
        var inARow: Int

        static let piece = Rule(good: 0.9, rough: 0.7, inARow: 2)
        /// Four of five.
        static let round = Rule(good: 0.79, rough: 0.5, inARow: 1)
    }

    public static let roundLength = 5

    public init() {}

    private enum CodingKeys: String, CodingKey { case step, furthest, introduced, stride, good, rough, answers }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        step = max(1, (try? c.decodeIfPresent(Int.self, forKey: .step)) ?? 1)
        furthest = max(1, (try? c.decodeIfPresent(Int.self, forKey: .furthest)) ?? 1)
        introduced = max(1, (try? c.decodeIfPresent(Int.self, forKey: .introduced)) ?? 1)
        stride = (try? c.decodeIfPresent(Int.self, forKey: .stride)).flatMap { $0 }.map { $0.clamped(to: 1...4) }
        good = max(0, (try? c.decodeIfPresent(Int.self, forKey: .good)) ?? 0)
        rough = max(0, (try? c.decodeIfPresent(Int.self, forKey: .rough)) ?? 0)
        answers = Array(((try? c.decodeIfPresent([Double].self, forKey: .answers)) ?? []).prefix(Self.roundLength - 1))
    }

    public var isFinding: Bool { stride != nil }

    /// One question of a round was answered.
    @discardableResult
    public mutating func record(answer share: Double) -> Move? {
        answers.append(share)
        guard answers.count >= Self.roundLength else { return nil }
        let round = answers.reduce(0, +) / Double(answers.count)
        answers = []
        return record(share: round, .round)
    }

    /// A piece at `step` was played, with this share of it right.
    @discardableResult
    public mutating func record(share: Double) -> Move? { record(share: share, .piece) }

    private mutating func record(share: Double, _ rule: Rule) -> Move? {
        introduced = max(introduced, step)
        if share >= rule.good { furthest = max(furthest, step) }
        if let stride {
            if share >= rule.good {
                self.stride = min(stride * 2, 4)
                return goUp(by: stride)
            }
            self.stride = nil
            // The last leap was half too far.
            return share < rule.rough && stride > 1 ? go(to: step - stride / 2) : nil
        }
        good = share >= rule.good ? good + 1 : 0
        rough = share < rule.rough ? rough + 1 : 0
        if good >= rule.inARow { return goUp(by: 1) }
        if rough >= rule.inARow { return go(to: step - 1) }
        return nil
    }

    /// The player asks for something easier or harder.
    public mutating func move(by steps: Int) {
        stride = nil
        go(to: step + steps)
    }

    private mutating func goUp(by steps: Int) -> Move? {
        furthest = max(furthest, step + steps)
        return go(to: step + steps)
    }

    @discardableResult
    private mutating func go(to new: Int) -> Move? {
        let old = step
        step = max(1, new)
        (good, rough) = (0, 0)
        answers = []
        return step == old ? nil : step > old ? .up : .down
    }
}

public struct EndlessSettings: Codable, Sendable, Equatable {
    public static let mode = "endless"

    public var skill = EndlessSkill.reading
    /// For reading.
    public var track = ReadingTrack.right
    public var isInTime = false
    /// Added to each step's own tempo.
    public var tempoShift = 0
    /// The same for rhythm, which is always in time.
    public var rhythmShift = 0

    static let shifts = -40...60

    public init() {}

    private enum CodingKeys: String, CodingKey { case skill, track, isInTime, tempoShift, rhythmShift }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        skill = (try? c.decodeIfPresent(EndlessSkill.self, forKey: .skill)) ?? .reading
        rhythmShift = ((try? c.decodeIfPresent(Int.self, forKey: .rhythmShift)) ?? 0).clamped(to: Self.shifts)
        track = (try? c.decodeIfPresent(ReadingTrack.self, forKey: .track)) ?? .right
        isInTime = (try? c.decodeIfPresent(Bool.self, forKey: .isInTime)) ?? false
        tempoShift = ((try? c.decodeIfPresent(Int.self, forKey: .tempoShift)) ?? 0).clamped(to: Self.shifts)
    }

    /// What's being practised, with a level of its own.
    public var current: EndlessTrack {
        switch skill {
        case .reading: track.endless
        case .rhythm: .rhythm
        case .ear: .ear
        case .chords: .chords
        }
    }

    public func bpm(_ step: RhythmStep) -> Int { (step.demand.bpm + rhythmShift).clamped(to: MetronomeSettings.tempoRange) }

    public mutating func setBPM(_ bpm: Int, at step: RhythmStep) { rhythmShift = (bpm - step.demand.bpm).clamped(to: Self.shifts) }

    /// The tempo for a step, with the player's own shift in it.
    public func tempo(_ step: ReadingStep) -> TempoSettings {
        var tempo = TempoSettings()
        tempo.isOn = isInTime
        tempo.bpm = (step.demand.bpm + tempoShift).clamped(to: MetronomeSettings.tempoRange)
        return tempo
    }

    public mutating func setTempo(_ tempo: TempoSettings, at step: ReadingStep) {
        isInTime = tempo.isOn
        tempoShift = (tempo.bpm - step.demand.bpm).clamped(to: Self.shifts)
    }
}

extension StatsBook {
    public func level(_ track: EndlessTrack) -> EndlessLevel { endlessLevels[track.rawValue] ?? EndlessLevel() }

    /// The furthest step in anything, or 0 for someone who hasn't gone a step yet.
    public var furthestEndless: Int { EndlessTrack.allCases.map { level($0).furthest }.filter { $0 > 1 }.max() ?? 0 }

    /// How many of the skills have come to a step.
    public func endlessSkills(at step: Int) -> Int { Set(EndlessTrack.allCases.filter { level($0).furthest >= step }.map(\.skill)).count }

    /// Moves the level after a piece, a rhythm or one question of a round. One from another step than the player is on now
    /// doesn't count.
    @discardableResult
    public mutating func recordEndless(_ track: EndlessTrack, step: Int, share: Double) -> EndlessLevel.Move? {
        var level = level(track)
        guard level.step == step else { return nil }
        defer { endlessLevels[track.rawValue] = level }
        return track.isInRounds ? level.record(answer: share) : level.record(share: share)
    }

    public mutating func moveEndless(_ track: EndlessTrack, by steps: Int) {
        var level = level(track)
        level.move(by: steps)
        endlessLevels[track.rawValue] = level
    }
}

extension EndlessTrack {
    /// Short questions, whose level moves after a round of them.
    public var isInRounds: Bool { self == .ear || self == .chords }
}

extension String {
    /// "2nd" stays, "octave" becomes "Octave".
    public var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
