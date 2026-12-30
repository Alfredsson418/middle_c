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

        /// Whether one of these was played in time at least once.
        func played(_ figures: [RhythmFigure]) -> Bool {
            figures.contains { (book.entries[$0.statsKey]?.correct ?? 0) > 0 }
        }

        func answers(_ mode: String) -> Int {
            book.entries.filter { PracticeHistory.modeID(ofKey: $0.key) == mode }.values.reduce(0) { $0 + $1.correct }
        }

        /// The tunes played through, in any way.
        var tunes: Set<String> {
            Set(found(TuneItem.mode).map { String($0.dropFirst(TuneItem.mode.count + 1).prefix { $0 != "-" }) })
        }

        func learnt(_ keys: Set<String>) -> Bool { keys.allSatisfy { SmallSteps.isLearnt(book.entries[$0]) } }

        /// "Mastered" in the statistics, and not only by a few quick answers.
        private func isMastered(_ key: String) -> Bool {
            guard let stats = book.entries[key], stats.correct >= 5,
                  let score = Mastery.score(stats, measure: Mastery.Measure(mode: PracticeHistory.modeID(ofKey: key))) else { return false }
            return Mastery.tier(for: score) == Mastery.tierCount - 1
        }

        func mastered(of keys: Set<String>) -> Count { Count(done: keys.count(where: isMastered), total: keys.count) }

        /// Everything mastered, or in one mode. The parts of a scale or a groove don't count beside the whole.
        func mastered(_ mode: String? = nil, total: Int) -> Count {
            Count(done: book.entries.keys.count { key in
                (mode == nil || PracticeHistory.modeID(ofKey: key) == mode) && !ModeStanding.isPart(key) && isMastered(key)
            }, total: total)
        }

        /// Items that were right five times or more, with an average within `seconds` (or whatever the mode keeps as its time).
        func within(_ seconds: Double, prefix: String, total: Int) -> Count {
            Count(done: book.entries.count { key, stats in
                key.hasPrefix(prefix) && stats.correct >= 5 && (stats.averageResponseTime ?? .infinity) <= seconds
            }, total: total)
        }

        /// A day with at least this many answers, and this share of them right on the first try.
        func hasDay(answers: Int, accuracy: Double) -> Bool {
            book.history.days.values.contains { modes in
                let day = modes.values.reduce(PracticeActivity(), +)
                return day.judged >= answers && (day.accuracy ?? 0) >= accuracy
            }
        }

        var answers: Int { book.history.days.values.reduce(0) { $0 + $1.values.reduce(0) { $0 + $1.answers } } }

        func hasFinishedStage(of learningPath: LearningPath) -> Bool {
            learningPath.stages.contains { path.reached.contains($0.id) && $0.lessons.allSatisfy(lessons.contains) }
        }

        var hours: Double { book.history.days.values.reduce(0) { $0 + $1.values.reduce(0) { $0 + $1.seconds } } / 3600 }
    }

    /// How much it takes.
    public enum Level: Int, CaseIterable, Sendable {
        case starting, further, mastery

        public var title: String {
            switch self {
            case .starting: "Starting Out"
            case .further: "Getting Further"
            case .mastery: "Mastery"
            }
        }
    }

    /// How far along something counted is.
    public struct Count: Sendable, Equatable {
        public var done: Int
        public var total: Int

        public init(done: Int, total: Int) {
            self.done = min(done, total)
            self.total = total
        }

        var isReached: Bool { total > 0 && done >= total }
        public var share: Double { total == 0 ? 0 : Double(done) / Double(total) }
    }

    /// What isn't in the statistics, and has to be noted when it happens.
    public enum Event: String, Sendable {
        /// A tune with the band, every note found.
        case tuneWithBand
        /// A phrase of the band's played back.
        case answeredBand
        /// Every chord of a backing, under the band's melody.
        case backedBand
        /// A whole song with every dynamic sign heard.
        case songSigns
    }

    /// Kept in the stats file: don't rename.
    public let id: String
    public let title: String
    /// What it's for, as something to do: also shown before it's reached.
    public let detail: String
    /// An SF Symbol, unless there are `letters`.
    public let symbol: String
    /// Up to three letters or digits to show instead.
    public let letters: String?
    public let level: Level
    /// Nil for practice on any.
    public let instrument: Instrument?
    let isReached: @Sendable (Facts) -> Bool
    /// For those that are counted.
    private let counting: (@Sendable (Facts) -> Count)?

    init(_ id: String, _ title: String, _ detail: String, symbol: String = "", letters: String? = nil, level: Level = .further, on instrument: Instrument? = .piano,
         isReached: @escaping @Sendable (Facts) -> Bool) {
        self.id = id
        self.title = title
        self.detail = detail
        self.symbol = symbol
        self.letters = letters
        self.level = level
        self.instrument = instrument
        self.isReached = isReached
        counting = nil
    }

    init(_ id: String, _ title: String, _ detail: String, symbol: String = "", letters: String? = nil, level: Level = .further, on instrument: Instrument? = .piano,
         counting: @escaping @Sendable (Facts) -> Count) {
        self.id = id
        self.title = title
        self.detail = detail
        self.symbol = symbol
        self.letters = letters
        self.level = level
        self.instrument = instrument
        self.counting = counting
        isReached = { counting($0).isReached }
    }

    /// "6 of 9", from the statistics alone. Nil when it isn't counted.
    public func count(in book: StatsBook) -> Count? { counting?(Facts(book: book)) }

    public static func milestone(id: String) -> Milestone? { all.first { $0.id == id } }

    public static func milestones(on instrument: Instrument) -> [Milestone] { all.filter { $0.instrument == nil || $0.instrument == instrument } }

    /// Those that have been reached and aren't in the book yet.
    public static func new(_ facts: Facts) -> [Milestone] {
        all.filter { facts.book.milestones?[$0.id] == nil && $0.isReached(facts) }
    }

    private static let bassNotes = LearningPath.stage(id: "bassClef")!.practice.statsKeys
    private static let trebleNotes = LearningPath.stage(id: "trebleClef")!.practice.statsKeys
    private static let whiteKeys = LearningPath.stage(id: "keys")!.practice.statsKeys

    private static func keys(_ stages: String...) -> Set<String> {
        stages.reduce(into: []) { $0.formUnion(LearningPath.stage(id: $1)!.practice.statsKeys) }
    }
    private static let ledgerLines = keys("grandStaff").subtracting(bassNotes).subtracting(trebleNotes)
    private static let allKeys = keys("accidentals")
    private static let intervals = keys("intervalShapes", "wideIntervals")
    private static let signatures = keys("signatures")
    private static let triads = keys("triads")
    /// Suspended, sixth, ninth and rarer seventh chords, on every root and shown either way.
    private static let colourfulChords: Set<String> = {
        var settings = ChordSettings()
        settings.qualities = Set(ChordQuality.colourful)
        settings.blackKeyRoots = true
        settings.clef = .grand
        return Set(settings.candidates().map(\.statsKey))
    }()
    private static let outsideTheKey = Backing.all.filter { $0.level == .borrowed || $0.level == .changingKey }.map(BackingItem.init)
    private static let swungRhythms = Set(RhythmFigure.swung.map { $0.statsKey(.swing) })

    /// What the statistics rate and measure.
    private static let fromStatistics: [Milestone] = [
        // How well.
        Milestone("firstMastered", "First One Mastered", "Get a note, a chord or anything else rated Mastered", symbol: "star", level: .starting, on: nil) { $0.mastered(total: 1) },
        Milestone("masteringBass", "Mastering Bass", "Have every note on the bass staff rated Mastered", letters: "B", level: .mastery) { $0.mastered(of: bassNotes) },
        Milestone("masteringTreble", "Mastering Treble", "Have every note on the treble staff rated Mastered", letters: "T", level: .mastery) { $0.mastered(of: trebleNotes) },
        Milestone("masteringLedgerLines", "Mastering Ledger Lines", "Master the notes just above and below both staves", symbol: "line.3.horizontal", level: .mastery) { $0.mastered(of: ledgerLines) },
        Milestone("masteringKeys", "Mastering the Keyboard", "Master finding every key by name, black ones too", symbol: "pianokeys.inverse", level: .mastery) { $0.mastered(of: allKeys) },
        Milestone("masteringIntervals", "Mastering Intervals", "Master reading every interval up to an octave", symbol: "arrow.up.and.down", level: .mastery) { $0.mastered(of: intervals) },
        Milestone("masteringSignatures", "Mastering Key Signatures", "Master the major keys with up to two signs", symbol: "number", level: .mastery) { $0.mastered(of: signatures) },
        Milestone("masteringChords", "Mastering Chords", "Master playing the major and minor chords from their symbols", symbol: "square.stack.3d.up.fill", level: .mastery) { $0.mastered(of: triads) },
        Milestone("masteringColours", "Rich Harmony", "Master ten suspended, sixth or ninth chords", symbol: "paintpalette", level: .mastery) {
            Count(done: $0.mastered(of: colourfulChords).done, total: 10)
        },
        Milestone("masteringScales", "Mastering Scales", "Get ten scales rated Mastered", symbol: "stairs", level: .mastery) { $0.mastered("scales", total: 10) },
        Milestone("masteringEar", "Golden Ear", "Master ten sounds by ear", symbol: "ear.badge.waveform", level: .mastery) { $0.mastered("playBack", total: 10) },
        Milestone("masteringTouch", "Mastering Touch", "Have every way of shaping a line rated Mastered", symbol: "hand.point.up.braille", level: .mastery) {
            $0.mastered(of: Set(DynamicsSettings().candidates().map(\.statsKey)))
        },
        Milestone("masteringBalance", "Voicing", "Master bringing out a melody in either hand, and on top of a chord", symbol: "person.wave.2.fill", level: .mastery) {
            $0.mastered(of: Set(Shaping.balances.map { DynamicsItem($0).statsKey }))
        },
        Milestone("masteringConnection", "Seamless", "Have every way of joining notes, with fingers and pedal, rated Mastered", symbol: "link.circle", level: .mastery) {
            $0.mastered(of: Set(ConnectionSettings().candidates().map(\.statsKey)))
        },
        Milestone("masteringCross", "Two Minds", "Master two against three, either way round", symbol: "arrow.triangle.branch", level: .mastery) {
            $0.mastered(of: Set(CrossRhythmSettings().candidates().map(\.statsKey)))
        },
        Milestone("masteringOrnaments", "Filigree", "Have every ornament rated Mastered", symbol: "sparkles", level: .mastery) {
            $0.mastered(of: Set(OrnamentSettings().candidates().map(\.statsKey)))
        },
        Milestone("masteringPads", "Mastering the Pads", "Master finding eight drums on your pads", symbol: "circle.grid.3x3.fill", level: .mastery, on: .drums) { $0.mastered(DrumSettings.padsMode, total: 8) },
        Milestone("fiftyMastered", "Fifty Mastered", "Get fifty things rated Mastered, of any kind", symbol: "star.leadinghalf.filled", on: nil) { $0.mastered(total: 50) },
        Milestone("twoHundredMastered", "Two Hundred Mastered", "Get two hundred things rated Mastered, of any kind", symbol: "star.fill", level: .mastery, on: nil) { $0.mastered(total: 200) },
        // How exactly.
        Milestone("steadyAim", "Steady Aim", "Get 90% right on the first try, in a day of 20 answers or more", symbol: "scope", on: nil) { $0.hasDay(answers: 20, accuracy: 0.9) },
        Milestone("precisionMaster", "Precision Master", "Get 95% right on the first try, in a day of 50 answers or more", symbol: "target", level: .mastery, on: nil) { $0.hasDay(answers: 50, accuracy: 0.95) },
        Milestone("notASlip", "Not a Single Slip", "Get everything right on the first try, in a day of 25 answers or more", symbol: "checkmark.seal", level: .mastery, on: nil) { $0.hasDay(answers: 25, accuracy: 1) },
        Milestone("onTheBeat", "Right on the Beat", "Average within 30 milliseconds of the beat in five kinds of rhythm", symbol: "metronome.fill", level: .mastery) {
            $0.within(0.03, prefix: RhythmFigure.statsPrefix, total: 5)
        },
        Milestone("masteringSwing", "Master of Swing", "Have every kind of swung rhythm rated Mastered", symbol: "figure.dance", level: .mastery) { $0.mastered(of: swungRhythms) },
        Milestone("masteringHarmony", "Home and Away", "Master every backing with cadences, borrowed chords or a change of key", symbol: "house", level: .mastery) {
            $0.mastered(of: Set(outsideTheKey.map(\.statsKey) + Backing.all.filter { $0.level == .cadences }.map { BackingItem($0).statsKey }))
        },
        Milestone("evenFingers", "Even Fingers", "Master three scales in Scale Practice, played evenly", symbol: "waveform.path", level: .mastery) { $0.mastered(ScaleRunItem.mode, total: 3) },
        Milestone("tightDrummer", "Tight Drummer", "Average within 20 milliseconds of the beat on three drums", symbol: "metronome.fill", level: .mastery, on: .drums) {
            $0.within(0.02, prefix: "\(DrumSettings.groovesMode):hit:", total: 3)
        },
        // How fast.
        Milestone("quickEyes", "Quick Eyes", "Read ten different notes in 1.5 seconds or less on average", symbol: "eye") {
            $0.within(Mastery.fluentTime, prefix: PracticeItem.statsPrefix, total: 10)
        },
        Milestone("sprinter", "Sprinter", "Get 20 notes right in one sprint", symbol: "hare") { facts in
            Count(done: facts.book.sprintBests.values.map(\.correct).max() ?? 0, total: 20)
        },
        // How much.
        Milestone("hundredAnswers", "A Hundred Answers", "Answer a hundred questions, of any kind", symbol: "checkmark.circle", level: .starting, on: nil) { Count(done: $0.answers, total: 100) },
        Milestone("thousandAnswers", "A Thousand Answers", "Answer a thousand questions, of any kind", symbol: "chart.bar", on: nil) { Count(done: $0.answers, total: 1000) },
        Milestone("tenThousandAnswers", "Ten Thousand Answers", "Answer ten thousand questions, of any kind", symbol: "chart.bar.fill", level: .mastery, on: nil) { Count(done: $0.answers, total: 10_000) },
    ]

    /// Roughly in the order they come.
    public static let all: [Milestone] = firstTimes + fromStatistics

    private static let firstTimes: [Milestone] = [
        Milestone("firstLesson", "First Lesson", "Finish a lesson", symbol: "book", level: .starting, on: nil) { !$0.lessons.isEmpty },
        Milestone("firstTune", "First Tune", "Play a tune through without a slip", symbol: "music.note", level: .starting) { !$0.found(TuneItem.mode).isEmpty },
        Milestone("tuneWithBand", "First Tune with the Band", "Find every note of a tune while the band plays", symbol: "music.quarternote.3", level: .starting) {
            $0.book.milestoneEvents.contains(Event.tuneWithBand.rawValue)
        },
        Milestone("answeredBand", "Answered the Band", "Play one of the band’s phrases back to it", symbol: "bubble.left.and.bubble.right", level: .starting) {
            $0.book.milestoneEvents.contains(Event.answeredBand.rawValue)
        },
        Milestone("firstSession", "First Daily Session", "Finish a daily session", symbol: "calendar", level: .starting, on: nil) { facts in
            Instrument.allCases.contains { instrument in
                guard let session = facts.book[sessionOn: instrument] else { return false }
                return session.isFinished && session.blocks.indices.contains(where: session.isDone)
            }
        },
        Milestone("firstStage", "First Stage of a Path", "Finish the lessons and practice of a stage on a learning path", symbol: "signpost.right", level: .starting) { facts in
            LearningPath.all.contains(where: facts.hasFinishedStage)
        },
        Milestone("whiteKeys", "Every White Key", "Learn to find every white key by its name", symbol: "pianokeys") { $0.learnt(whiteKeys) },
        Milestone("bassNotes", "All the Bass Notes", "Learn every note on the bass staff", letters: "B") { $0.learnt(bassNotes) },
        Milestone("trebleNotes", "All the Treble Notes", "Learn every note on the treble staff", letters: "T") { $0.learnt(trebleNotes) },
        Milestone("bothHands", "Both Hands Together", "Play a tune with both hands", symbol: "hands.clap", level: .starting) {
            !$0.found(TuneItem.mode, suffixes: ["-both", "-chords"]).isEmpty
        },
        Milestone("tuneWithChords", "A Tune and Its Chords", "Play a tune with chords in the left hand", symbol: "square.stack.3d.up") {
            !$0.found(TuneItem.mode, suffixes: ["-chords"]).isEmpty
        },
        Milestone("backedBand", "One of the Band", "Play every chord of a backing while the band plays the melody", symbol: "music.mic") {
            $0.book.milestoneEvents.contains(Event.backedBand.rawValue)
        },
        Milestone("twelveBars", "Twelve Bars", "Play the chords of a twelve-bar blues without a slip", symbol: "guitars") {
            !$0.found(BackingItem.mode, suffixes: ["twelveBars"]).isEmpty
        },
        Milestone("firstShape", "More Than Notes", "Give a line its shape: louder, softer, or both", symbol: "speaker.wave.3") {
            !$0.found(DynamicsItem.mode, suffixes: ["louder", "softer", "swell"]).isEmpty
        },
        Milestone("firstBalance", "Singer and Band", "Bring out a melody over what goes with it", symbol: "person.wave.2") {
            !$0.found(DynamicsItem.mode, suffixes: Shaping.balances.map(\.rawValue)).isEmpty
        },
        Milestone("songSigns", "As the Composer Wrote It", "Play a whole song with every loud and soft on the page heard", symbol: "music.quarternote.3", level: .mastery) {
            $0.book.milestoneEvents.contains(Event.songSigns.rawValue)
        },
        Milestone("firstPedal", "Foot and Hand", "Change the pedal cleanly from chord to chord", symbol: "link") {
            !$0.found(ConnectionItem.mode, suffixes: [Joining.changes.rawValue]).isEmpty
        },
        Milestone("firstCross", "Not Difficult", "Play a different rhythm in each hand, both of them even", symbol: "point.3.connected.trianglepath.dotted") {
            !$0.found(CrossRhythmItem.mode, suffixes: CrossRhythm.allCases.map(\.rawValue)).isEmpty
        },
        Milestone("firstOrnament", "A Little Sparkle", "Play a crushed note, a mordent, a turn or a trill, and let the tune go on in time", symbol: "sparkle") {
            !$0.found(OrnamentItem.mode, suffixes: OrnamentKind.allCases.map(\.rawValue)).isEmpty
        },
        Milestone("positions", "At Home Anywhere", "Play a tune from each of C, G, D and A", symbol: "hand.raised.fingers.spread") { facts in
            Set(facts.tunes.compactMap { Tune.tune(id: $0)?.position }).count == HandPosition.allCases.count
        },
        Milestone("eightTunes", "Eight Tunes", "Play eight different tunes through", symbol: "music.note.list") { Count(done: $0.tunes.count, total: 8) },
        Milestone("byEar", "Good Listener", "Play back 25 sounds by ear", symbol: "ear", level: .starting) { Count(done: $0.answers("playBack"), total: 25) },
        Milestone("firstRhythm", "In Time", "Play a rhythm with every note on the beat", symbol: "metronome", level: .starting) { facts in
            facts.book.history.days.values.contains { ($0["rhythm"]?.correct ?? 0) > 0 }
        },
        Milestone("firstSwing", "It Swings", "Play swung eighths in time, long-short", symbol: "metronome", level: .starting) { facts in
            swungRhythms.contains { facts.book.entries[$0].map { $0.correct > 0 } ?? false }
        },
        Milestone("firstTriplet", "Three for Two", "Play a rhythm’s triplets in time", symbol: "3.circle", level: .starting) { $0.played(RhythmLevel.triplets.newFigures) },
        Milestone("compoundTime", "Rocking Along", "Play in 6/8 with every note of a beat in time", symbol: "6.circle") { $0.played([.compoundEighths, .compoundLongShort]) },
        Milestone("borrowedChord", "Outside the Key", "Play a backing with borrowed chords, or one that changes key, without a slip", symbol: "arrow.triangle.branch") { facts in
            !facts.found(BackingItem.mode).filter { key in outsideTheKey.contains { $0.statsKey == key } }.isEmpty
        },
        Milestone("firstPhrase", "From the Page", "Play a written melody without a slip", symbol: "doc.text", level: .starting) { !$0.found("sightReading").isEmpty },
        Milestone("fiveScales", "Five Scales", "Play five different scales", symbol: "stairs") {
            Set(($0.found("scales") + $0.found(ScaleRunItem.mode)).compactMap { key in
                // An arpeggio, or the left hand, is still the same scale.
                key.split(separator: ":").dropFirst().first.map { $0.split(separator: "-").prefix(2).joined(separator: "-") }
            }).count >= 5
        },
        Milestone("firstDoubled", "Two at a Time", "Play a scale in thirds or octaves with one hand, without a slip", symbol: "waveform.path") {
            $0.found(ScaleRunItem.mode).contains { key in RunFigure.allCases.contains { $0.isDoubled && key.contains("-\($0.rawValue)") } }
        },
        Milestone("masteringDoubled", "Strong and Loose", "Master six scales in thirds, in octaves or with repeated notes", symbol: "hand.raised.fingers.spread.fill", level: .mastery) { facts in
            let keys = Scale.tonics(for: .major).flatMap { tonic in
                RunFigure.allCases.filter(\.isForOneHand).flatMap { figure in
                    figure.allowedHands.map { ScaleRunItem.statsKey(Scale(tonic: tonic, type: .major), figure: figure, hands: $0) }
                }
            }
            return Count(done: facts.mastered(of: Set(keys)).done, total: 6)
        },
        Milestone("firstArpeggio", "Like a Harp", "Play an arpeggio up and down without a slip", symbol: "waveform.path", level: .starting) {
            $0.found(ScaleRunItem.mode).contains { $0.contains("-\(RunFigure.arpeggio.rawValue)") }
        },
        Milestone("handsTogether", "Side by Side", "Play a scale with both hands without a slip", symbol: "hands.clap") {
            $0.found(ScaleRunItem.mode).contains { $0.hasSuffix("-\(RunHands.both.rawValue)") }
        },
        Milestone("tenChords", "Ten Chords", "Play ten different chords", symbol: "square.stack") { Count(done: $0.found("chords").count, total: 10) },
        Milestone("firstColour", "A Splash of Colour", "Play a suspended, sixth or ninth chord", symbol: "paintbrush", level: .starting) { facts in
            colourfulChords.contains { facts.book.entries[$0].map { $0.correct > 0 } ?? false }
        },
        Milestone("endlessFive", "Off You Go", "Reach step 5 in Endless, in any skill", symbol: "infinity", level: .starting) { Count(done: $0.book.furthestEndless, total: 5) },
        Milestone("endlessFifteen", "Well on the Way", "Reach step 15 in Endless", symbol: "infinity") { Count(done: $0.book.furthestEndless, total: 15) },
        Milestone("endlessThirtyFive", "Nothing New Under the Sun", "Reach step 35 in Endless, past everything new", symbol: "infinity", level: .mastery) { Count(done: $0.book.furthestEndless, total: 35) },
        Milestone("endlessAll", "All-Rounder", "Reach step 10 in all four skills of Endless", symbol: "infinity") { Count(done: $0.book.endlessSkills(at: 10), total: EndlessSkill.allCases.count) },
        Milestone("firstSong", "A Whole Song", "Play a song from start to end, with most of the notes right", symbol: "music.pages") {
            $0.book.songBests.values.contains { $0.share >= 0.8 }
        },
        Milestone("firstSteps", "First Steps Finished", "Finish every stage of First Steps", symbol: "flag.checkered") { facts in
            !facts.path.reached.isEmpty && LearningPath.firstSteps.stages.allSatisfy { facts.path.isDone($0, lessons: facts.lessons) }
        },
        Milestone("goingFurther", "Going Further Finished", "Finish every stage of Going Further", symbol: "mountain.2", level: .mastery) { facts in
            !facts.path.reached.isEmpty && LearningPath.goingFurther.stages.allSatisfy { facts.path.isDone($0, lessons: facts.lessons) }
        },
        Milestone("firstGroove", "First Groove", "Play a groove with every hit on the beat", symbol: "square.grid.3x3", level: .starting, on: .drums) {
            !$0.found(DrumSettings.groovesMode).filter { key in Groove.all.contains { $0.statsKey == key } }.isEmpty
        },
        Milestone("fiveGrooves", "Five Grooves", "Play five different grooves with every hit on the beat", symbol: "square.grid.3x3.fill", on: .drums) {
            $0.found(DrumSettings.groovesMode).filter { key in Groove.all.contains { $0.statsKey == key } }.count >= 5
        },
        Milestone("technique", "Mind and Body", "Finish every Technique lesson", symbol: "figure.seated.side.right") { facts in
            Count(done: TechniqueLessons.all.count { facts.lessons.contains($0.id) }, total: TechniqueLessons.all.count)
        },
        Milestone("tenLessons", "Ten Lessons", "Finish ten lessons", symbol: "books.vertical", on: nil) { $0.lessons.count >= 10 },
        Milestone("tenDays", "Ten Days of Music", "Practise on ten days, whenever they come", letters: "10", on: nil) { Count(done: $0.book.history.days.count, total: 10) },
        Milestone("fiftyDays", "Fifty Days of Music", "Practise on fifty days, whenever they come", letters: "50", on: nil) { Count(done: $0.book.history.days.count, total: 50) },
        Milestone("oneHour", "An Hour of Playing", "Practise for an hour in all", symbol: "clock", level: .starting, on: nil) { $0.hours >= 1 },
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

    /// A few to look forward to: the first ones, and the counted one that's nearest.
    public func nextMilestones(on instrument: Instrument, _ count: Int) -> [Milestone] {
        let ahead = milestones(on: instrument).ahead
        let nearest = ahead.map { ($0, $0.count(in: self)?.share ?? 0) }.filter { $0.1 > 0 }.max { $0.1 < $1.1 }?.0
        guard let nearest, !ahead.prefix(count).contains(where: { $0.id == nearest.id }) else { return Array(ahead.prefix(count)) }
        return ahead.prefix(count - 1) + [nearest]
    }
}
