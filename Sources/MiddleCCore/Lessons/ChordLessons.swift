/// Lessons for Chord Identification, in order. Treble clef positions: -2 is C4 (middle C), 0 E4, 2 G4, 5 C5.
public enum ChordLessons {
    public static let all: [Lesson] = [triads, majorAndMinor, diminishedAndAugmented, chordsInAKey, inversions, sevenths,
                                       suspended, addedNotes, cadences, borrowed, ninths, rarerSevenths, symbols]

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

    /// A chord to play, its root labelled.
    private static func playChord(_ text: String, _ keys: [Int], _ root: String) -> LessonStep {
        LessonStep(text, keyboard: KeyboardIllustration(labels: [keys[0]: root]), sound: keys, task: .playEach(Set(keys)))
    }

    public static let cadences = Lesson(
        id: "chords.cadences",
        title: "Home and Away",
        summary: "Cadences: how chords end a phrase, or keep it open.",
        audiences: [.sheetMusic, .improvising, .production],
        steps: [
            LessonStep(
                "In a key, the **I** chord is **home**. The others lead away from it or back. The strongest way back is from **V**: in C major, from G to C.",
                staff: treble(triad([-2, 0, 2], "I") + triad([1, 3, 5], "IV") + triad([2, 4, 6], "V") + triad([-2, 0, 2], "I")),
                sound: [60, 64, 67, 65, 69, 72, 67, 71, 74, 60, 64, 67]
            ),
            playChord("Why V? Play **G7**. Its B lies a half step under C, and its F a half step above E. Both want to move.", [55, 59, 62, 65], "G"),
            playChord("Now let them: play **C**. That’s a **perfect cadence**, V to I, the full stop of music.", [60, 64, 67], "C"),
            LessonStep(
                "A phrase that stops **on V** is a **half cadence**. It’s a comma or a question: the music has to go on. Many melodies have two halves, the first ending on V, the second on I.",
                staff: treble(triad([-2, 0, 2], "I") + triad([1, 3, 5], "IV") + triad([-2, 0, 2], "I") + triad([2, 4, 6], "V")),
                sound: [60, 64, 67, 65, 69, 72, 60, 64, 67, 67, 71, 74]
            ),
            playChord("From **IV** to I is softer: a **plagal cadence**, known from the Amen after a hymn. Play **F**, and let C follow in your mind.", [53, 57, 60], "F"),
            playChord("After V the ear expects I. Give it **vi** instead and it’s a **deceptive cadence**: it shares two notes with I, but it isn’t home. Play **Am**.", [57, 60, 64], "A"),
            playChord("In a **minor** key, V is usually made major so it pulls as strongly. In A minor that’s **E**, with a **G♯** from the harmonic minor scale. Play it.", [52, 56, 59], "E"),
            LessonStep(
                "When you improvise, aim for a note of I just as the chord arrives. When you **produce**: a loop that ends on V pulls back to its start, one without V floats and can go round for ever."
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(triad([-2, 0, 2], "I") + triad([1, 3, 5], "IV") + triad([2, 4, 6], "V") + triad([3, 5, 7], "vi")),
            [
                "Perfect": "**V–I**. G to C: a full stop.",
                "Half": "Stops on **V**: a comma or a question.",
                "Plagal": "**IV–I**. F to C: a soft landing, as in Amen.",
                "Deceptive": "**V–vi**. G to Am: a surprise, and a reason to go on.",
                "In minor": "V is made **major**: E to Am, with G♯.",
                "Loops": "Ending on V pulls back to the start. Without V they float.",
            ]
        )
    )

    public static let borrowed = Lesson(
        id: "chords.borrowed",
        title: "Chords from Outside the Key",
        summary: "Sevenths that point at another chord: secondary dominants.",
        audiences: [.sheetMusic, .improvising, .production],
        steps: [
            LessonStep(
                "V7 pulls towards I. The same pull works on **any** chord: play the major chord with a 7th that lies a **5th above** it. For a moment that chord is treated as home. It’s called a **secondary dominant**."
            ),
            playChord("In C major, let’s point at **G**. A 5th above G is D, so play **D7**. It has an **F♯**, which isn’t in the key.", [62, 66, 69, 72], "D"),
            playChord("The F♯ moves up a half step, to **G**. Play the chord it was leading to.", [55, 59, 62], "G"),
            playChord("The same towards **Dm**: a 5th above D is A, so **A7**, with a **C♯** that leads up to D. Play it.", [57, 61, 64, 67], "A"),
            playChord("And towards **Am**: **E7**, with a **G♯**. Play it.", [52, 56, 59, 62], "E"),
            LessonStep(
                "They can follow each other like dominoes, each pointing at the next: **E7 A7 D7 G7 C**. Listen for the roots, going down a 5th or up a 4th every time.",
                sound: [52, 56, 62, 57, 61, 67, 50, 54, 60, 55, 59, 65, 48, 52, 55]
            ),
            LessonStep(
                "In **sheet music** the clue is an accidental that moves by a half step to the next chord. In analysis D7 in C is written **V7/V**: the five of five."
            ),
            LessonStep(
                "**Improvising** over D7 in C, keep the C major scale but play F♯ instead of F. **Producing** with the piano roll locked to a scale, you’ll have to unlock it to reach that note."
            ),
        ],
        cheatSheet: CheatSheet([
            "The idea": "A **major chord with a 7th**, a 5th above the chord it leads to.",
            "In C major": "A7 → Dm, B7 → Em, C7 → F, D7 → G, E7 → Am.",
            "The clue": "An accidental that goes on by a **half step**: F♯ up to G.",
            "Its name": "Secondary dominant. D7 in C is **V7/V**.",
            "A chain": "E7 A7 D7 G7 C: each points at the next.",
            "Improvising": "The key’s scale, with the chord’s own note in it: F♯ over D7.",
        ])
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

    public static let suspended = Lesson(
        id: "chords.suspended",
        title: "Suspended Chords",
        summary: "sus4 and sus2: the 3rd steps aside.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "In a **suspended** chord another note stands in for the 3rd. With the **4th** it's **sus4**: C F G. With the **2nd** it's **sus2**: C D G. The root and 5th stay.",
                staff: treble(triad([-2, 0, 2], "C") + triad([-2, 1, 2], "Csus4") + triad([-2, -1, 2], "Csus2")),
                sound: [60, 64, 67, 60, 65, 67, 60, 62, 67]
            ),
            LessonStep(
                "The 3rd is what makes a chord major or minor. A sus chord has none, so it's **neither**: open, and a little undecided. That's why you'll see **Csus4**, but not a major and a minor kind of it. A plain **Csus** means sus4."
            ),
            LessonStep(
                "Play **Csus4**: C F G.",
                staff: treble(triad([-2, 1, 2])),
                sound: [60, 65, 67],
                task: .playEach([60, 65, 67])
            ),
            LessonStep(
                "The 4th leans on the 3rd below it. Let it fall, F to E, and you're home: Csus4 to **C** is one of the most used moves there is. Play the C.",
                staff: treble(triad([-2, 0, 2])),
                sound: [60, 65, 67, 60, 64, 67],
                task: .playEach([60, 64, 67])
            ),
            LessonStep(
                "**sus2** is calmer and doesn't need to go anywhere. Play **Dsus2**: D E A.",
                staff: treble(triad([-1, 0, 3])),
                sound: [62, 64, 69],
                task: .playEach([62, 64, 69])
            ),
            LessonStep(
                "**7sus4** is a dominant seventh with the 4th in place of the 3rd. **G7sus4** is G C D F. It makes the way home longer: G7sus4, G7, C. Play it.",
                staff: treble(triad([2, 5, 6, 8])),
                sound: [67, 72, 74, 77],
                task: .playEach([67, 72, 74, 77])
            ),
            LessonStep(
                "Jamming on one chord? Go back and forth between the sus and the plain one: D, Dsus4, D, Dsus2. In a piano roll it's one note moving: from the root, the middle note is at **5** half steps for sus4, **2** for sus2, and 4 or 3 for major and minor. Sus chords also hide whether a track is major or minor, which leaves the melody free.",
                sound: [62, 66, 69, 62, 67, 69, 62, 66, 69, 62, 64, 69]
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(triad([-2, 1, 2], "Csus4") + triad([-2, -1, 2], "Csus2") + triad([2, 5, 6, 8], "G7sus4")),
            [
                "sus4": "The **4th** in place of the 3rd: C F G. **5 + 2** half steps. Also just **sus**.",
                "sus2": "The **2nd** in place of the 3rd: C D G. **2 + 5** half steps.",
                "7sus4": "A 7 chord with the 4th in place of the 3rd: G C D F.",
                "Major or minor": "**Neither**: the 3rd that decides it is missing.",
                "Where it goes": "The 4th falls to the 3rd: Csus4 to C.",
            ]
        )
    )

    public static let addedNotes = Lesson(
        id: "chords.added",
        title: "Sixths and Added Notes",
        summary: "6, m6 and add9: a triad with one note more.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "A triad can take in one more note without becoming a seventh chord. **C6** adds the **6th**: C E G A. **Cadd9** adds the **9th**, which is the 2nd an octave up: C E G D.",
                staff: treble(triad([-2, 0, 2], "C") + triad([-2, 0, 2, 3], "C6") + triad([-2, 0, 2, 6], "Cadd9")),
                sound: [60, 64, 67, 60, 64, 67, 69, 60, 64, 67, 74]
            ),
            LessonStep(
                "The 6th is a whole step above the 5th. Play **C6**: C E G A. Warm and settled, a friendly place to end.",
                staff: treble(triad([-2, 0, 2, 3])),
                sound: [60, 64, 67, 69],
                task: .playEach([60, 64, 67, 69])
            ),
            LessonStep(
                "C E G A are also the notes of **Am7**. What you call it depends on the lowest note and on what's around it: with C at the bottom it's C6, with A it's Am7.",
                staff: treble(triad([-2, 0, 2, 3], "C6") + triad([3, 5, 7, 9], "Am7")),
                sound: [60, 64, 67, 69, 69, 72, 76, 79]
            ),
            LessonStep(
                "**m6** is a minor triad with the same 6th, a whole step above the 5th. Play **Fm6**: F A♭ C D. Between F and C it makes a wistful way home: F, Fm6, C.",
                staff: treble(triad([1, 3, 5, 6], accidentals: [.natural, .flat])),
                sound: [65, 68, 72, 74],
                task: .playEach([65, 68, 72, 74])
            ),
            LessonStep(
                "Now **Cadd9**: C E G, and D on top. It's bright and wide.",
                staff: treble(triad([-2, 0, 2, 6])),
                sound: [60, 64, 67, 74],
                task: .playEach([60, 64, 67, 74])
            ),
            LessonStep(
                "Three that look alike: **Csus2** has the D *instead of* the E. **Cadd9** has both. **C9** has a 7th as well, B♭. The word **add** says: just this note, nothing in between.",
                sound: [60, 62, 67, 60, 64, 67, 74, 60, 64, 67, 70, 74]
            ),
            LessonStep(
                "To make plain chords bloom in a track, try add9 on the I and IV of the key: the added notes are in the scale, so nothing clashes. If it sounds crowded, keep the 9th an octave up, away from the 3rd. In a solo, the 6th and the 9th are safe, sweet notes over any major chord.",
                keyboard: KeyboardIllustration(highlighted: [60, 64, 67, 69, 74], labels: [60: "root", 64: "3rd", 67: "5th", 69: "6th", 74: "9th"]),
                sound: [60, 64, 67, 74, 65, 69, 72, 79]
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(triad([-2, 0, 2, 3], "C6") + triad([1, 3, 5, 6], "Fm6", accidentals: [.natural, .flat]) + triad([-2, 0, 2, 6], "Cadd9")),
            [
                "6": "Major triad + the **6th**, 9 half steps up: C E G A. Same notes as Am7.",
                "m6": "Minor triad + the same **6th**: F A♭ C D.",
                "add9": "Major triad + the **9th**, 14 half steps up: C E G D.",
                "sus2, add9, 9": "**sus2**: 2nd, no 3rd. **add9**: 3rd and 9th. **9**: a 7th too.",
                "Use": "Colour for a plain I or IV; the 6th chord is a soft ending.",
            ]
        )
    )

    public static let ninths = Lesson(
        id: "chords.ninths",
        title: "Ninth Chords",
        summary: "One more 3rd on a seventh chord: 9, maj9 and m9.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "Stack a 3rd on a triad and you get a seventh chord. Stack one more and it's a **ninth**: root, 3rd, 5th, 7th and **9th**. On the staff the snowman grows to five.",
                staff: treble(triad([-2, 0, 2], "C") + triad([-2, 0, 2, 4], "Cmaj7") + triad([-2, 0, 2, 4, 6], "Cmaj9")),
                sound: [60, 64, 67, 60, 64, 67, 71, 60, 64, 67, 71, 74]
            ),
            LessonStep(
                "The 9th is the same note as the **2nd**, an octave up. Which ninth chord it is, the 7th underneath decides: **maj9** grows out of maj7, **m9** out of m7, and a plain **9** out of 7."
            ),
            LessonStep(
                "Play **Cmaj9**: C E G B D. Lush and floating.",
                staff: treble(triad([-2, 0, 2, 4, 6])),
                sound: [60, 64, 67, 71, 74],
                task: .playEach([60, 64, 67, 71, 74])
            ),
            LessonStep(
                "Play **Dm9**: D F A C E. Mellow, at home in soul, jazz and slow electronic music.",
                staff: treble(triad([-1, 1, 3, 5, 7])),
                sound: [62, 65, 69, 72, 76],
                task: .playEach([62, 65, 69, 72, 76])
            ),
            LessonStep(
                "Play **C9**: C E G B♭ D. Like C7 it wants to go on, but it's rounder. Funk lives on it.",
                staff: treble(triad([-2, 0, 2, 4, 6], accidentals: [.natural, .natural, .natural, .flat])),
                sound: [60, 64, 67, 70, 74],
                task: .playEach([60, 64, 67, 70, 74])
            ),
            LessonStep(
                "Five notes are a handful. Players share them: the **root in the left hand** and the rest in the right. For Dm9 that's D low, and F A C E above it, which is an Fmaj7! The **5th** can go too, and with a bass player even the root. (In Practice all five count, in any order and with both hands.)",
                keyboard: KeyboardIllustration(highlighted: [50, 65, 69, 72, 76], labels: [50: "D", 65: "F", 69: "A", 72: "C", 76: "E"]),
                sound: [50, 65, 69, 72, 76]
            ),
            LessonStep(
                "It goes on in the same way: an **11th** is the 4th an octave up, and a **13th** the 6th. In a piano roll, count from the root: 7th at 10 or 11, 9th at **14**, 11th at 17, 13th at 21. **ii–V–I** with ninths: Dm9, G9, Cmaj9.",
                sound: [62, 65, 69, 72, 76, 55, 59, 62, 65, 69, 60, 64, 67, 71, 74]
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(triad([-2, 0, 2, 4, 6], "Cmaj9") + triad([-1, 1, 3, 5, 7], "Dm9")
                          + triad([-2, 0, 2, 4, 6], "C9", accidentals: [.natural, .natural, .natural, .flat])),
            [
                "9th": "The **2nd** an octave up: 14 half steps above the root.",
                "maj9": "maj7 + 9th: C E G B D. Lush.",
                "m9": "m7 + 9th: D F A C E. Mellow.",
                "9": "7 + 9th: C E G B♭ D. Funky, wants to go on.",
                "Two hands": "Root in the left, the rest in the right. The 5th can be left out.",
                "Further up": "**11** is the 4th, **13** the 6th, an octave up.",
            ]
        )
    )

    public static let rarerSevenths = Lesson(
        id: "chords.rareSevenths",
        title: "Two Rarer Sevenths",
        summary: "m(maj7) and +7: chords that pull.",
        audiences: [.improvising],
        steps: [
            LessonStep(
                "Mix the triads and 7ths you know in other ways, and two more useful chords turn up: a **minor** triad with a **major** 7th, and an **augmented** triad with a minor one.",
                staff: treble(triad([3, 5, 7, 9], "Am(maj7)", accidentals: [.natural, .natural, .natural, .sharp])
                              + triad([2, 4, 6, 8], "G+7", accidentals: [.natural, .natural, .sharp])),
                sound: [69, 72, 76, 80, 67, 71, 75, 77]
            ),
            LessonStep(
                "Play **Am(maj7)**: A C E G♯. Dark, with a sharp edge: a sound for suspense.",
                staff: treble(triad([3, 5, 7, 9], accidentals: [.natural, .natural, .natural, .sharp])),
                sound: [69, 72, 76, 80],
                task: .playEach([69, 72, 76, 80])
            ),
            LessonStep(
                "It's mostly met on the way somewhere. Keep an A minor chord and let one voice walk down from A: **Am, Am(maj7), Am7, Am6**. The line A G♯ G F♯ does all the work.",
                sound: [69, 72, 76, 81, 69, 72, 76, 80, 69, 72, 76, 79, 69, 72, 76, 78]
            ),
            LessonStep(
                "Play **G+7**: G B D♯ F. It's G7 with the 5th a half step higher, also written **G7♯5** or Gaug7.",
                staff: treble(triad([2, 4, 6, 8], accidentals: [.natural, .natural, .sharp])),
                sound: [67, 71, 75, 77],
                task: .playEach([67, 71, 75, 77])
            ),
            LessonStep(
                "G7 already pulls to C. In G+7 the D♯ pulls as well, a half step up to **E**, the 3rd of C. Use it in place of a plain 7 when you want to arrive with more of a push. Play the C it leads to.",
                keyboard: KeyboardIllustration(labels: [72: "C", 76: "E", 79: "G"]),
                sound: [67, 71, 75, 77, 72, 76, 79],
                task: .playEach([72, 76, 79])
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(triad([3, 5, 7, 9], "Am(maj7)", accidentals: [.natural, .natural, .natural, .sharp])
                          + triad([2, 4, 6, 8], "G+7", accidentals: [.natural, .natural, .sharp])),
            [
                "m(maj7)": "Minor triad + **11** half steps: A C E G♯. Dark, with an edge.",
                "Walking down": "**Am Am(maj7) Am7 Am6**: A G♯ G F♯ in one voice.",
                "+7": "Augmented triad + **10** half steps: G B D♯ F. Also 7♯5 or aug7.",
                "Where it goes": "Like a 7 chord, a 5th down, with a stronger pull: G+7 to C.",
            ]
        )
    )

    public static let symbols = Lesson(
        id: "chords.symbols",
        title: "Reading Any Chord Symbol",
        summary: "Take it apart: root, kind, number, extras, bass.",
        audiences: [.sheetMusic, .improvising, .production],
        steps: [
            LessonStep(
                "However long a chord symbol is, it's read from left to right: the **root**, the **kind** of triad, a **number** for how far it's stacked, any **changes**, and after a slash the **bass**."
            ),
            LessonStep(
                "**Root and kind.** A letter alone is major. **m**, **min** or **−** is minor, **°** or **dim** diminished, **+** or **aug** augmented, and **sus** has no 3rd. A **5** means there's nothing but root and 5th: a **power chord**. Play **C5**: C and G.",
                keyboard: KeyboardIllustration(highlighted: [48, 55], labels: [48: "C", 55: "G"]),
                sound: [48, 55],
                task: .playEach([48, 55])
            ),
            LessonStep(
                "**The number.** 7, 9, 11 and 13 stack 3rds, with a **minor** 7th unless it says **maj** (also M or Δ). So C9 has a B♭, and Cmaj9 a B. A **6**, or **add** and a number, adds just that note, without a 7th. Play **F6**: F A C D.",
                staff: treble(triad([1, 3, 5, 6])),
                sound: [65, 69, 72, 74],
                task: .playEach([65, 69, 72, 74])
            ),
            LessonStep(
                "The one that trips people up: **m** belongs to the triad and **maj** to the 7th. **Cm7** is a minor chord with a minor 7th, **Cmaj7** a major chord with a major 7th, and **Cm(maj7)** a minor chord with a major 7th.",
                sound: [60, 63, 67, 70, 60, 64, 67, 71, 60, 63, 67, 71]
            ),
            LessonStep(
                "**Changes** come last, often in brackets: ♭5 or ♯5 moves the 5th, ♭9 or ♯9 the 9th, each by a half step. **Bm7♭5** is Bm7 with an F in place of F♯. Play it: B D F A.",
                staff: treble(triad([4, 6, 8, 10])),
                sound: [71, 74, 77, 81],
                task: .playEach([71, 74, 77, 81])
            ),
            LessonStep(
                "**After the slash** is the lowest note, whether it's in the chord or not. **C/E** is C with E at the bottom, and **F/G** an F chord over a G. Play **F/G**: G low, then F A C.",
                keyboard: KeyboardIllustration(highlighted: [55, 65, 69, 72], labels: [55: "G", 65: "F", 69: "A", 72: "C"]),
                sound: [55, 65, 69, 72],
                task: .playEach([55, 65, 69, 72])
            ),
            LessonStep(
                "Met one you don't know? Play the root and the 3rd, or the 4th for a sus, and add what you can work out. It'll fit. **Play Freely** names the chord you hold, so you can check. More kinds of chords are in Practice's **Chords** menu, under More Chords."
            ),
        ],
        cheatSheet: CheatSheet([
            "Read it": "**Root, kind, number, changes, /bass**: C, m, 7, ♭5, /G♭.",
            "Kind": "None: major. **m, min, −**: minor. **°, dim**. **+, aug**. **sus**: no 3rd. **5**: root and 5th only.",
            "7 9 11 13": "Stacked 3rds with a **minor** 7th. With **maj, M, Δ**: a major one.",
            "6 and add": "Just that note, no 7th: C6, Cadd9.",
            "♭ and ♯": "After a number's name: that note a half step lower or higher. **ø** is m7♭5.",
            "Slash": "The lowest note: C/E, F/G.",
        ])
    )
}
