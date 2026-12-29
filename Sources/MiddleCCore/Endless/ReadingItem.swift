/// A piece made up for a step of Endless, for one hand or both.
///
/// It counts as practice of Endless in the history, and its bars, two at a time, as phrases in Sight-Reading Phrases, so that a
/// long piece with a slip in it isn't all wrong.
public struct ReadingItem: QuizItem {
    public let track: ReadingTrack
    public let step: Int
    public let passage: SongPassage
    /// What's in it for the first time.
    public let news: [ReadingChange]
    /// Every key to press, moment by moment, with how it's written.
    public let pitches: [SpelledPitch]

    public var score: Score { passage.score }

    init(track: ReadingTrack, step: Int, score: Score, news: [ReadingChange] = []) {
        self.track = track
        self.step = step
        self.news = news
        passage = SongPassage(score)
        pitches = passage.moments.flatMap { moment in moment.notes.map { score.events[$0[0].event].notes[$0[0].note].pitch } }
    }

    public static func == (a: ReadingItem, b: ReadingItem) -> Bool { a.track == b.track && a.step == b.step && a.score == b.score }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(track)
        hasher.combine(step)
        hasher.combine(score)
    }

    public var pitch: SpelledPitch { pitches[0] }

    public var statsKey: String {
        switch track {
        case .right: PhraseItem.statsKey(clef: .treble, key: score.key)
        case .left: PhraseItem.statsKey(clef: .bass, key: score.key)
        case .both: PhraseItem.statsKey(hands: .together, key: score.key)
        }
    }

    public var historyMode: String { EndlessSettings.mode }

    public var timedNoteCount: Int { pitches.count }

    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer { .groups(passage.moments.map(\.keys)) }

    // MARK: How it went

    /// Indices into `pitches` of what starts together.
    private var moments: [[Int]] {
        var next = 0
        return passage.moments.map { moment in
            defer { next += moment.keys.count }
            return Array(next..<next + moment.keys.count)
        }
    }

    /// One per pitch: right, or found after a miss; nil for what's still to come. In time, whether the key was right.
    public func marks(played: [Int], tempo: TempoResult? = nil) -> [PhraseItem.Mark?] {
        if let tempo { return tempo.marks.map { $0.map { $0.isRightKey ? .right : .missed } } }
        return PhraseItem.walk(played, moments: moments, keys: pitches.map(\.midiNumber)).marks
    }

    /// For drawing.
    public func marks(_ marks: [TempoResult.Mark?]) -> [SongPassage.NoteRef: TempoResult.Mark] {
        let refs = passage.moments.flatMap(\.notes)
        return Dictionary(uniqueKeysWithValues: zip(refs, marks).flatMap { refs, mark in mark.map { mark in refs.map { ($0, mark) } } ?? [] })
    }

    /// The note to play next: the first one open.
    public func nextIndex(played: [Int]) -> Int? {
        PhraseItem.walk(played, moments: moments, keys: pitches.map(\.midiNumber)).open.first
    }

    /// The tick of a note's moment.
    public func tick(of note: Int) -> Int { passage.moments[moments.firstIndex { $0.contains(note) } ?? 0].tick }

    /// How much of it was right at the first try, 0…1. In time, a right key off the beat counts for half, and each extra one takes one away.
    public func share(played: [Int], tempo: TempoResult? = nil) -> Double {
        guard let tempo else { return Double(marks(played: played).count { $0 == .right }) / Double(pitches.count) }
        let points = tempo.marks.reduce(0.0) { $0 + ($1 == .right ? 1 : $1?.isRightKey == true ? 0.5 : 0) }
        return max(0, points - Double(tempo.extras)) / Double(pitches.count)
    }

    public func results(played: [Int], tempo: TempoResult?, isCorrect: Bool) -> [(key: String, isCorrect: Bool)] {
        let marks = marks(played: played, tempo: tempo)
        let spans = Dictionary(grouping: zip(passage.moments, moments)) { score.bar(atTick: $0.0.tick) / 2 }
        return spans.sorted { $0.key < $1.key }.map { _, moments in
            (statsKey, moments.allSatisfy { $0.1.allSatisfy { marks[$0] == .right } })
        }
    }

    /// "in the left hand", when all that was missed was in one of two.
    public func hand(ofMissed marks: [PhraseItem.Mark?]) -> String? {
        guard track == .both else { return nil }
        let refs = passage.moments.flatMap(\.notes)
        let staves = Set(zip(refs, marks).filter { $0.1 == .missed }.map { score.events[$0.0[0].event].staff })
        guard staves.count == 1, let staff = staves.first else { return nil }
        return staff == 0 ? "in the right hand" : "in the left hand"
    }
}

extension ReadingItem: HintingItem {
    public func position(in judge: AnswerJudge) -> Int { nextIndex(played: judge.played) ?? 0 }

    public func hint(_ miss: Miss) -> String {
        let hint = NoteHint(pitches[min(miss.position, pitches.count - 1)], played: miss.key, usesFlats: score.key.fifths < 0)
        return miss.isShown ? hint.answer(miss.naming) : hint.onTheStaff(miss.naming)
    }
}

extension PracticeSettings {
    /// A new piece at the player's step.
    public func nextReading(stats: StatsBook, excluding previous: ReadingItem?, using rng: inout some RandomNumberGenerator) -> ReadingItem {
        let track = endless.track, level = stats.readingLevel(track)
        let news = ReadingStep.news(after: level.introduced, through: level.step, track: track)
        let step = ReadingStep(level.step, track: track)
        let composer = ReadingComposer(step: step, track: track, stats: stats)
        // What's new is surely in it at first, and then often.
        let focus = news.last ?? (Int.random(in: 0..<10, using: &rng) < 6 ? step.change : nil)
        var item = composer.piece(focus: focus, news: news, using: &rng)
        for _ in 0..<5 where item == previous { item = composer.piece(focus: focus, news: news, using: &rng) }
        return item
    }
}

extension StatsBook {
    public func readingLevel(_ track: ReadingTrack) -> ReadingLevel { readingLevels[track.rawValue] ?? ReadingLevel() }

    /// The furthest step on any track, or 0 for someone who hasn't gone a step yet.
    public var furthestReading: Int { ReadingTrack.allCases.map { readingLevel($0).furthest }.filter { $0 > 1 }.max() ?? 0 }

    /// Moves the level after a piece. One from another step than the player is on now doesn't count.
    @discardableResult
    public mutating func recordReading(_ item: ReadingItem, share: Double) -> ReadingLevel.Move? {
        var level = readingLevel(item.track)
        guard level.step == item.step else { return nil }
        defer { readingLevels[item.track.rawValue] = level }
        return level.record(share: share)
    }

    public mutating func moveReading(_ track: ReadingTrack, by steps: Int) {
        var level = readingLevel(track)
        level.move(by: steps)
        readingLevels[track.rawValue] = level
    }
}
