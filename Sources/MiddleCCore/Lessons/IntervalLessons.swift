/// Lessons for Interval Reading, in order. Treble clef positions unless noted: -2 is C4 (middle C), 0 is E4.
public enum IntervalLessons {
    public static let all: [Lesson] = [counting, secondsAndThirds, fourthsAndFifths, sixthsToOctaves]

    private typealias Note = StaffIllustration.Note

    private static func n(_ position: Int, _ label: String? = nil, _ accidental: Accidental = .natural) -> Note {
        Note(position, accidental, label: label)
    }

    /// A note on the same stem as the one before.
    private static func on(_ position: Int, _ label: String? = nil) -> Note {
        Note(position, label: label, stacked: true)
    }

    private static func treble(_ notes: Note...) -> StaffIllustration {
        StaffIllustration(clef: .treble, notes: notes)
    }

    private static func bass(_ notes: Note...) -> StaffIllustration {
        StaffIllustration(clef: .bass, notes: notes)
    }

    public static let counting = Lesson(
        id: "intervals.counting",
        title: "What Is an Interval?",
        summary: "Counting the distance between two notes.",
        steps: [
            LessonStep(
                "An **interval** is the distance between two notes. Count the letter names from one to the other, **including both**: C, D, E is three letters, so C to E is a **3rd**.",
                staff: treble(n(-2, "C"), n(-1, "D"), n(0, "E")),
                sound: [60, 64]
            ),
            LessonStep(
                "On the staff, every line and every space is one letter. So you can count an interval without naming the notes: from a line to the **next space** is a **2nd**; to the **next line** is a **3rd**.",
                staff: treble(n(0, "E"), n(1, "F"), n(2, "G")),
                sound: [64, 65, 67]
            ),
            LessonStep(
                "Play this 2nd: E, then F.",
                staff: treble(n(0), n(1)),
                sound: [64, 65],
                task: .playEach([64, 65])
            ),
            LessonStep(
                "Intervals are written two ways: **one after the other** (melodic), read left to right, or **stacked** on one stem (harmonic), played together.",
                staff: treble(n(2, "G"), n(4, "B"), n(2), on(4)),
                sound: [67, 71]
            ),
            LessonStep(
                "Shapes don't depend on the clef. In bass clef, line to next line is still a 3rd: here **B to D**. Play both notes.",
                staff: bass(n(2, "B"), on(4, "D")),
                sound: [47, 50],
                task: .playEach([47, 50])
            ),
            LessonStep(
                "Sharps and flats **don't change the number**: C to E♭ is still a 3rd, a smaller one (a **minor** 3rd, where C to E is **major**). The practice names each interval after you play it; reading the number comes first.",
                staff: treble(n(-2, "C"), n(0, "E♭", .flat)),
                sound: [60, 63]
            ),
        ]
    )

    public static let secondsAndThirds = Lesson(
        id: "intervals.small",
        title: "Seconds and Thirds",
        summary: "Neighbours, and line to line.",
        steps: [
            LessonStep(
                "A **2nd** always goes from a line to the space touching it (or the reverse). Stacked, the two heads can't share a side of the stem, so they sit **either side of it**: that sideways step is how you spot a 2nd at a glance.",
                staff: treble(n(1, "F"), n(2, "G"), n(1), on(2)),
                sound: [65, 67]
            ),
            LessonStep(
                "Play this stacked 2nd: both notes together.",
                staff: treble(n(5), on(6)),
                sound: [72, 74],
                task: .playEach([72, 74])
            ),
            LessonStep(
                "A **3rd** goes **line to line** or **space to space**, skipping one in between. Stacked, the heads sit snugly on top of each other, like a snowman.",
                staff: treble(n(0, "E"), on(2, "G"), n(1, "F"), on(3, "A")),
                sound: [64, 67, 65, 69]
            ),
            LessonStep(
                "Play this 3rd, both notes together.",
                staff: treble(n(3), on(5)),
                sound: [69, 72],
                task: .playEach([69, 72])
            ),
            LessonStep(
                "On the keyboard, a 2nd is the **next white key**, and a 3rd **skips one** white key. Play this 3rd in bass clef.",
                staff: bass(n(1), on(3)),
                sound: [45, 48],
                task: .playEach([45, 48])
            ),
        ]
    )

    public static let fourthsAndFifths = Lesson(
        id: "intervals.middle",
        title: "Fourths and Fifths",
        summary: "The two shapes to tell apart.",
        steps: [
            LessonStep(
                "A **5th** is like a 3rd, but further: **line to line** or **space to space**, with one line (or space) in between. Here: G to D.",
                staff: treble(n(2, "G"), n(6, "D"), n(2), on(6)),
                sound: [67, 74]
            ),
            LessonStep(
                "A **4th** goes from a **line to a space** (or a space to a line), one step short of a 5th. Here: G to C.",
                staff: treble(n(2, "G"), n(5, "C"), n(2), on(5)),
                sound: [67, 72]
            ),
            LessonStep(
                "The quick test: if both notes are on lines, or both in spaces, it's an **odd** number (3rd, 5th, 7th). One on a line and one in a space: **even** (2nd, 4th, 6th, octave).",
                staff: treble(n(0), on(4), n(1), on(4)),
                sound: [64, 71, 65, 71]
            ),
            LessonStep(
                "Play this 5th.",
                staff: treble(n(-2), on(2)),
                sound: [60, 67],
                task: .playEach([60, 67])
            ),
            LessonStep(
                "Now this 4th, in bass clef.",
                staff: bass(n(3), on(6)),
                sound: [48, 53],
                task: .playEach([48, 53])
            ),
            LessonStep(
                "And this 5th, in bass clef, one note after the other.",
                staff: bass(n(1), n(5)),
                sound: [45, 52],
                task: .playEach([45, 52])
            ),
        ]
    )

    public static let sixthsToOctaves = Lesson(
        id: "intervals.large",
        title: "Sixths, Sevenths and Octaves",
        summary: "Wide shapes, and the same letter an octave up.",
        steps: [
            LessonStep(
                "An **octave** (8th) is the same letter, eight notes up: a line to a space (or the reverse), with three lines between. On the keyboard it's the same key in the next group.",
                staff: treble(n(-2, "C"), n(5, "C"), n(-2), on(5)),
                sound: [60, 72]
            ),
            LessonStep(
                "Play this octave.",
                staff: treble(n(0), on(7)),
                sound: [64, 76],
                task: .playEach([64, 76])
            ),
            LessonStep(
                "A **7th** is one short of an octave: line to line (or space to space) with **two** lines between. A **6th** is one shorter again: a line to a space.",
                staff: treble(n(-2, "C"), on(4, "B"), n(-2, "C"), on(3, "A")),
                sound: [60, 71, 60, 69]
            ),
            LessonStep(
                "Play this 6th.",
                staff: treble(n(0), on(5)),
                sound: [64, 72],
                task: .playEach([64, 72])
            ),
            LessonStep(
                "And this 7th, in bass clef.",
                staff: bass(n(0), on(6)),
                sound: [43, 53],
                task: .playEach([43, 53])
            ),
        ]
    )
}
