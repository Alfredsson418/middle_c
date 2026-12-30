/// Who a lesson has particular material for. Lessons without any are fundamentals, for everyone; a tag says
/// the lesson goes on to something specific to that group (not that others should skip it).
public enum LessonAudience: String, CaseIterable, Sendable, Hashable {
    /// Reading and playing written piano music, classical or otherwise.
    case sheetMusic
    /// Playing by ear, jamming, improvising.
    case improvising
    /// Making music in a DAW: piano rolls, MIDI, keys of samples.
    case production

    public var title: String {
        switch self {
        case .sheetMusic: "Sheet Music"
        case .improvising: "Improvising"
        case .production: "Production"
        }
    }
}

/// An interactive lesson: a sequence of short steps, each with a sentence or two, an optional staff
/// illustration and an optional task to complete before moving on.
///
/// Lessons are plain data so they can be tested: every task must be solvable, every illustration must fit
/// its staff. Lessons don't touch practice settings or statistics.
public struct Lesson: Identifiable, Sendable, Equatable {
    public let id: String
    public let title: String
    /// One line for the lesson list.
    public let summary: String
    public let steps: [LessonStep]
    /// Show a "Practise This" button at the end, which opens the section's Practice screen (and changes
    /// nothing else: lessons stay independent of practice).
    public let offersPractice: Bool
    /// Groups the lesson has particular material for; empty for fundamentals.
    public let audiences: Set<LessonAudience>
    /// The lesson on one page, to look things up without stepping through it again.
    public let cheatSheet: CheatSheet?

    public init(id: String, title: String, summary: String, offersPractice: Bool = true,
                audiences: Set<LessonAudience> = [], steps: [LessonStep], cheatSheet: CheatSheet? = nil) {
        self.id = id
        self.title = title
        self.summary = summary
        self.offersPractice = offersPractice
        self.audiences = audiences
        self.steps = steps
        self.cheatSheet = cheatSheet
    }

    /// Every key the lesson asks for or plays, for checking that it fits a piano.
    public var keys: [Int] {
        steps.flatMap { step in
            step.sound + (step.task?.targets.map(Array.init) ?? []) + (step.keyboard.map { Array($0.highlighted) } ?? [])
        }
    }
}

/// A lesson's essentials on one page: a few terms, each with a line or two, and at most one drawing.
public struct CheatSheet: Sendable, Equatable {
    public struct Row: Sendable, Equatable {
        /// A short heading, e.g. "Lines".
        public var term: String
        /// Uses **bold** like lesson text.
        public var detail: String

        public init(_ term: String, _ detail: String) {
            self.term = term
            self.detail = detail
        }
    }

    public var rows: [Row]
    public var rhythm: RhythmIllustration?
    public var staff: StaffIllustration?
    public var keyboard: KeyboardIllustration?
    public var groove: Groove?

    /// Rows in order, written as `["Term": "Detail", …]`.
    public init(staff: StaffIllustration? = nil, keyboard: KeyboardIllustration? = nil, rhythm: RhythmIllustration? = nil,
                groove: Groove? = nil, _ rows: KeyValuePairs<String, String>) {
        self.rows = rows.map { Row($0.key, $0.value) }
        self.rhythm = rhythm
        self.staff = staff
        self.keyboard = keyboard
        self.groove = groove
    }
}

public struct LessonStep: Sendable, Equatable {
    public var text: String
    public var staff: StaffIllustration?
    /// A grand staff with one note, drawn like the practice staff.
    public var grandStaff: GrandStaffIllustration?
    public var keyboard: KeyboardIllustration?
    /// A rhythm, with a Listen button that plays it with the click.
    public var rhythm: RhythmIllustration?
    /// Music on two staves, with a Listen button that plays it as written.
    public var score: ScoreIllustration?
    /// A drum beat on the step grid, with a Listen button.
    public var groove: Groove?
    /// Shows the pads instead of a piano, these ones tinted and named.
    public var pads: Set<DrumPiece>?
    /// An SF Symbol, for a step that's about something other than notes and has nothing to draw.
    public var symbol: String?
    /// MIDI notes played one after another: by a Listen button, and automatically when the step has a task.
    public var sound: [Int]
    public var task: LessonTask?

    public init(_ text: String, staff: StaffIllustration? = nil, grandStaff: GrandStaffIllustration? = nil,
                keyboard: KeyboardIllustration? = nil, rhythm: RhythmIllustration? = nil, score: ScoreIllustration? = nil,
                groove: Groove? = nil, pads: Set<DrumPiece>? = nil, symbol: String? = nil, sound: [Int] = [],
                task: LessonTask? = nil) {
        self.text = text
        self.staff = staff
        self.grandStaff = grandStaff
        self.keyboard = keyboard
        self.rhythm = rhythm
        self.score = score
        self.groove = groove
        self.pads = pads
        self.symbol = symbol
        self.sound = sound
        self.task = task
    }

    /// Whether a piece has to be hit.
    public func asks(for piece: DrumPiece) -> Bool {
        if case .hitPads(let pieces) = task { pieces.contains(piece) } else { false }
    }

    /// Played on pads: the Mac's keys are pads too then.
    public var usesPads: Bool {
        if case .hitPads = task { true } else { pads != nil || groove != nil }
    }
}

/// A rhythm on a one-line staff, with something written under the notes.
public struct RhythmIllustration: Sendable, Equatable {
    public enum Labels: Sendable, Equatable {
        case none
        /// The count: "1 & 2 &", with beats a note is held through in brackets.
        case counting
        /// One per note, rests left out.
        case notes([String])
    }

    public var pattern: RhythmPattern
    public var labels: Labels
    /// For Listen and the try-it click.
    public var bpm: Int

    public init(_ pattern: RhythmPattern, labels: Labels = .none, bpm: Int = 70) {
        self.pattern = pattern
        self.labels = labels
        self.bpm = bpm
    }
}

/// Music for both hands, written like the included songs: a text per hand (see `IncludedSong`).
public struct ScoreIllustration: Sendable, Equatable {
    public var score: Score
    /// Quarter notes a minute, for Listen.
    public var bpm: Int

    init(right: String, left: String, bpm: Int = 84) {
        // Our own text, and every lesson is in the tests.
        score = try! IncludedSong("lesson", "", "", .easy, bpm: bpm, right: right, left: left).song().score
        self.bpm = bpm
    }

    /// On the treble staff alone.
    init(right: String, bpm: Int = 84) {
        let bars = right.split(separator: "|").map { _ in "r=" }.joined(separator: " | ")
        self.init(right: right, left: bars, bpm: bpm)
        score = Score(clefs: [.treble], key: score.key, beatsPerBar: score.beatsPerBar, beatUnit: score.beatUnit, barLines: score.barLines,
                      events: score.events.filter { $0.staff == 0 })
    }

    /// What sounds and when, for playing it.
    public var moments: [SongPassage.Moment] { SongPassage(score).moments }

    /// Playing it, at any speed, with its ornaments.
    public var task: LessonTask {
        .playMoments(moments.flatMap { moment -> [[Int]] in
            guard !moment.decorations.isEmpty else { return [moment.keys] }
            // What goes down at the same time, then the ornament note by note.
            return Dictionary(grouping: moment.strikes, by: \.start).sorted { $0.key < $1.key }.map { $0.value.map(\.key) }
        })
    }
}

public struct GrandStaffIllustration: Sendable, Equatable {
    public var note: SpelledPitch?
    /// Which staff the note is written on (middle C can be either).
    public var clef: Clef

    public init(note: SpelledPitch? = nil, clef: Clef = .treble) {
        self.note = note
        self.clef = clef
    }
}

/// Keys to point out on the piano.
public struct KeyboardIllustration: Sendable, Equatable {
    /// Keys tinted in the accent colour.
    public var highlighted: Set<Int>
    /// Text on keys, e.g. "C".
    public var labels: [Int: String]

    public init(highlighted: Set<Int> = [], labels: [Int: String] = [:]) {
        self.highlighted = highlighted
        self.labels = labels
    }
}

/// What a step draws: a five-line staff, with or without a clef, notes laid out left to right, and
/// highlighted or labelled lines and spaces.
public struct StaffIllustration: Sendable, Equatable {
    public struct Note: Sendable, Equatable {
        public var position: Int
        public var accidental: Accidental
        /// Shown under the note, e.g. a letter name.
        public var label: String?
        /// Drawn on the same stem as the note before it (a stacked interval or chord).
        public var stacked: Bool

        public init(_ position: Int, _ accidental: Accidental = .natural, label: String? = nil, stacked: Bool = false) {
            self.position = position
            self.accidental = accidental
            self.label = label
            self.stacked = stacked
        }
    }

    public var clef: Clef?
    public var notes: [Note]
    /// Lines and spaces drawn in the accent colour.
    public var highlighted: Set<Int>
    /// Labels at the left of the staff, beside a line or space (e.g. "1" … "5").
    public var positionLabels: [Int: String]
    /// Drawn after the clef (needs one). Notes keep their real accidental (F♯ in G major is `.sharp`); only
    /// the signs the key doesn't supply are drawn.
    public var key: KeySignature?

    public init(clef: Clef? = nil, notes: [Note] = [], highlighted: Set<Int> = [], positionLabels: [Int: String] = [:],
                key: KeySignature? = nil) {
        self.clef = clef
        self.notes = notes
        self.highlighted = highlighted
        self.positionLabels = positionLabels
        self.key = key
    }

    /// The sign drawn before a note: from the key when there is one, otherwise the note's own accidental.
    public func sign(for note: Note) -> AccidentalSign? {
        guard let key, let clef else { return AccidentalSign(note.accidental) }
        var pitch = clef.pitch(atStaffPosition: note.position)
        pitch.accidental = note.accidental
        return key.sign(for: pitch)
    }

    /// The notes grouped into what's drawn at each x: single notes, or chords of stacked notes.
    public var columns: [[Note]] {
        var columns: [[Note]] = []
        for note in notes {
            if note.stacked, !columns.isEmpty { columns[columns.count - 1].append(note) } else { columns.append([note]) }
        }
        return columns
    }

    /// Positions anything in the illustration uses.
    public var positions: [Int] {
        notes.map(\.position) + Array(highlighted) + Array(positionLabels.keys)
    }
}

/// Something to do before Next is enabled.
public enum LessonTask: Sendable, Equatable {
    /// Click a line or space on the staff.
    case clickStaff(position: Int)
    /// Play any one of these keys (one key for "play this note", every F for "play any F").
    case play(Set<Int>)
    /// Play all of these keys, in any order.
    case playEach(Set<Int>)
    /// Play these keys one after another, as written (a melody; keys may repeat).
    case playInOrder([Int])
    /// Music for both hands: moments in order, the keys of each in any order. `ScoreIllustration.task` gives it.
    case playMoments([[Int]])
    /// Play the step's rhythm with the click, on any key.
    case playRhythm
    /// Hit these pads one after another, at any speed.
    case hitPads([DrumPiece])
    /// Press the sustain pedal and let it up. Not everyone has one, so it never holds anyone back.
    case pressPedal

    public func isSolved(byClicking position: Int) -> Bool {
        if case .clickStaff(let target) = self { position == target } else { false }
    }

    /// Keys the task accepts; nil for click tasks.
    public var targets: Set<Int>? {
        switch self {
        case .clickStaff, .playRhythm, .hitPads, .pressPedal: nil
        case .play(let keys), .playEach(let keys): keys
        case .playInOrder(let keys): Set(keys)
        case .playMoments(let moments): Set(moments.flatMap(\.self))
        }
    }

    /// How many notes finish the task, for "2 of 5".
    public var noteCount: Int {
        switch self {
        case .clickStaff, .playRhythm, .pressPedal: 0
        case .play: 1
        case .playEach(let keys): keys.count
        case .playInOrder(let keys): keys.count
        case .playMoments(let moments): moments.reduce(0) { $0 + $1.count }
        case .hitPads(let pieces): pieces.count
        }
    }

    /// Every key with this note name on an 88-key piano, e.g. all Fs for pitch class 5.
    public static func allKeys(pitchClass: Int) -> Set<Int> {
        Set((21...108).filter { $0 % 12 == pitchClass })
    }
}

/// Progress on a keyboard task while it's being answered.
public struct LessonTaskState: Sendable, Equatable {
    public enum Outcome: Sendable, Equatable {
        /// The task is done.
        case solved
        /// A right key, more to go (`playEach`, `playInOrder`).
        case progress
        /// Not a key the task wants.
        case wrong
        /// Already played, or the task is done or isn't played on the keyboard.
        case ignored
    }

    public let task: LessonTask
    public private(set) var found: Set<Int> = []
    /// Right notes so far: `found`, counting repeats in a melody.
    public private(set) var progress = 0
    public private(set) var isSolved = false
    /// In `playMoments`: where it has got to, and which of that moment's keys are down.
    private var moment = 0
    private var foundInMoment: Set<Int> = []

    public init(task: LessonTask) {
        self.task = task
    }

    public mutating func handle(note: Int) -> Outcome {
        guard !isSolved else { return .ignored }
        switch task {
        case .clickStaff, .playRhythm, .pressPedal:
            return .ignored
        case .play(let keys):
            guard keys.contains(note) else { return .wrong }
            found.insert(note)
            progress = 1
            isSolved = true
            return .solved
        case .playEach(let keys):
            guard keys.contains(note) else { return .wrong }
            guard found.insert(note).inserted else { return .ignored }
            progress = found.count
            isSolved = found == keys
            return isSolved ? .solved : .progress
        case .playInOrder(let keys): return handle(note, of: keys)
        case .playMoments(let moments):
            guard moments[moment].contains(note) else { return .wrong }
            guard foundInMoment.insert(note).inserted else { return .ignored }
            found.insert(note)
            progress += 1
            if foundInMoment.count == moments[moment].count {
                moment += 1
                foundInMoment = []
            }
            isSolved = moment == moments.count
            return isSolved ? .solved : .progress
        // Pads arrive as their piece's own note.
        case .hitPads(let pieces): return handle(note, of: pieces.map(\.note))
        }
    }

    /// A wrong key doesn't start the melody over: carry on from the same note, as in Practice.
    private mutating func handle(_ note: Int, of keys: [Int]) -> Outcome {
        guard note == keys[progress] else { return .wrong }
        found.insert(note)
        progress += 1
        isSolved = progress == keys.count
        return isSolved ? .solved : .progress
    }

    /// For tasks that aren't answered one key at a time: a click on the staff, a rhythm, or the pedal.
    public mutating func markSolved() {
        isSolved = true
    }
}

/// Names for staff positions, as used in lessons: lines and spaces counted from the bottom.
public enum StaffPositionName {
    /// Positions a click can land on: the staff plus one ledger line either side.
    public static let clickable = -2...10

    /// "1st line", "2nd space", "space below the staff", "line above the staff" (a ledger line).
    public static func name(of position: Int) -> String {
        switch position {
        case -1: "space below the staff"
        case 9: "space above the staff"
        case ..<(-1): position.isMultiple(of: 2) ? "ledger line below the staff" : "below the staff"
        case 10...: position.isMultiple(of: 2) ? "ledger line above the staff" : "above the staff"
        default:
            position.isMultiple(of: 2) ? "\(ordinal(position / 2 + 1)) line" : "\(ordinal((position + 1) / 2)) space"
        }
    }

    /// Staff position of the nth line (1…5) or space (1…4), counted from the bottom.
    public static func line(_ n: Int) -> Int { (n - 1) * 2 }
    public static func space(_ n: Int) -> Int { n * 2 - 1 }

    static func ordinal(_ n: Int) -> String {
        switch n {
        case 1: "1st"
        case 2: "2nd"
        case 3: "3rd"
        default: "\(n)th"
        }
    }
}
