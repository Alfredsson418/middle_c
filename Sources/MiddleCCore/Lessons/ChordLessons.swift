/// Lessons for Chord Identification, in order. Treble clef positions: -2 is C4 (middle C), 0 E4, 2 G4, 5 C5.
public enum ChordLessons {
    public static let all: [Lesson] = [triads, majorAndMinor, diminishedAndAugmented, chordsInAKey, inversions, sevenths]

    private typealias Note = StaffIllustration.Note

    private static func n(_ position: Int, _ label: String? = nil, _ accidental: Accidental = .natural) -> Note {
        Note(position, accidental, label: label)
    }

    /// A note on the same stem as the one before.
    private static func on(_ position: Int, _ accidental: Accidental = .natural) -> Note {
        Note(position, accidental, stacked: true)
    }

    /// A chord stacked on one stem, labelled underneath.
    private static func triad(_ positions: [Int], _ label: String? = nil, accidentals: [Accidental] = []) -> [Note] {
        positions.enumerated().map { index, position in
            let accidental = accidentals.indices.contains(index) ? accidentals[index] : .natural
            return index == 0 ? n(position, label, accidental) : on(position, accidental)
        }
    }

    private static func treble(_ notes: [Note]) -> StaffIllustration {
        StaffIllustration(clef: .treble, notes: notes)
    }

    public static let triads = Lesson(
        id: "chords.triads",
        title: "Triads",
        summary: "Three notes stacked in 3rds.",
        steps: [
            LessonStep(
                "A **chord** is three or more notes played together. The basic one is the **triad**: a **root**, the note a **3rd** above it, and the note a **5th** above the root. On C: **C E G**.",
                staff: treble(triad([-2, 0, 2], "C E G")),
                sound: [60, 64, 67]
            ),
            LessonStep(
                "On the staff, a triad stacks up like a **snowman**: three lines in a row, or three spaces. That shape tells you it's a triad before you name a single note.",
                staff: treble(triad([-2, 0, 2], "lines") + triad([1, 3, 5], "spaces")),
                sound: [60, 64, 67, 65, 69, 72]
            ),
            LessonStep(
                "Play C E G together, from middle C.",
                staff: treble(triad([-2, 0, 2])),
                sound: [60, 64, 67],
                task: .playEach([60, 64, 67])
            ),
            LessonStep(
                "Play this one: three spaces, F A C.",
                staff: treble(triad([1, 3, 5])),
                sound: [65, 69, 72],
                task: .playEach([65, 69, 72])
            ),
            LessonStep(
                "On the keyboard, a triad on white keys is **every other key**: play one, skip one, play one, skip one, play one. Build one on **G**: G, B, D.",
                keyboard: KeyboardIllustration(highlighted: [67, 71, 74], labels: [67: "G", 71: "B", 74: "D"]),
                sound: [67, 71, 74],
                task: .playEach([67, 71, 74])
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(triad([-2, 0, 2], "C E G") + triad([1, 3, 5], "F A C")),
            [
                "Chord": "Three or more notes played together.",
                "Triad": "A **root**, a **3rd** above it and a **5th** above the root. C E G.",
                "On the staff": "A **snowman**: three lines in a row, or three spaces.",
                "On the keys": "On white keys, **every other key**: play one, skip one, play one, skip one, play one.",
            ]
        )
    )

    public static let majorAndMinor = Lesson(
        id: "chords.majorMinor",
        title: "Major and Minor",
        summary: "The 3rd decides, and how chord symbols name them.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "A **major** triad has 4 half steps from the root to the 3rd, then 3 to the 5th: **C E G**. It sounds bright and settled.",
                keyboard: KeyboardIllustration(highlighted: [60, 64, 67], labels: [60: "C", 64: "E", 67: "G"]),
                sound: [60, 64, 67]
            ),
            LessonStep(
                "Lower the 3rd by a half step and it's **minor**: **C E♭ G**, 3 half steps then 4. Darker, sadder. The root and 5th don't change; only the 3rd does.",
                keyboard: KeyboardIllustration(highlighted: [60, 63, 67], labels: [60: "C", 63: "E♭", 67: "G"]),
                sound: [60, 64, 67, 60, 63, 67]
            ),
            LessonStep(
                "Play **C minor**.",
                keyboard: KeyboardIllustration(labels: [60: "C"]),
                sound: [60, 63, 67],
                task: .playEach([60, 63, 67])
            ),
            LessonStep(
                "**Chord symbols** name a chord by its root: a letter alone is **major** (C), and **m** means **minor** (Cm, also written Cmin or C−). Lead sheets, chord charts and DAW chord tools all use them. With a symbol, any voicing counts: the notes can be in any order and octave."
            ),
            LessonStep(
                "Play **Am**: A, C, E.",
                keyboard: KeyboardIllustration(labels: [57: "A"]),
                sound: [57, 60, 64],
                task: .playEach([57, 60, 64])
            ),
            LessonStep(
                "Play **D**: D major has an F♯ for its major 3rd.",
                keyboard: KeyboardIllustration(labels: [62: "D"]),
                sound: [62, 66, 69],
                task: .playEach([62, 66, 69])
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: [60, 63, 64, 67], labels: [60: "C", 63: "E♭", 64: "E", 67: "G"]),
            [
                "Major": "**4 + 3** half steps: C E G. Bright and settled.",
                "Minor": "**3 + 4** half steps: C E♭ G. Darker. Only the 3rd changes.",
                "Symbols": "A letter alone is major (**C**); **m** is minor (**Cm**, also Cmin or C−).",
                "Voicing": "With a symbol, any order and octave counts.",
            ]
        )
    )

    public static let diminishedAndAugmented = Lesson(
        id: "chords.dimAug",
        title: "Diminished and Augmented",
        summary: "Two minor 3rds, or two major 3rds.",
        steps: [
            LessonStep(
                "A **diminished** triad stacks two minor 3rds: **B D F**. It sounds tense and unstable; it wants to move on. Symbol: **B°** (or Bdim).",
                staff: treble(triad([4, 6, 8], "B°")),
                sound: [71, 74, 77]
            ),
            LessonStep(
                "Play B°.",
                staff: treble(triad([4, 6, 8])),
                sound: [71, 74, 77],
                task: .playEach([71, 74, 77])
            ),
            LessonStep(
                "An **augmented** triad stacks two major 3rds: **C E G♯**. Dreamy and unresolved. Symbol: **C+** (or Caug).",
                staff: treble(triad([-2, 0, 2], "C+", accidentals: [.natural, .natural, .sharp])),
                sound: [60, 64, 68]
            ),
            LessonStep(
                "Play C+.",
                staff: treble(triad([-2, 0, 2], accidentals: [.natural, .natural, .sharp])),
                sound: [60, 64, 68],
                task: .playEach([60, 64, 68])
            ),
            LessonStep(
                "Major and minor are the everyday chords; diminished and augmented are passing colours. Practice starts with major and minor; turn the others on in the **Chords** menu."
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(triad([4, 6, 8], "B°") + triad([-2, 0, 2], "C+", accidentals: [.natural, .natural, .sharp])),
            [
                "Diminished": "Two minor 3rds (**3 + 3**): B D F. Tense; wants to move on. **B°** or Bdim.",
                "Augmented": "Two major 3rds (**4 + 4**): C E G♯. Dreamy, unresolved. **C+** or Caug.",
                "Use": "Passing colours; major and minor are the everyday chords.",
            ]
        )
    )

    public static let chordsInAKey = Lesson(
        id: "chords.inKey",
        title: "Chords in a Key",
        summary: "A triad on every note of the scale.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "Build a triad on each note of C major, using only the scale's notes, and you get the **chords of the key**: **C Dm Em F G Am B°**.",
                staff: treble(triad([-2, 0, 2], "C") + triad([-1, 1, 3], "Dm") + triad([0, 2, 4], "Em")
                              + triad([1, 3, 5], "F") + triad([2, 4, 6], "G") + triad([3, 5, 7], "Am")
                              + triad([4, 6, 8], "B°")),
                sound: [60, 64, 67, 62, 65, 69, 64, 67, 71, 65, 69, 72, 67, 71, 74, 69, 72, 76, 71, 74, 77]
            ),
            LessonStep(
                "They're numbered by scale degree in Roman numerals, upper case for major and lower case for minor: **I ii iii IV V vi vii°**. The pattern is the same in every major key, so learning it once covers them all."
            ),
            LessonStep(
                "**I, IV and V** (C, F and G in C) carry most blues, folk and rock. **I–V–vi–IV** (C, G, Am, F) is the four-chord loop behind a huge number of pop songs.",
                sound: [60, 64, 67, 67, 71, 74, 69, 72, 76, 65, 69, 72]
            ),
            LessonStep(
                "Play the **IV** chord of C major: **F**.",
                keyboard: KeyboardIllustration(labels: [65: "F"]),
                sound: [65, 69, 72],
                task: .playEach([65, 69, 72])
            ),
            LessonStep(
                "Now **V**: **G**.",
                keyboard: KeyboardIllustration(labels: [67: "G"]),
                sound: [67, 71, 74],
                task: .playEach([67, 71, 74])
            ),
            LessonStep(
                "And **vi**: **Am**.",
                keyboard: KeyboardIllustration(labels: [69: "A"]),
                sound: [69, 72, 76],
                task: .playEach([69, 72, 76])
            ),
            LessonStep(
                "For writing and jamming: choose a key, take chords from its list, and anything you play over them from the key's scale will fit. In a minor key the same idea gives **i ii° III iv v VI VII** (Am Bdim C Dm Em F G in A minor)."
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(triad([-2, 0, 2], "C") + triad([-1, 1, 3], "Dm") + triad([0, 2, 4], "Em")
                          + triad([1, 3, 5], "F") + triad([2, 4, 6], "G") + triad([3, 5, 7], "Am")
                          + triad([4, 6, 8], "B°")),
            [
                "In C major": "A triad on every scale note: **C Dm Em F G Am B°**.",
                "Numerals": "**I ii iii IV V vi vii°**: upper case major, lower case minor. The same in every major key.",
                "I IV V": "C, F and G in C: most blues, folk and rock.",
                "I–V–vi–IV": "C G Am F: the four-chord pop loop.",
                "Minor keys": "**i ii° III iv v VI VII**. In A minor: Am B° C Dm Em F G.",
            ]
        )
    )

    public static let inversions = Lesson(
        id: "chords.inversions",
        title: "Inversions",
        summary: "The same chord with a different note at the bottom.",
        audiences: [.sheetMusic, .production],
        steps: [
            LessonStep(
                "An **inversion** keeps a chord's notes but puts a different one at the bottom. C E G is **root position**; E G C is the **first inversion**; G C E is the **second inversion**. On the staff the snowman breaks: one gap is a 4th.",
                staff: treble(triad([-2, 0, 2], "C E G") + triad([0, 2, 5], "E G C") + triad([2, 5, 7], "G C E")),
                sound: [60, 64, 67, 64, 67, 72, 67, 72, 76]
            ),
            LessonStep(
                "Chord symbols show an inversion with a slash and the bass note: **C/E** is C major with E at the bottom, **C/G** with G at the bottom.",
                staff: treble(triad([0, 2, 5], "C/E") + triad([2, 5, 7], "C/G")),
                sound: [64, 67, 72, 67, 72, 76]
            ),
            LessonStep(
                "Play **C/E**: E at the bottom, then G and C.",
                staff: treble(triad([0, 2, 5])),
                sound: [64, 67, 72],
                task: .playEach([64, 67, 72])
            ),
            LessonStep(
                "Why invert? Going from C to F, play F as **F/C** (C F A): C stays put and only two fingers move. Smooth connections like this are how pianists voice chords, and in a mix they keep a chord part in one register instead of jumping around.",
                staff: treble(triad([-2, 0, 2], "C") + triad([-2, 1, 3], "F/C")),
                sound: [60, 64, 67, 60, 65, 69]
            ),
            LessonStep(
                "Play **F/C**.",
                staff: treble(triad([-2, 1, 3])),
                sound: [60, 65, 69],
                task: .playEach([60, 65, 69])
            ),
            LessonStep(
                "Turn on **Inversions** in Practice's Chords menu to read them on the staff and as slash chords."
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(triad([-2, 0, 2], "C") + triad([0, 2, 5], "C/E") + triad([2, 5, 7], "C/G")),
            [
                "Root position": "Root at the bottom: C E G.",
                "1st inversion": "3rd at the bottom: E G C, written **C/E**.",
                "2nd inversion": "5th at the bottom: G C E, written **C/G**.",
                "On the staff": "The snowman breaks: one gap is a 4th.",
                "Slash chords": "Chord / bass note: **C/E** is C major with E at the bottom.",
                "Why invert": "Smooth changes: C to **F/C** keeps C in place and moves two fingers.",
            ]
        )
    )

    public static let sevenths = Lesson(
        id: "chords.sevenths",
        title: "Seventh Chords",
        summary: "One more 3rd on top of a triad.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "Stack one more 3rd on a triad and you get a **seventh chord**: root, 3rd, 5th and **7th**. On the staff the snowman grows to four: all lines, or all spaces.",
                staff: treble(triad([-2, 0, 2], "C E G") + triad([-2, 0, 2, 4], "C E G B")),
                sound: [60, 64, 67, 60, 64, 67, 71]
            ),
            LessonStep(
                "The **dominant seventh** is a major triad with a minor 7th, 10 half steps above the root. **G7** is G B D F. It sounds restless and pulls towards the chord a 5th below: G7 wants to go to C.",
                staff: treble(triad([2, 4, 6, 8], "G7") + triad([-2, 0, 2], "C")),
                sound: [67, 71, 74, 77, 60, 64, 67]
            ),
            LessonStep(
                "Play **G7**.",
                staff: treble(triad([2, 4, 6, 8])),
                sound: [67, 71, 74, 77],
                task: .playEach([67, 71, 74, 77])
            ),
            LessonStep(
                "The **major seventh** is a major triad with a major 7th, 11 half steps up, just below the octave. **Cmaj7** is C E G B: warm and mellow. Don't mix up **C7** (B♭) and **Cmaj7** (B). Play Cmaj7.",
                staff: treble(triad([-2, 0, 2, 4])),
                sound: [60, 64, 67, 71],
                task: .playEach([60, 64, 67, 71])
            ),
            LessonStep(
                "The **minor seventh** is a minor triad with a minor 7th. **Dm7** is D F A C: softer than a plain minor chord. Play it.",
                staff: treble(triad([-1, 1, 3, 5])),
                sound: [62, 65, 69, 72],
                task: .playEach([62, 65, 69, 72])
            ),
            LessonStep(
                "Two more start from a diminished triad. With a minor 7th it's **half-diminished**: **Bm7♭5**, B D F A (also written Bø7). With one more minor 3rd on top it's fully **diminished**: **B°7**, B D F A♭. Every note of a °7 chord is 3 half steps from the next.",
                staff: treble(triad([4, 6, 8, 10], "Bm7♭5")
                              + triad([4, 6, 8, 10], "B°7", accidentals: [.natural, .natural, .natural, .flat])),
                sound: [71, 74, 77, 81, 71, 74, 77, 80]
            ),
            LessonStep(
                "In C major, a seventh chord on each note gives **Cmaj7 Dm7 Em7 Fmaj7 G7 Am7 Bm7♭5**. Only the **V** is a dominant seventh, so hearing or seeing one tells you a lot about the key. **ii–V–I** (Dm7 G7 Cmaj7) is the basic move of jazz.",
                staff: treble(triad([-1, 1, 3, 5], "Dm7") + triad([2, 4, 6, 8], "G7") + triad([-2, 0, 2, 4], "Cmaj7")),
                sound: [62, 65, 69, 72, 67, 71, 74, 77, 60, 64, 67, 71]
            ),
            LessonStep(
                "When you improvise, aim for the **3rd and 7th**: they tell the chords apart. Going from Dm7 to G7, C falls a half step to B while F stays put. The blues breaks the rule above: it uses dominant sevenths on I, IV and V alike.",
                sound: [65, 72, 65, 71]
            ),
            LessonStep(
                "In a piano roll, check the 7th by counting from the root: **10** half steps for 7 and m7, **11** for maj7. With four notes there's also a **third inversion**, with the 7th at the bottom: G7/F. If a chord sounds crowded, players often leave out the 5th. In Practice, play all four notes; turn sevenths on in the **Chords** menu."
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(triad([2, 4, 6, 8], "G7") + triad([-2, 0, 2, 4], "Cmaj7") + triad([-1, 1, 3, 5], "Dm7")
                          + triad([4, 6, 8, 10], "Bm7♭5")
                          + triad([4, 6, 8, 10], "B°7", accidentals: [.natural, .natural, .natural, .flat])),
            [
                "Dominant (7)": "Major triad + **10** half steps: G B D F. Pulls to the chord a 5th below.",
                "Major (maj7)": "Major triad + **11** half steps: C E G B. Warm, mellow.",
                "Minor (m7)": "Minor triad + **10** half steps: D F A C. Soft.",
                "Half-dim. (m7♭5)": "Diminished triad + **10** half steps: B D F A. Also ø7.",
                "Diminished (°7)": "Diminished triad + **9** half steps: B D F A♭. All minor 3rds.",
                "In a major key": "**Imaj7 ii7 iii7 IVmaj7 V7 vi7 viiø7**. The V is the only dominant.",
                "3rd and 7th": "The notes that tell the chords apart: aim for them in a solo.",
            ]
        )
    )
}
