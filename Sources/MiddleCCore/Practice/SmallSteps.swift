/// Learning to read a few notes at a time, with names that go away. Both follow the statistics, so there's nothing else to keep.
public enum SmallSteps {
    /// How many notes it starts with.
    public static let start = 3
    /// Right answers before a note can count as learnt. The first few had its name to read.
    static let answers = 5
    /// "Solid" can also come from quick guesses, half of them missed. This much has to be right, a little less than counted.
    static let accuracy = 0.65
    /// Right answers with the name above the note.
    static let namedAnswers = 2

    /// "Solid" in the statistics, and not only by a few quick answers.
    public static func isLearnt(_ stats: NoteStats?, measure: Mastery.Measure = .responseTime) -> Bool {
        guard let stats, stats.correct >= answers, stats.smoothedAccuracy >= accuracy, let score = Mastery.score(stats, measure: measure) else { return false }
        return Mastery.tier(for: score) >= PathGoal.tier
    }

    /// Outwards from the line the clef is named for: F in the bass, G in the treble. Sharps and flats come after the naturals.
    static func ladder(_ items: [PracticeItem]) -> [PracticeItem] {
        func key(_ item: PracticeItem) -> [Int] {
            let distance = item.staffPosition - (item.clef == .bass ? 6 : 2)
            return [item.pitch.accidental == .natural ? 0 : 1, abs(distance), item.clef == .bass ? 0 : 1, distance > 0 ? 0 : 1, item.pitch.accidental.rawValue]
        }
        return items.map { (key($0), $0) }.sorted { $0.0.lexicographicallyPrecedes($1.0) }.map(\.1)
    }

    /// The notes to ask: the first three, and one more each time all of them are learnt. Notes further on that are known already
    /// stay in. When a learnt note slips, the newest one waits until it's back.
    public static func asked(of items: [PracticeItem], stats: StatsBook) -> [PracticeItem] {
        let ladder = ladder(items)
        let reached = max(start, (ladder.firstIndex { !isLearnt(stats[$0]) } ?? ladder.count) + 1)
        return ladder.enumerated().filter { $0.offset < reached || isLearnt(stats[$0.element]) }.map(\.element)
    }

    /// How much of a note's name is shown.
    public enum NameHelp: Sendable, Equatable {
        /// Above the note, and on its key.
        case staffAndKey
        case key
        case none
    }

    /// Less for each note as it's learnt, and more again if it slips.
    public static func nameHelp(_ stats: NoteStats?) -> NameHelp {
        if isLearnt(stats) { return .none }
        return (stats?.correct ?? 0) < namedAnswers ? .staffAndKey : .key
    }
}

extension PracticeSettings {
    /// What can be asked right now: `candidates()`, or as many of them as have been reached a few at a time.
    public func asked(stats: StatsBook) -> [PracticeItem] {
        noteSet == .growing ? SmallSteps.asked(of: candidates(), stats: stats) : candidates()
    }

    public func nameHelp(for item: PracticeItem, stats: StatsBook) -> SmallSteps.NameHelp {
        namesFade ? SmallSteps.nameHelp(stats[item]) : .none
    }
}
