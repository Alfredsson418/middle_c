import Foundation

/// Something worth remembering, noted once and kept: no points, nothing to lose, and nothing that asks for days in a row.
public struct Milestone: Identifiable, Sendable {
    /// What milestones are decided from.
    public struct Facts: Sendable {
        public var book: StatsBook
        public var lessons: Set<String>
        public var path: PathProgress

        public init(book: StatsBook, lessons: Set<String> = [], path: PathProgress = PathProgress()) {
            self.book = book
            self.lessons = lessons
            self.path = path
        }

        /// Items of a mode that were right at least once. `suffixes` narrows it to keys that end in one of them.
        func found(_ mode: String, suffixes: [String] = [""]) -> [String] {
            book.entries.filter { key, stats in
                stats.correct > 0 && PracticeHistory.modeID(ofKey: key) == mode && suffixes.contains { key.hasSuffix($0) }
            }.map(\.key)
        }

        func answers(_ mode: String) -> Int {
            book.entries.filter { PracticeHistory.modeID(ofKey: $0.key) == mode }.values.reduce(0) { $0 + $1.correct }
        }

        /// The tunes played through, in any way.
        var tunes: Set<String> {
            Set(found(TuneItem.mode).map { String($0.dropFirst(TuneItem.mode.count + 1).prefix { $0 != "-" }) })
        }

        func learnt(_ keys: Set<String>) -> Bool { keys.allSatisfy { SmallSteps.isLearnt(book.entries[$0]) } }

        func hasFinishedStage(of learningPath: LearningPath) -> Bool {
            learningPath.stages.contains { path.reached.contains($0.id) && $0.lessons.allSatisfy(lessons.contains) }
        }

        var hours: Double { book.history.days.values.reduce(0) { $0 + $1.values.reduce(0) { $0 + $1.seconds } } / 3600 }
    }

    /// What isn't in the statistics, and has to be noted when it happens.
    public enum Event: String, Sendable {
        /// A tune with the band, every note found.
        case tuneWithBand
        /// A phrase of the band's played back.
        case answeredBand
    }

    /// Kept in the stats file: don't rename.
    public let id: String
    public let title: String
    /// What it's for, as something to do: also shown before it's reached.
    public let detail: String
    /// An SF Symbol.
    public let symbol: String
    /// Nil for practice on any.
    public let instrument: Instrument?
    let isReached: @Sendable (Facts) -> Bool

    init(_ id: String, _ title: String, _ detail: String, symbol: String, on instrument: Instrument? = .piano,
         isReached: @escaping @Sendable (Facts) -> Bool) {
        self.id = id
        self.title = title
        self.detail = detail
        self.symbol = symbol
        self.instrument = instrument
        self.isReached = isReached
    }

    public static func milestone(id: String) -> Milestone? { all.first { $0.id == id } }

    public static func milestones(on instrument: Instrument) -> [Milestone] { all.filter { $0.instrument == nil || $0.instrument == instrument } }

    /// Those that have been reached and aren't in the book yet.
    public static func new(_ facts: Facts) -> [Milestone] {
        all.filter { facts.book.milestones?[$0.id] == nil && $0.isReached(facts) }
    }

    private static let bassNotes = LearningPath.stage(id: "bassClef")!.practice.statsKeys
    private static let trebleNotes = LearningPath.stage(id: "trebleClef")!.practice.statsKeys
    private static let whiteKeys = LearningPath.stage(id: "keys")!.practice.statsKeys

    /// Roughly in the order they come.
    public static let all: [Milestone] = [
        Milestone("firstLesson", "First Lesson", "Finish a lesson", symbol: "book", on: nil) { !$0.lessons.isEmpty },
        Milestone("firstTune", "First Tune", "Play a tune through without a slip", symbol: "music.note") { !$0.found(TuneItem.mode).isEmpty },
        Milestone("tuneWithBand", "First Tune with the Band", "Find every note of a tune while the band plays", symbol: "music.quarternote.3") {
            $0.book.milestoneEvents.contains(Event.tuneWithBand.rawValue)
        },
        Milestone("answeredBand", "Answered the Band", "Play one of the band’s phrases back to it", symbol: "bubble.left.and.bubble.right") {
            $0.book.milestoneEvents.contains(Event.answeredBand.rawValue)
        },
        Milestone("firstSession", "First Daily Session", "Finish a daily session", symbol: "calendar", on: nil) { facts in
            Instrument.allCases.contains { instrument in
                guard let session = facts.book[sessionOn: instrument] else { return false }
                return session.isFinished && session.blocks.indices.contains(where: session.isDone)
            }
        },
        Milestone("firstStage", "First Stage of a Path", "Finish the lessons and practice of a stage on a learning path", symbol: "signpost.right") { facts in
            LearningPath.all.contains(where: facts.hasFinishedStage)
        },
        Milestone("whiteKeys", "Every White Key", "Learn to find every white key by its name", symbol: "pianokeys") { $0.learnt(whiteKeys) },
        Milestone("bassNotes", "All the Bass Notes", "Learn every note on the bass staff", symbol: "b.circle") { $0.learnt(bassNotes) },
        Milestone("trebleNotes", "All the Treble Notes", "Learn every note on the treble staff", symbol: "t.circle") { $0.learnt(trebleNotes) },
        Milestone("bothHands", "Both Hands Together", "Play a tune with both hands", symbol: "hands.clap") {
            !$0.found(TuneItem.mode, suffixes: ["-both", "-chords"]).isEmpty
        },
        Milestone("tuneWithChords", "A Tune and Its Chords", "Play a tune with chords in the left hand", symbol: "square.stack.3d.up") {
            !$0.found(TuneItem.mode, suffixes: ["-chords"]).isEmpty
        },
        Milestone("positions", "At Home Anywhere", "Play a tune from each of C, G, D and A", symbol: "hand.raised.fingers.spread") { facts in
            Set(facts.tunes.compactMap { Tune.tune(id: $0)?.position }).count == HandPosition.allCases.count
        },
        Milestone("eightTunes", "Eight Tunes", "Play eight different tunes through", symbol: "music.note.list") { $0.tunes.count >= 8 },
        Milestone("byEar", "Good Listener", "Play back 25 sounds by ear", symbol: "ear") { $0.answers("playBack") >= 25 },
        Milestone("firstRhythm", "In Time", "Play a rhythm with every note on the beat", symbol: "metronome") { facts in
            facts.book.history.days.values.contains { ($0["rhythm"]?.correct ?? 0) > 0 }
        },
        Milestone("firstPhrase", "From the Page", "Play a written melody without a slip", symbol: "doc.text") { !$0.found("sightReading").isEmpty },
        Milestone("fiveScales", "Five Scales", "Play five different scales", symbol: "stairs") {
            Set(($0.found("scales") + $0.found(ScaleRunItem.mode)).compactMap { $0.split(separator: ":").dropFirst().first }).count >= 5
        },
        Milestone("tenChords", "Ten Chords", "Play ten different chords", symbol: "square.stack") { $0.found("chords").count >= 10 },
        Milestone("firstSong", "A Whole Song", "Play a song from start to end, with most of the notes right", symbol: "music.pages") {
            $0.book.songBests.values.contains { $0.share >= 0.8 }
        },
        Milestone("firstSteps", "First Steps Finished", "Finish every stage of First Steps", symbol: "flag.checkered") { facts in
            !facts.path.reached.isEmpty && LearningPath.firstSteps.stages.allSatisfy { facts.path.isDone($0, lessons: facts.lessons) }
        },
        Milestone("firstGroove", "First Groove", "Play a groove with every hit on the beat", symbol: "square.grid.3x3", on: .drums) {
            !$0.found(DrumSettings.groovesMode).filter { key in Groove.all.contains { $0.statsKey == key } }.isEmpty
        },
        Milestone("fiveGrooves", "Five Grooves", "Play five different grooves with every hit on the beat", symbol: "square.grid.3x3.fill", on: .drums) {
            $0.found(DrumSettings.groovesMode).filter { key in Groove.all.contains { $0.statsKey == key } }.count >= 5
        },
        Milestone("tenLessons", "Ten Lessons", "Finish ten lessons", symbol: "books.vertical", on: nil) { $0.lessons.count >= 10 },
        Milestone("tenDays", "Ten Days of Music", "Practise on ten days, whenever they come", symbol: "10.circle", on: nil) { $0.book.history.days.count >= 10 },
        Milestone("fiftyDays", "Fifty Days of Music", "Practise on fifty days, whenever they come", symbol: "50.circle", on: nil) { $0.book.history.days.count >= 50 },
        Milestone("oneHour", "An Hour of Playing", "Practise for an hour in all", symbol: "clock", on: nil) { $0.hours >= 1 },
        Milestone("tenHours", "Ten Hours of Playing", "Practise for ten hours in all", symbol: "hourglass", on: nil) { $0.hours >= 10 },
    ]
}

extension StatsBook {
    /// Keeps what was reached, once. `day` is nil when it's only known that it happened some time before.
    public mutating func keep(_ new: [Milestone], on day: PracticeDay?) {
        var kept = milestones ?? [:]
        for milestone in new where kept[milestone.id] == nil { kept[milestone.id] = day?.id ?? "" }
        milestones = kept
    }

    /// The reached ones, latest first, and then the rest in the order they come.
    public func milestones(on instrument: Instrument) -> (reached: [(milestone: Milestone, day: PracticeDay?)], ahead: [Milestone]) {
        let all = Milestone.milestones(on: instrument), kept = milestones ?? [:]
        let reached = all.enumerated().compactMap { index, milestone in kept[milestone.id].map { (index, milestone, $0) } }
            .sorted { ($0.2, $0.0) > ($1.2, $1.0) }
            .map { (milestone: $0.1, day: $0.2.isEmpty ? nil : PracticeDay(id: $0.2)) }
        return (reached, all.filter { kept[$0.id] == nil })
    }
}
