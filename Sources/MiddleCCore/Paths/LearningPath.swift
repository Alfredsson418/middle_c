import Foundation

/// An order to learn things in: stages of a lesson or two and something to practise. A path only suggests; it never
/// locks a lesson or a mode.
public struct LearningPath: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let summary: String
    public let stages: [PathStage]
}

public struct PathStage: Identifiable, Sendable {
    /// Paths may share a stage; finished in one, it's finished in all.
    public let id: String
    public let title: String
    /// Lesson ids, in order.
    public let lessons: [String]
    public let practice: PathPractice
    /// Songs that come with the app and use what the stage is about, by id. They're a suggestion, not part of the goal.
    public let songs: [String]

    init(_ id: String, _ title: String, lessons: [String], practice: PathPractice, songs: [String] = []) {
        self.id = id
        self.title = title
        self.lessons = lessons
        self.practice = practice
        self.songs = songs.map { "included:\($0)" }
    }
}

/// Practice with a setup of its own, and a goal: knowing most of what the setup asks.
public struct PathPractice: Sendable {
    /// The practice mode's id.
    public let mode: String
    public let title: String
    /// Changes the player's settings into this practice's. It must set everything in its mode that decides what's asked.
    let setUp: @Sendable (inout PracticeSettings) -> Void

    init(_ mode: String, _ title: String, setUp: @escaping @Sendable (inout PracticeSettings) -> Void) {
        self.mode = mode
        self.title = title
        self.setUp = setUp
    }

    /// The player's settings (sound, delays, note names …) with this practice's in place of the mode's own.
    public func settings(from settings: PracticeSettings) -> PracticeSettings {
        var settings = settings
        setUp(&settings)
        return settings
    }

    /// Everything that can come up, as stats keys.
    public var statsKeys: Set<String> { settings(from: PracticeSettings()).statsKeys(ofMode: mode) }

    /// How far along the player is. Items count once they've been answered correctly a few times and are "Solid" in the
    /// statistics, wherever they were practised.
    public func progress(in book: StatsBook) -> PathGoal {
        let keys = statsKeys
        let measure = Mastery.Measure(mode: mode)
        let known = keys.count { key in
            guard let stats = book.entries[key], stats.correct >= PathGoal.correct,
                  let score = Mastery.score(stats, measure: measure) else { return false }
            return Mastery.tier(for: score) >= PathGoal.tier
        }
        return PathGoal(known: known, total: keys.count)
    }
}

public struct PathGoal: Sendable, Equatable {
    /// "Solid".
    static let tier = 3
    /// One quick answer is already "Solid", and may be luck.
    public static let correct = 3
    /// Not all of it, so one stubborn note doesn't hold you up.
    static let share = 0.8

    public let known: Int
    public let total: Int

    public init(known: Int, total: Int) {
        self.known = known
        self.total = total
    }

    public var needed: Int { Int((Double(total) * Self.share).rounded(.up)) }
    public var isReached: Bool { known >= needed }
    /// How much of the goal is done, 0…1.
    public var share: Double { needed == 0 ? 0 : min(1, Double(known) / Double(needed)) }
}

extension PracticeSettings {
    /// The stats keys a mode can ask with these settings.
    func statsKeys(ofMode mode: String) -> Set<String> {
        switch mode {
        case "noteID": Set(candidates().map(\.statsKey))
        case "geography": Set(geography.candidates().map(\.statsKey))
        case "playBack": playBack.statsKeys
        case "intervals": Set(intervals.candidates().map(\.statsKey))
        case "scales": Set(scales.candidates().map(\.statsKey))
        case ScaleRunItem.mode: Set(scalePractice.candidates().map(\.statsKey))
        case TuneItem.mode: Set(firstTunes.candidates().map(\.statsKey))
        case BackingItem.mode: Set(backing.candidates().map(\.statsKey))
        case DynamicsItem.mode: Set(dynamics.candidates().map(\.statsKey))
        case ConnectionItem.mode: Set(connection.candidates().map(\.statsKey))
        case CrossRhythmItem.mode: Set(crossRhythm.candidates().map(\.statsKey))
        case OrnamentItem.mode: Set(ornaments.candidates().map(\.statsKey))
        case "chords": Set(chords.candidates().map(\.statsKey))
        case "keySignatures": Set(keySignatures.candidates().map(\.statsKey))
        case "rhythm": Set(rhythm.level.figures.map { $0.statsKey(rhythm.heardFeel) })
        case DrumSettings.padsMode: Set(drums.candidates().map(\.statsKey))
        case DrumSettings.groovesMode: Set(Groove.all.map(\.statsKey))
        // Phrases are made up as you go; what's known is the key, in a clef or with both hands.
        case "sightReading": Set(keySignatures.signatures.map {
            sightReading.hands == .one ? PhraseItem.statsKey(clef: sightReading.clef, key: $0)
                : PhraseItem.statsKey(hands: sightReading.hands, key: $0)
        })
        default: []
        }
    }
}

/// What the player has done on the paths, beyond the lessons. Goals stay reached, even if a later mistake lowers a score.
public struct PathProgress: Codable, Sendable, Equatable {
    /// Stages whose goal was reached.
    public private(set) var reached: Set<String> = []
    /// Stages the player says they know.
    public private(set) var known: Set<String> = []
    /// The path the player is on, by id.
    public var chosen = LearningPath.firstSteps.id
    /// Whether the player has begun on a path at all. Until then the daily session leaves paths alone.
    public var isStarted = false

    public init() {}

    private enum CodingKeys: String, CodingKey { case reached, known, chosen, isStarted }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        reached = (try? c.decodeIfPresent(Set<String>.self, forKey: .reached)) ?? []
        known = (try? c.decodeIfPresent(Set<String>.self, forKey: .known)) ?? []
        chosen = (try? c.decodeIfPresent(String.self, forKey: .chosen)) ?? LearningPath.firstSteps.id
        isStarted = (try? c.decodeIfPresent(Bool.self, forKey: .isStarted)) ?? !known.isEmpty
    }

    public mutating func setKnown(_ isKnown: Bool, _ stage: PathStage) {
        if isKnown { known.insert(stage.id) } else { known.remove(stage.id) }
    }

    /// Notes the goals the statistics now show as reached.
    public mutating func update(_ stages: [PathStage], book: StatsBook) {
        for stage in stages where !reached.contains(stage.id) && stage.practice.progress(in: book).isReached {
            reached.insert(stage.id)
        }
    }

    public func isDone(_ stage: PathStage, lessons: Set<String>) -> Bool {
        known.contains(stage.id) || (reached.contains(stage.id) && stage.lessons.allSatisfy(lessons.contains))
    }

    /// How much of a path is done, 0…100. Every lesson and every practice weighs the same, and a practice on its way counts
    /// in part. It's 100 only when every stage is done.
    public func percent(of path: LearningPath, lessons: Set<String>, book: StatsBook) -> Int {
        if path.stages.allSatisfy({ isDone($0, lessons: lessons) }) { return 100 }
        var done = 0.0
        for stage in path.stages {
            if known.contains(stage.id) {
                done += Double(stage.lessons.count + 1)
                continue
            }
            done += Double(stage.lessons.count(where: lessons.contains))
            done += reached.contains(stage.id) ? 1 : stage.practice.progress(in: book).share
        }
        let total = path.stages.reduce(0) { $0 + $1.lessons.count + 1 }
        return min(99, Int(done / Double(total) * 100))
    }

    /// What to do next in a stage: its first lesson left, then the practice; nil when it's done.
    public func next(in stage: PathStage, lessons: Set<String>) -> PathStep? {
        guard !isDone(stage, lessons: lessons) else { return nil }
        if let lesson = stage.lessons.first(where: { !lessons.contains($0) }) { return .lesson(lesson, stage: stage.id) }
        return .practice(stage: stage.id)
    }

    /// What to do next, stage by stage; nil when every stage is done.
    public func next(in stages: [PathStage], lessons: Set<String>) -> PathStep? {
        for stage in stages {
            if let step = next(in: stage, lessons: lessons) { return step }
        }
        return nil
    }
}

public enum PathStep: Hashable, Sendable {
    case lesson(String, stage: String)
    case practice(stage: String)

    public var stage: String {
        switch self {
        case .lesson(_, let stage), .practice(let stage): stage
        }
    }
}
