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

    public init(id: String, title: String, summary: String, steps: [LessonStep]) {
        self.id = id
        self.title = title
        self.summary = summary
        self.steps = steps
    }
}

public struct LessonStep: Sendable, Equatable {
    public var text: String
    public var staff: StaffIllustration?
    public var task: LessonTask?

    public init(_ text: String, staff: StaffIllustration? = nil, task: LessonTask? = nil) {
        self.text = text
        self.staff = staff
        self.task = task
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

        public init(_ position: Int, _ accidental: Accidental = .natural, label: String? = nil) {
            self.position = position
            self.accidental = accidental
            self.label = label
        }
    }

    public var clef: Clef?
    public var notes: [Note]
    /// Lines and spaces drawn in the accent colour.
    public var highlighted: Set<Int>
    /// Labels at the left of the staff, beside a line or space (e.g. "1" … "5").
    public var positionLabels: [Int: String]
    /// MIDI notes played one after another by the step's Listen button; empty for no button.
    public var sound: [Int]

    public init(clef: Clef? = nil, notes: [Note] = [], highlighted: Set<Int> = [], positionLabels: [Int: String] = [:],
                sound: [Int] = []) {
        self.clef = clef
        self.notes = notes
        self.highlighted = highlighted
        self.positionLabels = positionLabels
        self.sound = sound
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

    public func isSolved(byClicking position: Int) -> Bool {
        switch self {
        case .clickStaff(let target): position == target
        }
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
