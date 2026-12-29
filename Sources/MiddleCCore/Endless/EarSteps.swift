/// Everything that decides how hard it is to play back what's heard.
public struct EarDemand: Sendable, Equatable {
    /// Single notes, in half steps above C.
    public var notes = [0, 2, 4]
    public var intervals: [Int] = []
    public var directions: [PlayBackDirection] = [.up]
    public var qualities: [ChordQuality] = []
    /// The longest melody; 0 before there are any.
    public var melody = 0
    /// The widest jump in one, in steps of the scale.
    public var leap = 1
    /// Melodies in keys other than C, whose first note is shown.
    public var hasOtherKeys = false
    /// Melodies with notes that aren't in the key.
    public var hasOutsideNotes = false
    /// 0 to 1: how many jumps there are.
    public var busyness = 0.0
}

public enum EarChange: EndlessChange {
    case notes([Int]), intervals([Int]), downwards, chords([ChordQuality]), melody(Int), leap(Int), otherKeys, outsideNotes, busier

    public func apply(to demand: inout EarDemand) {
        switch self {
        case .notes(let notes): demand.notes += notes
        case .intervals(let intervals): demand.intervals += intervals
        case .downwards: demand.directions = [.up, .down]
        case .chords(let qualities): demand.qualities += qualities
        case .melody(let length): demand.melody = length
        case .leap(let leap): demand.leap = leap
        case .otherKeys: demand.hasOtherKeys = true
        case .outsideNotes: demand.hasOutsideNotes = true
        case .busier: demand.busyness = min(1, demand.busyness + 0.1)
        }
    }

    public var title: String {
        switch self {
        case .notes(let notes): switch notes.count {
            case 2: "Five notes"
            case 3: "A whole octave"
            default: "The black keys"
            }
        case .intervals(let intervals): intervals.map { PlayBackItem.intervalName($0).capitalizedFirst }.joined(separator: " and ")
        case .downwards: "Intervals downwards"
        case .chords([.major, .minor]): "Major and minor chords"
        case .chords(let qualities): ChordQuality.title(qualities)
        case .melody(let length): "Melodies of \(length) notes"
        case .leap(let leap): leap == 2 ? "Melodies with small jumps" : "Melodies with bigger jumps"
        case .otherKeys: "Melodies in other keys"
        case .outsideNotes: "Notes outside the key"
        case .busier: "Livelier melodies"
        }
    }

    public var tip: String {
        switch self {
        case .notes(let notes): switch notes.count {
            case 2: "You hear C first. Hum up from it, step by step, until you meet the note."
            case 3: "High notes sound close to the C above. Try coming down to them from there."
            default: "A note between two you know: is it a little higher than the one you thought of, or a little lower?"
            }
        case .intervals(let intervals): Self.tip(interval: intervals[0])
        case .downwards: "The second note can be lower now. Hum both, and hear which way you go before you ask how far."
        case .chords(let qualities): Self.tip(chord: qualities[0])
        case .melody(3): "Three notes in a row. You hear C first, then the melody. Find the first note, then listen for up, down and how far."
        case .melody: "One note more to keep in mind. Hum it all before you play; you can hear it again as often as you like."
        case .leap(let leap): leap == 2 ? "Not every move is a step now. A small jump skips one white key." : "Moves of a 4th or a 5th come up. They sound open, where steps sound close."
        case .otherKeys: "It may start from another note than C. That note is played first, and marked on the keyboard: it’s home now."
        case .outsideNotes: "A note that isn’t in the scale leans hard on the one after it. Listen for where it wants to go."
        case .busier: "More jumps, and fewer steps to hold on to."
        }
    }

    private static func tip(interval: Int) -> String {
        switch interval {
        case 1: "The smallest there is: right next door, and tense."
        case 2: "A major 2nd is a step, as from do to re. A perfect 5th is wide, open and calm."
        case 3: "A minor 3rd is a small jump with a darker sound than the major one."
        case 4: "A major 3rd is a small, bright jump: the two lowest notes of a major chord."
        case 5: "A perfect 4th sounds like a call or a fanfare. An octave is the same note again, higher."
        case 6: "Exactly half an octave. It sounds restless, as if it had to go on."
        case 8: "A minor 6th is wide and wistful: a half step more than a 5th."
        case 9: "A major 6th is wide and warm, a whole step more than a 5th."
        default: "Nearly an octave: a minor 7th is a whole step short of it, a major 7th only a half step, and sharper."
        }
    }

    private static func tip(chord: ChordQuality) -> String {
        switch chord {
        case .major, .minor: "Major sounds bright, minor darker. The lowest note is marked; the one in the middle makes the difference."
        case .diminished, .augmented: "Neither sounds at rest. Diminished is narrow and tense, augmented wide and dreamlike."
        case .dominant7: "A major chord with a note on top that wants to go on somewhere."
        case .major7, .minor7: "Four notes, both of them soft. Major seventh floats, minor seventh is mellow."
        case .halfDiminished7, .diminished7: "Both are tense. In the diminished seventh every gap is the same: three half steps."
        case .suspended4, .suspended2: "Open, neither bright nor dark. In sus4 the middle note leans down to where the 3rd would be; sus2 is calmer."
        case .added9, .major6: "Major, with a glow. The 9th shines on top, well above the rest; the 6th sits close, right above the 5th."
        case .dominant9, .major9, .minor9: "Five notes. Find the seventh chord first, major, minor or dominant, and then the 9th on top."
        case .dominant7Suspended4, .minor6: "7sus4 waits without a 3rd. The minor sixth is dark, with one bright note on top."
        case .minorMajor7, .augmented7: "Rare and restless. One is a minor chord with a sharp edge on top, the other a dominant seventh stretched in the middle."
        }
    }

    public var lesson: String? {
        switch self {
        case .notes(let notes): notes.count == 2 ? "playBack.stepsFromC" : nil
        case .melody(3): "playBack.melodies"
        case .intervals([2, 7]): "playBack.intervals"
        case .intervals(let intervals): intervals[0] <= 4 ? "intervals.small" : intervals[0] <= 6 ? "intervals.middle" : "intervals.large"
        case .chords([.major, .minor]): "playBack.chords"
        case .chords(let qualities): qualities[0].group.lesson
        case .otherKeys: "scales.major"
        default: nil
        }
    }

    public var kind: Int {
        switch self {
        case .notes: 0
        case .intervals(let intervals): 100 + intervals[0]
        case .downwards: 1
        case .chords(let qualities): 200 + ChordQuality.allCases.firstIndex(of: qualities[0])!
        case .melody: 2
        case .leap: 3
        case .otherKeys: 4
        case .outsideNotes: 5
        case .busier: 6
        }
    }
}

public struct EarStep: Sendable, Equatable {
    public let number: Int
    public let demand: EarDemand
    public let change: EarChange?

    public init(_ number: Int) {
        let step = Self.plan.step(number)
        self.number = max(1, number)
        demand = step.demand
        change = step.change
    }

    static var plan: EndlessPlan<EarChange> {
        EndlessPlan(start: EarDemand(), new: [
            .notes([5, 7]), .melody(3), .intervals([2, 7]), .notes([9, 11, 12]), .chords([.major, .minor]), .intervals([4]), .leap(2), .melody(4), .downwards,
            .intervals([5, 12]), .notes([1, 3, 6, 8, 10]), .intervals([3]), .chords([.diminished, .augmented]), .melody(5), .leap(4), .intervals([9]),
            .otherKeys, .chords([.dominant7]), .intervals([1]), .melody(6), .outsideNotes, .intervals([6]), .chords([.major7, .minor7]), .intervals([8]),
            .chords([.suspended4, .suspended2]), .melody(7), .intervals([10, 11]), .chords([.added9, .major6]), .chords([.halfDiminished7, .diminished7]),
            .chords([.dominant9, .major9, .minor9]), .chords([.dominant7Suspended4, .minor6]), .chords([.minorMajor7, .augmented7]),
        ]) { index, demand in index.isMultiple(of: 2) ? .busier : .melody(demand.melody + 1) }
    }

    public static func news(after: Int, through: Int) -> [EarChange] { plan.news(after: after, through: through) }
}

/// Something to play back, made up for a step. Its stats are Play It Back's.
public struct EarItem: QuizItem {
    public let step: Int
    public let sound: PlayBackItem
    /// Played first for a note or a melody: home.
    public let home: Int
    public let news: [EndlessNews]

    init(step: Int, sound: PlayBackItem, home: Int? = nil, news: [EndlessNews] = []) {
        self.step = step
        self.sound = sound
        self.home = home ?? sound.referenceMIDI
        self.news = news
    }

    public static func == (a: EarItem, b: EarItem) -> Bool { a.step == b.step && a.sound == b.sound && a.home == b.home }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(step)
        hasher.combine(sound)
        hasher.combine(home)
    }

    /// The key that's shown: where an interval or chord starts, or home when it isn't C.
    public var givenNote: Int? { sound.givenNote ?? (home % 12 == 0 ? nil : home) }

    public var pitch: SpelledPitch { sound.pitch }
    public var statsKey: String { sound.statsKey }
    public var historyMode: String { EndlessSettings.mode }
    public var answerKeys: [Int] { sound.answerKeys }
    public var timedNoteCount: Int { sound.timedNoteCount }
    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer { sound.expectation(acceptAnyOctave: acceptAnyOctave) }

    /// Play It Back's melodies are short and in C. Others have stats of their own.
    public func results(played: [Int], tempo: TempoResult?, isCorrect: Bool) -> [(key: String, isCorrect: Bool)] {
        let isTheirs = sound.sound.melodyLength.map { home % 12 == 0 && PlayBackSettings.melodyLengthChoices.contains($0) } ?? true
        return [(isTheirs ? statsKey : "\(EndlessSettings.mode):melody", isCorrect)]
    }

    /// How much of it was right at the first try, 0…1.
    public func share(isCorrect: Bool, mistakes: Int) -> Double {
        if isCorrect { return 1 }
        return sound.isTogether || sound.notes.count == 1 ? 0 : max(0, 1 - Double(mistakes) / Double(sound.notes.count))
    }
}

extension EarItem: HintingItem {
    public func hint(_ miss: Miss) -> String { sound.hint(miss) }
}

extension PlayBackItem.Sound {
    var melodyLength: Int? { if case .melody(let notes) = self { notes.count } else { nil } }
}

extension PracticeSettings {
    public func nextEar(stats: StatsBook, excluding previous: EarItem?, using rng: inout some RandomNumberGenerator) -> EarItem {
        let level = stats.level(.ear), step = EarStep(level.step), demand = step.demand
        let news = EarStep.news(after: level.introduced, through: level.step)
        let shown = news.map(EndlessNews.init)
        // Of what's new, half the questions, or more while it's quite new.
        let focus = Int.random(in: 0..<10, using: &rng) < (news.isEmpty ? 4 : 6) ? news.randomElement(using: &rng) ?? step.change : nil

        func melody() -> EarItem {
            let shortest = min(3, demand.melody), length = if case .melody = focus { demand.melody } else { Int.random(in: max(shortest, demand.melody - 2)...demand.melody, using: &rng) }
            for _ in 0..<40 {
                let item = Self.melody(length: length, demand: demand, step: step.number, focus: focus, news: shown, using: &rng)
                if item != previous { return item }
            }
            return Self.melody(length: length, demand: demand, step: step.number, focus: focus, news: shown, using: &rng)
        }
        func item(_ sounds: [PlayBackItem]) -> EarItem {
            let sound = WeightedSelector().select(from: sounds, stats: stats, excluding: previous?.sound, using: &rng) ?? sounds[0]
            return EarItem(step: step.number, sound: sound, news: shown)
        }
        func notes(_ offsets: [Int]) -> [PlayBackItem] { offsets.map { PlayBackItem(midi: 60 + $0, octaveMatters: false) } }
        // Starts within an octave, so that everything stays in the middle of the keyboard.
        func intervals(_ sizes: [Int], _ directions: [PlayBackDirection]) -> [PlayBackItem] {
            sizes.flatMap { size in directions.flatMap { direction in
                [0, 2, 4, 5, 7, 9, 11].map { PlayBackItem(midi: 60 + $0, octaveMatters: false, sound: .interval(semitones: size, direction)) }
            } }
        }
        func chords(_ qualities: [ChordQuality]) -> [PlayBackItem] {
            qualities.flatMap { quality in [0, 2, 4, 5, 7, 9].map { PlayBackItem(midi: 60 + $0, octaveMatters: false, sound: .chord(quality)) } }
        }

        switch focus {
        case .notes(let offsets): return item(notes(offsets))
        case .intervals(let sizes): return item(intervals(sizes, demand.directions))
        case .downwards: return item(intervals(demand.intervals, [.down]))
        case .chords(let qualities): return item(chords(qualities))
        case .melody, .leap, .otherKeys, .outsideNotes, .busier: return melody()
        case nil: break
        }
        // Single notes fade out as there's more to hear.
        let kinds = [(1, PlayBackExercise.note), (demand.intervals.isEmpty ? 0 : 2, .interval), (demand.qualities.isEmpty ? 0 : 2, .chord), (demand.melody > 0 ? 3 : 0, .melody)]
        return switch kinds.flatMap({ Array(repeating: $0.1, count: $0.0) }).randomElement(using: &rng)! {
        case .note: item(notes(demand.notes))
        case .interval: item(intervals(demand.intervals, demand.directions))
        case .chord: item(chords(demand.qualities))
        case .melody: melody()
        }
    }

    /// In a major key, from a note of its chord to another one, mostly in steps. Never the same note twice in a row.
    private static func melody(length: Int, demand: EarDemand, step: Int, focus: EarChange?, news: [EndlessNews],
                               using rng: inout some RandomNumberGenerator) -> EarItem {
        let scale = [0, 2, 4, 5, 7, 9, 11, 12]
        let isElsewhere = focus == .otherKeys || (demand.hasOtherKeys && Int.random(in: 0..<3, using: &rng) == 0)
        let home = isElsewhere ? [55, 57, 58, 62, 63, 64, 65].randomElement(using: &rng)! : 60
        var degrees = [[0, 2, 4].randomElement(using: &rng)!]
        while degrees.count < length {
            let last = degrees.last!, isEnd = degrees.count == length - 1
            var moves = (-demand.leap...demand.leap).filter { $0 != 0 && scale.indices.contains(last + $0) }
            if isEnd, moves.contains(where: { [0, 2, 4, 7].contains(last + $0) }) { moves = moves.filter { [0, 2, 4, 7].contains(last + $0) } }
            let steps = moves.filter { abs($0) == 1 }, jumps = moves.filter { abs($0) > 1 }
            let jumpsNow = !jumps.isEmpty && Double.random(in: 0..<1, using: &rng) < 0.25 + demand.busyness / 2
            degrees.append(last + (jumpsNow || steps.isEmpty ? jumps : steps).randomElement(using: &rng)!)
        }
        if case .leap(let leap) = focus, length > 1, !zip(degrees, degrees.dropFirst()).contains(where: { abs($0 - $1) > leap / 2 }) {
            // One jump at least, up or down from the first note.
            degrees[0] = [degrees[1] - leap, degrees[1] + leap].first(where: scale.indices.contains) ?? degrees[0]
        }
        var notes = degrees.map { home + scale[$0] }
        if demand.hasOutsideNotes, length > 3, focus == .outsideNotes || Int.random(in: 0..<3, using: &rng) == 0 {
            // From a half step below into a note that's a whole step above the one replaced.
            let places = notes.indices.dropFirst().dropLast().filter { !scale.contains((notes[$0 + 1] - 1 - home) % 12) && notes[$0 - 1] != notes[$0 + 1] - 1 && notes[$0 + 1] > home }
            if let place = places.randomElement(using: &rng) { notes[place] = notes[place + 1] - 1 }
        }
        return EarItem(step: step, sound: PlayBackItem(midi: notes[0], octaveMatters: false, sound: .melody(notes)), home: home, news: news)
    }
}
