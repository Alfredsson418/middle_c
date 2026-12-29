/// What Endless practises: reading for one hand or both, each with a level of its own.
public enum ReadingTrack: String, CaseIterable, Codable, Sendable {
    case right, left, both

    public var title: String {
        switch self {
        case .right: "Right Hand"
        case .left: "Left Hand"
        case .both: "Both Hands"
        }
    }

    var clefs: [Clef] {
        switch self {
        case .right: [.treble]
        case .left: [.bass]
        case .both: [.treble, .bass]
        }
    }
}

/// How far the melody goes.
public enum ReadingRange: Int, Sendable, Comparable {
    case fiveNotes, octave, staff, oneLedgerLine, twoLedgerLines

    public static func < (a: ReadingRange, b: ReadingRange) -> Bool { a.rawValue < b.rawValue }

    func notes(_ clef: Clef) -> NoteRange {
        func range(_ low: Letter, _ lowOctave: Int, _ high: Letter, _ highOctave: Int) -> NoteRange {
            NoteRange(low: SpelledPitch(low, octave: lowOctave), high: SpelledPitch(high, octave: highOctave))
        }
        return switch (clef, self) {
        case (.treble, .fiveNotes): range(.c, 4, .g, 4)
        case (.treble, .octave): range(.c, 4, .c, 5)
        case (.treble, .staff): range(.c, 4, .g, 5)
        case (.treble, .oneLedgerLine): range(.b, 3, .b, 5)
        case (.treble, .twoLedgerLines): range(.g, 3, .d, 6)
        case (.bass, .fiveNotes): range(.c, 3, .g, 3)
        case (.bass, .octave): range(.c, 3, .c, 4)
        case (.bass, .staff): range(.f, 2, .c, 4)
        case (.bass, .oneLedgerLine): range(.d, 2, .d, 4)
        case (.bass, .twoLedgerLines): range(.b, 1, .f, 4)
        }
    }
}

/// What one hand does under the other's melody, from easy to hard.
public enum ReadingAccompaniment: Int, CaseIterable, Sendable {
    /// One note a bar.
    case wholeBars
    case halfBars
    /// Two notes held together.
    case fifths
    /// A chord's notes one at a time.
    case brokenChords
    case triads
    /// The same twice as fast, low-high-middle-high.
    case fastBrokenChords
    /// A melody of its own.
    case secondMelody

    /// These can go in either hand.
    var isHeld: Bool { self == .wholeBars || self == .halfBars || self == .fifths || self == .triads }
}

/// Everything that decides how hard a piece is.
public struct ReadingDemand: Sendable, Equatable {
    public var range = ReadingRange.fiveNotes
    public var bars = 2
    /// The widest jump, in staff positions: 2 is a 3rd.
    public var leap = 2
    /// Sharps or flats in the key.
    public var signs = 0
    public var rhythm = RhythmLevel.quarters
    public var hasThreeBeats = false
    public var hasSixEight = false
    public var hasTriplets = false
    /// Sharps, flats and naturals that aren't in the key.
    public var hasAccidentals = false
    /// Notes at once in the melody's hand.
    public var together = 1
    /// For both hands.
    public var accompaniments: [ReadingAccompaniment] = []
    /// The melody can be in the left hand.
    public var swapsHands = false
    /// 0 to 1: how much there is of short notes and jumps.
    public var busyness = 0.0
    /// For playing with the beat.
    public var bpm = 60
}

/// The one thing a step makes harder.
public enum ReadingChange: Sendable, Hashable {
    case range(ReadingRange), bars(Int), leap(Int), signs(Int), rhythm(RhythmLevel)
    case threeBeats, sixEight, triplets, accidentals, together(Int)
    case accompaniment(ReadingAccompaniment), swappedHands
    case busier

    func apply(to demand: inout ReadingDemand) {
        switch self {
        case .range(let range): demand.range = range
        case .bars(let bars): demand.bars = bars
        case .leap(let leap): demand.leap = leap
        case .signs(let signs): demand.signs = signs
        case .rhythm(let level): demand.rhythm = level
        case .threeBeats: demand.hasThreeBeats = true
        case .sixEight: demand.hasSixEight = true
        case .triplets: demand.hasTriplets = true
        case .accidentals: demand.hasAccidentals = true
        case .together(let count): demand.together = count
        case .accompaniment(let kind): demand.accompaniments.append(kind)
        case .swappedHands: demand.swapsHands = true
        case .busier: demand.busyness = min(1, demand.busyness + 0.1)
        }
        // Every step is a hair faster too, for those who play with the beat.
        demand.bpm = min(demand.bpm + 1, MetronomeSettings.tempoRange.upperBound)
    }

    private static func interval(_ leap: Int) -> String {
        ["", "a 2nd", "a 3rd", "a 4th", "a 5th", "a 6th", "a 7th", "an octave"][min(leap, 7)]
    }

    public var title: String {
        switch self {
        case .range(.fiveNotes): "Five notes"
        case .range(.octave): "A whole octave"
        case .range(.staff): "The whole staff"
        case .range(.oneLedgerLine): "Past the staff"
        case .range(.twoLedgerLines): "Two ledger lines"
        case .bars(let bars): "\(bars) bars"
        case .leap(let leap): "Jumps of \(Self.interval(leap))"
        case .signs(1): "One sharp or flat"
        case .signs(let signs): "\(signs) sharps or flats"
        case .rhythm(let level): level.title
        case .threeBeats: "Three beats in a bar"
        case .sixEight: "6/8 time"
        case .triplets: "Triplets"
        case .accidentals: "Notes outside the key"
        case .together(2): "Two notes at once"
        case .together: "Three notes at once"
        case .accompaniment(.wholeBars): "One long note a bar"
        case .accompaniment(.halfBars): "Two long notes a bar"
        case .accompaniment(.fifths): "Two notes held together"
        case .accompaniment(.brokenChords): "Broken chords"
        case .accompaniment(.triads): "Whole chords"
        case .accompaniment(.fastBrokenChords): "Fast broken chords"
        case .accompaniment(.secondMelody): "A melody in each hand"
        case .swappedHands: "The melody in the left hand"
        case .busier: "Busier music"
        }
    }

    /// What's new about it, and how to read it.
    public var tip: String {
        switch self {
        case .range(.fiveNotes): "Your thumb and little finger are on the outer two. The hand can stay where it is."
        case .range(.octave): "Eight notes don’t fit under five fingers, so the hand moves. Look ahead for the place where it has to."
        case .range(.staff): "Notes can be anywhere on the staff now. Know a few well, and count lines and spaces from the nearest one."
        case .range(.oneLedgerLine), .range(.twoLedgerLines): "Short extra lines carry on above and below the staff, line and space in turn, just as on it."
        case .bars: "The same things, for longer. Keep your eyes a little ahead of your fingers, and let a slip go."
        case .leap(let leap): Self.leapTip(leap)
        case .signs(let signs): signs == 1 ? "Look at the start of the staff before you play: a sharp or flat there counts for that note in every octave, all the way through."
            : "Before you begin, name the sharps or flats at the start of the staff, and find the first one in the music."
        case .rhythm(.quarters): "Quarter notes last a beat, half notes two."
        case .rhythm(.eighths): "Two notes joined by a beam share one beat: count 1 & 2 &."
        case .rhythm(.offbeats): "Some notes start between the beats now. Keep counting the &s, also where you don’t play."
        case .rhythm(.sixteenths): "Two beams: four notes to a beat. Look for the shapes they come in instead of counting each."
        case .threeBeats: "The 3 at the start of the staff says so: one, two, three. The first beat is the strong one."
        case .sixEight: "Six eighths in a bar, felt as two groups of three: one-two-three, four-five-six. A dotted quarter fills a group."
        case .triplets: "Three notes with a small 3 share the time of two: say tri-po-let, evenly, within one beat."
        case .accidentals: "A sharp, flat or natural in front of a note counts for the rest of its bar, and only at that height."
        case .together: "Notes on one stem are played at once. Read the lowest, then the distance up to the next."
        case .accompaniment(let kind): Self.tip(kind)
        case .swappedHands: "The melody is on the lower staff, and the right hand holds the long notes."
        case .busier: "More short notes and more jumps. If you play with the beat, it gets a little faster too."
        }
    }

    private static func leapTip(_ leap: Int) -> String {
        switch leap {
        case ...2: "A 3rd goes from a line to the next line, or a space to the next space."
        case 3: "A 4th goes from a line to a space, with a line and a space between."
        case 4: "A 5th goes from line to line with one line between, or space to space with one space between."
        case 5: "A 6th goes from a line to a space, one step wider than a 5th."
        default: "An octave is the same letter again, seven steps away: from a line to a space, or a space to a line."
        }
    }

    private static func tip(_ kind: ReadingAccompaniment) -> String {
        switch kind {
        case .wholeBars: "One hand holds a note through the bar while the other plays. Notes right above each other start together."
        case .halfBars: "The holding hand changes in the middle of the bar. Find its next note while the first one sounds."
        case .fifths: "The outer two fingers hold a 5th: from line to line, or space to space, with one between."
        case .brokenChords: "The left hand plays a chord’s notes one at a time. See which chord it is, and the hand is in place for the whole bar."
        case .triads: "Three notes stacked on lines only, or spaces only: 1, 3 and 5 of the hand."
        case .fastBrokenChords: "Low, high, middle, high, in eighths. The hand holds one shape while the fingers take turns."
        case .secondMelody: "Both hands have a tune now. Read upwards: the lower staff first, then the upper."
        }
    }

    /// A lesson on it, if there is one, whose cheat sheet helps.
    public var lesson: String? {
        switch self {
        case .range(.oneLedgerLine), .range(.twoLedgerLines): "noteID.ledgerLines"
        case .leap(let leap): leap <= 2 ? "intervals.small" : leap <= 4 ? "intervals.middle" : "intervals.large"
        case .signs: "keySignatures.what"
        case .rhythm(.eighths): "rhythm.eighths"
        case .rhythm(.offbeats): "rhythm.offBeats"
        case .rhythm(.sixteenths): "rhythm.sixteenths"
        case .threeBeats: "rhythm.bars"
        case .accidentals: "noteID.sharpsAndFlats"
        case .accompaniment(.triads), .together(3): "chords.triads"
        case .accompaniment(.wholeBars): "firstTunes.bothHands"
        default: nil
        }
    }
}

/// Step after step, each making one thing harder: first everything new in turn, and then longer and busier without end.
public struct ReadingStep: Sendable, Equatable {
    public let number: Int
    public let demand: ReadingDemand
    /// What this step added; nil for the first.
    public let change: ReadingChange?

    /// `number` counts from 1.
    public init(_ number: Int, track: ReadingTrack) {
        let number = max(1, number)
        var demand = track == .both ? ReadingDemand(accompaniments: [.wholeBars]) : ReadingDemand()
        var change: ReadingChange?
        let new = track == .both ? Self.bothHands : Self.oneHand
        for index in 0..<number - 1 {
            // Then it's length and busyness by turns.
            let next = index < new.count ? new[index] : (index - new.count).isMultiple(of: 2) ? .bars(demand.bars + 2) : .busier
            next.apply(to: &demand)
            change = next
        }
        self.number = number
        self.demand = demand
        self.change = change
    }

    /// What's new after one step and up to another, latest last. Of two of a kind only the later.
    public static func news(after: Int, through: Int, track: ReadingTrack) -> [ReadingChange] {
        guard through > after else { return [] }
        return (after + 1...through).compactMap { ReadingStep($0, track: track).change }.reduce(into: []) { news, change in
            news.removeAll { $0.kind == change.kind }
            news.append(change)
        }
    }

    /// How many steps bring something new, before it's only longer and busier.
    static func newCount(_ track: ReadingTrack) -> Int { (track == .both ? bothHands : oneHand).count + 1 }

    private static let oneHand: [ReadingChange] = [
        .range(.octave), .bars(4), .rhythm(.eighths), .leap(3), .signs(1), .threeBeats, .range(.staff), .leap(4), .rhythm(.offbeats),
        .signs(2), .range(.oneLedgerLine), .accidentals, .bars(8), .leap(5), .signs(3), .together(2), .rhythm(.sixteenths), .leap(7),
        .triplets, .signs(4), .range(.twoLedgerLines), .sixEight, .together(3), .bars(12), .signs(5), .busier, .signs(6), .signs(7),
    ]

    private static let bothHands: [ReadingChange] = [
        .bars(4), .accompaniment(.halfBars), .range(.octave), .swappedHands, .rhythm(.eighths), .signs(1), .leap(3), .threeBeats,
        .accompaniment(.fifths), .accompaniment(.brokenChords), .signs(2), .range(.staff), .leap(4), .rhythm(.offbeats), .bars(8),
        .accompaniment(.triads), .accidentals, .signs(3), .leap(5), .accompaniment(.fastBrokenChords), .rhythm(.sixteenths),
        .accompaniment(.secondMelody), .signs(4), .together(2), .triplets, .range(.oneLedgerLine), .leap(7), .sixEight, .bars(12), .signs(5),
        .busier, .signs(6), .signs(7),
    ]
}

extension ReadingChange {
    /// Changes of a kind replace each other: 8 bars after 4.
    fileprivate var kind: Int {
        switch self {
        case .range: 0
        case .bars: 1
        case .leap: 2
        case .signs: 3
        case .rhythm(let level): 10 + (RhythmLevel.allCases.firstIndex(of: level) ?? 0)
        case .threeBeats: 4
        case .sixEight: 5
        case .triplets: 6
        case .accidentals: 7
        case .together: 8
        case .swappedHands: 9
        case .busier: 20
        case .accompaniment(let kind): 30 + kind.rawValue
        }
    }
}

/// How far the player has come on a track. It follows how it goes, both ways.
public struct ReadingLevel: Codable, Sendable, Equatable {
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

    /// Shares of the notes that were right at the first try.
    static let goodShare = 0.9
    static let roughShare = 0.7
    /// This many good ones in a row for the next step, or rough ones for the one before.
    static let inARow = 2

    public init() {}

    private enum CodingKeys: String, CodingKey { case step, furthest, introduced, stride, good, rough }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        step = max(1, (try? c.decodeIfPresent(Int.self, forKey: .step)) ?? 1)
        furthest = max(1, (try? c.decodeIfPresent(Int.self, forKey: .furthest)) ?? 1)
        introduced = max(1, (try? c.decodeIfPresent(Int.self, forKey: .introduced)) ?? 1)
        stride = (try? c.decodeIfPresent(Int.self, forKey: .stride)).flatMap { $0 }.map { $0.clamped(to: 1...4) }
        good = max(0, (try? c.decodeIfPresent(Int.self, forKey: .good)) ?? 0)
        rough = max(0, (try? c.decodeIfPresent(Int.self, forKey: .rough)) ?? 0)
    }

    public var isFinding: Bool { stride != nil }

    /// A piece at `step` was played, with this share of it right.
    @discardableResult
    public mutating func record(share: Double) -> Move? {
        introduced = max(introduced, step)
        if share >= Self.goodShare { furthest = max(furthest, step) }
        if let stride {
            if share >= Self.goodShare {
                self.stride = min(stride * 2, 4)
                return goUp(by: stride)
            }
            self.stride = nil
            // The last leap was half too far.
            return share < Self.roughShare && stride > 1 ? go(to: step - stride / 2) : nil
        }
        good = share >= Self.goodShare ? good + 1 : 0
        rough = share < Self.roughShare ? rough + 1 : 0
        if good >= Self.inARow { return goUp(by: 1) }
        if rough >= Self.inARow { return go(to: step - 1) }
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
        return step == old ? nil : step > old ? .up : .down
    }
}

public struct EndlessSettings: Codable, Sendable, Equatable {
    public static let mode = "endless"

    public var track = ReadingTrack.right
    public var isInTime = false
    /// Added to each step's own tempo.
    public var tempoShift = 0

    static let shifts = -40...60

    public init() {}

    private enum CodingKeys: String, CodingKey { case track, isInTime, tempoShift }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        track = (try? c.decodeIfPresent(ReadingTrack.self, forKey: .track)) ?? .right
        isInTime = (try? c.decodeIfPresent(Bool.self, forKey: .isInTime)) ?? false
        tempoShift = ((try? c.decodeIfPresent(Int.self, forKey: .tempoShift)) ?? 0).clamped(to: Self.shifts)
    }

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
