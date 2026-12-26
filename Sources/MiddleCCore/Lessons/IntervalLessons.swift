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
        audiences: [.production],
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
            LessonStep(
                "In a **piano roll** there's a row for every key, so intervals are counted in **semitones** there: a 2nd is 1 or 2, a 3rd 3 or 4, a 4th 5, a 5th 7, a 6th 8 or 9, a 7th 10 or 11, and an octave 12."
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(n(-2, "C"), n(0, "E"), Note(-2, label: "3rd"), on(0)),
            [
                "Interval": "The distance between two notes. Count the letters **including both**: C D E is three, so C–E is a **3rd**.",
                "On the staff": "Every line and space is one letter. Line to next space: **2nd**. Line to next line: **3rd**.",
                "Melodic, harmonic": "One after the other (read left to right), or **stacked** on one stem (played together).",
                "Accidentals": "Don't change the number: C–E♭ is still a 3rd, a **minor** one; C–E is **major**.",
                "Semitones": "As counted in a piano roll: 2nd 1–2, 3rd 3–4, 4th 5, 5th 7, 6th 8–9, 7th 10–11, octave 12.",
            ]
        )
    )

    public static let secondsAndThirds = Lesson(
        id: "intervals.small",
        title: "Seconds and Thirds",
        summary: "Neighbours, and line to line.",
        audiences: [.improvising],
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
            LessonStep(
                "How they sound: **3rds** are sweet. Add a 3rd below a melody note and you've harmonised it, a trick used from hymns to pop vocals. **2nds** rub; inside a chord that rub is colour, the crunch of a sus2 or add9 chord.",
                staff: treble(n(4), on(6), n(3), on(5), n(2), on(4)),
                sound: [71, 74, 69, 72, 67, 71]
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(Note(1, label: "2nd"), on(2), Note(0, label: "3rd"), on(2)),
            [
                "2nd": "A line to the space touching it. Stacked, the heads sit **either side of the stem**.",
                "3rd": "**Line to line** or **space to space**, skipping one. Stacked, the heads sit on top of each other like a snowman.",
                "On the keys": "A 2nd is the **next white key**; a 3rd **skips one**.",
                "Sound": "3rds are **sweet**: add one below a melody to harmonise it. 2nds **rub**: the crunch in sus2 and add9 chords.",
            ]
        )
    )

    public static let fourthsAndFifths = Lesson(
        id: "intervals.middle",
        title: "Fourths and Fifths",
        summary: "The two shapes to tell apart.",
        audiences: [.improvising],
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
            LessonStep(
                "A bare **5th** sounds open and strong: it's the **power chord** of rock, and a classic left-hand pattern under a melody (the chord's root and 5th, without the 3rd)."
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(Note(2, label: "4th"), on(5), Note(2, label: "5th"), on(6)),
            [
                "4th": "A **line to a space** (or space to line), one step short of a 5th. G–C.",
                "5th": "**Line to line** or **space to space**, with one line (or space) between. G–D.",
                "Quick test": "Both on lines or both in spaces: **odd** (3rd, 5th, 7th). One of each: **even** (2nd, 4th, 6th, octave).",
                "Sound": "A bare 5th is open and strong: the **power chord**, and a left-hand root-and-5th under a melody.",
            ]
        )
    )

    public static let sixthsToOctaves = Lesson(
        id: "intervals.large",
        title: "Sixths, Sevenths and Octaves",
        summary: "Wide shapes, and the same letter an octave up.",
        audiences: [.improvising],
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
            LessonStep(
                "Using them: **6ths** harmonise a melody as sweetly as 3rds, with more space between the notes. **Octaves** in the left hand make a bass line heavier; in the right hand they make a melody cut through."
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(Note(-2, label: "6th"), on(3), Note(-2, label: "7th"), on(4), Note(-2, label: "8ve"), on(5)),
            [
                "6th": "A line to a space. C–A.",
                "7th": "Line to line or space to space, with **two** lines (or spaces) between. One short of an octave. C–B.",
                "Octave": "The **same letter**, eight notes up: line to space with three lines between. The same key in the next group.",
                "Using them": "6ths harmonise like 3rds, with more room. Octaves make a bass line heavier and a melody cut through.",
            ]
        )
    )
}
