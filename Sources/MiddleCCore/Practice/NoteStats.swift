import Foundation

/// Lifetime stats for one `PracticeItem` (spelled pitch + clef).
public struct NoteStats: Codable, Sendable, Equatable {
    public var attempts = 0
    public var correct = 0
    /// Exponentially weighted average response time of correct answers, in seconds; nil until the first
    /// correct answer. Recent answers count most, so it tracks improvement instead of the lifetime average.
    public var averageResponseTime: Double?
    /// Where hits against a beat land, in seconds: negative is early. Averaged like the time; nil where it isn't kept.
    public var averageOffset: Double?
    public var lastSeen: Date?

    /// Weight of the newest sample. 0.3 means roughly the last 5–6 answers dominate.
    public static let smoothing = 0.3
    /// Samples are capped, so one answer after a coffee break doesn't wreck the average.
    public static let maxResponseTime = 10.0

    public init() {}

    /// `responseTime` is nil when there's nothing to time (a rest in a rhythm).
    public mutating func record(isCorrect: Bool, responseTime: Duration?, offset: Duration? = nil, at date: Date) {
        attempts += 1
        lastSeen = date
        if let offset = offset?.seconds { averageOffset = averageOffset.map { $0 + Self.smoothing * (offset - $0) } ?? offset }
        guard isCorrect else { return }
        correct += 1
        guard let responseTime else { return }
        let sample = min(responseTime.seconds, Self.maxResponseTime)
        averageResponseTime = averageResponseTime.map { $0 + Self.smoothing * (sample - $0) } ?? sample
    }

    /// Accuracy with Laplace smoothing, (correct + 1) / (attempts + 2): an unseen note counts as 50%, and one
    /// lucky or unlucky answer can't swing it to 100% or 0%.
    public var smoothedAccuracy: Double {
        Double(correct + 1) / Double(attempts + 2)
    }

    /// Raw accuracy, for display. nil before the first attempt.
    public var accuracy: Double? {
        attempts == 0 ? nil : Double(correct) / Double(attempts)
    }
}

/// All stats, keyed by `QuizItem.statsKey`. This is the file format, so it carries a version for migrations.
///
/// Decoding defaults missing keys, so a file from before a field existed still loads (a decode failure would
/// move the file aside as corrupt).
public struct StatsBook: Codable, Sendable, Equatable {
    /// 2: Note Identification's keys gained the `noteID:` prefix (version 1 had `bass:C#3`).
    public static let currentVersion = 2

    public var version = StatsBook.currentVersion
    public var entries: [String: NoteStats] = [:]
    /// Best timed sprint per configuration (`PracticeSettings.sprintKey`).
    public var sprintBests: [String: SprintResult] = [:]
    /// Best run per song, hands and way of playing (`SongBest.key`).
    public var songBests: [String: SongBest] = [:]
    /// Practice per day and mode.
    public var history = PracticeHistory()
    /// The latest daily session, finished or not.
    public var dailySession: DailySession?
    /// The same for the other instruments, by `Instrument`.
    private var otherSessions: [String: DailySession] = [:]
    /// Milestones by id, with the day each was reached (empty when it was before that was kept). Nil until they've been looked for.
    public internal(set) var milestones: [String: String]?
    /// `Milestone.Event`s that have happened.
    public var milestoneEvents: Set<String> = []
    /// How things were when this week and last week began, for looking back.
    public internal(set) var weekStarts: [WeekStart] = []
    /// How far Endless has come, by track.
    var endlessLevels: [String: EndlessLevel] = [:]
    /// Set when this book was migrated on load, so the app can keep a copy of the old file. Not saved.
    public private(set) var migratedFromVersion: Int?

    public init() {}

    private enum CodingKeys: String, CodingKey { case version, entries, sprintBests, songBests, history, dailySession, otherSessions, milestones, milestoneEvents, weekStarts
        // From when there was only reading.
        case endlessLevels = "readingLevels" }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let fileVersion = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
        entries = try c.decodeIfPresent([String: NoteStats].self, forKey: .entries) ?? [:]
        sprintBests = try c.decodeIfPresent([String: SprintResult].self, forKey: .sprintBests) ?? [:]
        songBests = (try? c.decodeIfPresent([String: SongBest].self, forKey: .songBests)) ?? [:]
        if fileVersion < 2 {
            entries = Self.migrateToVersion2(entries)
            migratedFromVersion = fileVersion
        }
        // Recovered after migrating, so the keys have their modes' prefixes.
        history = (try? c.decodeIfPresent(PracticeHistory.self, forKey: .history))
            ?? .recovered(from: entries, calendar: .current)
        dailySession = try? c.decodeIfPresent(DailySession.self, forKey: .dailySession)
        otherSessions = (try? c.decodeIfPresent([String: DailySession].self, forKey: .otherSessions)) ?? [:]
        milestones = try? c.decodeIfPresent([String: String].self, forKey: .milestones)
        milestoneEvents = (try? c.decodeIfPresent(Set<String>.self, forKey: .milestoneEvents)) ?? []
        weekStarts = (try? c.decodeIfPresent([WeekStart].self, forKey: .weekStarts)) ?? []
        endlessLevels = (try? c.decodeIfPresent([String: EndlessLevel].self, forKey: .endlessLevels)) ?? [:]
        version = Self.currentVersion
    }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(version, forKey: .version)
        try c.encode(entries, forKey: .entries)
        try c.encode(sprintBests, forKey: .sprintBests)
        if !songBests.isEmpty { try c.encode(songBests, forKey: .songBests) }
        try c.encode(history, forKey: .history)
        try c.encodeIfPresent(dailySession, forKey: .dailySession)
        try c.encodeIfPresent(milestones, forKey: .milestones)
        if !milestoneEvents.isEmpty { try c.encode(milestoneEvents, forKey: .milestoneEvents) }
        if !weekStarts.isEmpty { try c.encode(weekStarts, forKey: .weekStarts) }
        if !endlessLevels.isEmpty { try c.encode(endlessLevels, forKey: .endlessLevels) }
        if !otherSessions.isEmpty { try c.encode(otherSessions, forKey: .otherSessions) }
    }

    /// Each instrument has a daily session of its own.
    public subscript(sessionOn instrument: Instrument) -> DailySession? {
        get { instrument == .piano ? dailySession : otherSessions[instrument.rawValue] }
        set { if instrument == .piano { dailySession = newValue } else { otherSessions[instrument.rawValue] = newValue } }
    }

    /// Version 1 keys of Note Identification (`treble:…`, `bass:…`) get the `noteID:` prefix; other modes'
    /// keys already had theirs.
    static func migrateToVersion2(_ entries: [String: NoteStats]) -> [String: NoteStats] {
        let clefPrefixes = Clef.allCases.map { "\($0.rawValue):" }
        return Dictionary(entries.map { key, stats in
            (clefPrefixes.contains { key.hasPrefix($0) } ? PracticeItem.statsPrefix + key : key, stats)
        }, uniquingKeysWith: { first, _ in first })
    }

    /// Stores the result if it's a new best. Returns the previous best, for "new best" feedback.
    @discardableResult
    public mutating func recordSprint(_ result: SprintResult, key: String) -> SprintResult? {
        let previous = sprintBests[key]
        if result.beats(previous) { sprintBests[key] = result }
        return previous
    }

    /// Stores the result if it's a new best, and says whether it was.
    @discardableResult
    public mutating func recordSong(_ result: SongBest, key: String) -> Bool {
        guard result.beats(songBests[key]) else { return false }
        songBests[key] = result
        return true
    }

    public subscript(item: some QuizItem) -> NoteStats? {
        entries[item.statsKey]
    }

    public mutating func record(_ item: some QuizItem, isCorrect: Bool, responseTime: Duration, onsets: [ContinuousClock.Instant] = [], played: [Int] = [], tempo: TempoResult? = nil,
                                at date: Date, sinceLastAnswer: Double? = nil, calendar: Calendar = .current) {
        history.record(mode: item.historyMode, isCorrect: isCorrect, seconds: responseTime.seconds,
                       sinceLastAnswer: sinceLastAnswer, on: PracticeDay(date, calendar: calendar))
        for result in item.results(played: played, tempo: tempo, isCorrect: isCorrect) {
            entries[result.key, default: NoteStats()].record(isCorrect: result.isCorrect,
                                                             responseTime: item.statsTime(responseTime: responseTime, onsets: onsets), at: date)
        }
    }
}

extension Duration {
    /// Seconds as a Double (`Duration` has no direct accessor).
    public var seconds: Double {
        let (s, attoseconds) = components
        return Double(s) + Double(attoseconds) / 1e18
    }
}
