/// Lessons for Key Signatures, in order.
public enum KeySignatureLessons {
    public static let all: [Lesson] = [whatItIs, namingTheKey, minorKeys, changingKey]

    private static let gMajor = KeySignature(fifths: 1)!
    private static let dMajor = KeySignature(fifths: 2)!
    private static let aMajor = KeySignature(fifths: 3)!
    private static let fMajor = KeySignature(fifths: -1)!
    private static let bFlatMajor = KeySignature(fifths: -2)!
    private static let eFlatMajor = KeySignature(fifths: -3)!

    private static func every(_ pitchClass: Int) -> Set<Int> { LessonTask.allKeys(pitchClass: pitchClass) }

    /// A treble staff in a key, with notes written by name ("F#5": the real pitch; the key decides the sign).
    private static func treble(_ signature: KeySignature, _ notes: [(String, String?)] = []) -> StaffIllustration {
        StaffIllustration(clef: .treble, notes: notes.map { note($0.0, .treble, $0.1) }, key: signature)
    }

    private static func bass(_ signature: KeySignature, _ notes: [(String, String?)] = []) -> StaffIllustration {
        StaffIllustration(clef: .bass, notes: notes.map { note($0.0, .bass, $0.1) }, key: signature)
    }

    public static let whatItIs = Lesson(
        id: "keySignatures.what",
        title: "What a Key Signature Is",
        summary: "Sharps or flats once, at the start, for every note of that letter.",
        audiences: [.production],
        steps: [
            LessonStep(
                "The sharps or flats just after the clef are the **key signature**. They apply to **every** note of that letter, in every octave, for the whole piece, so they don't have to be written each time.",
                staff: treble(gMajor),
                sound: [67, 69, 71, 72, 74, 76, 78, 79]
            ),
            LessonStep(
                "This signature has one sharp, on the F line. So **every F is F♯**: the F on the top line, and the F in the bottom space too, though neither has a sign of its own.",
                staff: treble(gMajor, [("F#5", "F♯"), ("F#4", "F♯")]),
                sound: [78, 66]
            ),
            LessonStep(
                "Play this note. Read the letter, then check the signature.",
                staff: treble(gMajor, [("F#5", nil)]),
                task: .play([78])
            ),
            LessonStep(
                "And this one, in the bottom space.",
                staff: treble(gMajor, [("F#4", nil)]),
                task: .play([66])
            ),
            LessonStep(
                "Letters the signature doesn't mention stay **natural**. Play this G.",
                staff: treble(gMajor, [("G4", nil)]),
                task: .play([67])
            ),
            LessonStep(
                "A **natural sign** (♮) in front of a note cancels the signature for it. This F is F natural, the white key.",
                staff: treble(gMajor, [("F5", nil)]),
                task: .play([77])
            ),
            LessonStep(
                "Sharps are always written in the same order, **F C G D A E B**, and flats the other way round, **B E A D G C F**. So two sharps are always F♯ and C♯; two flats are B♭ and E♭.",
                staff: treble(dMajor)
            ),
            LessonStep(
                "Bass clef uses the same pattern, one line lower. Play this note: a B, made flat by the signature.",
                staff: bass(bFlatMajor, [("Bb2", nil)]),
                task: .play([46])
            ),
            LessonStep(
                "A **piano roll** has no key signature: every key has its own row, so F♯ is just the black key above F. Knowing the key tells you which rows belong to it, and a DAW's scale snapping (such as Logic's Scale Quantize) can keep notes on them."
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(gMajor, [("F#5", "F♯"), ("F#4", "F♯"), ("F5", "F♮")]),
            [
                "Key signature": "Sharps or flats just after the clef. They apply to **every note of that letter**, in every octave.",
                "Other letters": "Stay **natural**.",
                "Natural sign ♮": "Cancels the signature for that note.",
                "Sharp order": "**F C G D A E B**: two sharps are always F♯ and C♯.",
                "Flat order": "**B E A D G C F**: two flats are always B♭ and E♭.",
                "Piano roll": "No signature: each key has its own row. The key tells you which rows to use.",
            ]
        )
    )

    public static let namingTheKey = Lesson(
        id: "keySignatures.naming",
        title: "Naming the Major Key",
        summary: "The last sharp, or the second-to-last flat.",
        steps: [
            LessonStep(
                "Each signature belongs to one major key. **No sharps or flats** is **C major**.",
                staff: treble(.none),
                sound: [60, 64, 67]
            ),
            LessonStep(
                "With **sharps**, the last sharp is the 7th note of the major scale, a half step below the key note. So the key is **a half step above the last sharp**: last sharp F♯, G major; last sharp C♯, D major.",
                staff: treble(dMajor),
                sound: [61, 62]
            ),
            LessonStep(
                "Which major key has three sharps? The last one is G♯. Play its key note, in any octave.",
                staff: treble(aMajor),
                task: .play(every(9))
            ),
            LessonStep(
                "With **flats**, the **second-to-last flat** is the key: B♭ E♭ A♭ is **E♭ major**.",
                staff: treble(eFlatMajor),
                sound: [63, 67, 70]
            ),
            LessonStep(
                "Which major key has two flats? Play its key note.",
                staff: treble(bFlatMajor),
                task: .play(every(10))
            ),
            LessonStep(
                "**One flat** has no second-to-last, so learn it by heart: one flat is **F major**. Play F.",
                staff: treble(fMajor),
                task: .play(every(5))
            ),
            LessonStep(
                "Practice shows a signature and asks for the major key: play its key note in any octave. Start with up to two sharps or flats, and add more in the **Keys** menu as they become easy."
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(KeySignature(fifths: 3)!),
            [
                "None": "No sharps or flats: **C major**.",
                "Sharps": "The key is a **half step above the last sharp**. F♯ → G, C♯ → D, G♯ → A.",
                "Flats": "The **second-to-last flat** is the key. B♭ E♭ → B♭, B♭ E♭ A♭ → E♭.",
                "One flat": "**F major**: learn it by heart.",
                "Up to two": "G (F♯), D (F♯ C♯), F (B♭), B♭ (B♭ E♭).",
            ]
        )
    )

    public static let changingKey = Lesson(
        id: "keySignatures.changing",
        title: "Changing Key",
        summary: "How music moves to another home, and how to notice.",
        audiences: [.sheetMusic, .improvising, .production],
        steps: [
            LessonStep(
                "Longer pieces rarely stay in one key. Moving to another is called a **modulation**: a new note becomes home. It makes a middle part sound new, and the return feel like coming back."
            ),
            LessonStep(
                "The nearest keys share all their notes but one: those with **one sign more or fewer**. From C major that’s **G** and **F**, and the relative minors **Am**, **Em** and **Dm**."
            ),
            LessonStep(
                "From C to **G**, a single note changes: F becomes **F♯**. When every F in a passage has a sharp, the music has moved. Play F♯.",
                staff: StaffIllustration(clef: .treble, notes: [note("F#4", .treble)]),
                task: .play([66])
            ),
            LessonStep(
                "From C to **F**, B becomes **B♭**. Play it.",
                staff: StaffIllustration(clef: .treble, notes: [note("Bb4", .treble)]),
                task: .play([70])
            ),
            LessonStep(
                "A smooth change goes through a chord that’s in **both** keys, a **pivot chord**. Am is in C and in G. After it comes the new key’s V7, and then its I: **C, Am, D7, G**.",
                sound: [60, 64, 67, 57, 60, 64, 62, 66, 72, 67, 71, 74]
            ),
            LessonStep(
                "Play the chord that settles it, **D7**: with F♯ and C it can only belong to G.",
                keyboard: KeyboardIllustration(labels: [62: "D"]),
                sound: [62, 66, 69, 72],
                task: .playEach([62, 66, 69, 72])
            ),
            LessonStep(
                "**On paper**, a short visit is written with accidentals. For a longer stay there’s a double bar line and a **new key signature**. Look through a piece for both before you begin."
            ),
            LessonStep(
                "Many songs simply **lift** the last chorus a half or a whole step, with no pivot at all. In a DAW you select its notes and move them up 1 or 2 semitones; at the piano, everything gets a new shape under the hand."
            ),
        ],
        cheatSheet: CheatSheet([
            "Modulation": "Another note becomes **home**.",
            "Nearest keys": "One sign more or fewer, and their relative minors. From C: G, F, Am, Em, Dm.",
            "C to G": "F becomes **F♯**.",
            "C to F": "B becomes **B♭**.",
            "Pivot chord": "One that’s in **both** keys, then the new V7 and I: C, Am, D7, G.",
            "On paper": "Accidentals for a visit, a double bar line and a new signature for a stay.",
            "A lift": "The last chorus a half or whole step up, all at once.",
        ])
    )

    public static let minorKeys = Lesson(
        id: "keySignatures.minor",
        title: "Minor Keys",
        summary: "Every signature is also a minor key: the relative minor.",
        audiences: [.sheetMusic, .improvising],
        steps: [
            LessonStep(
                "Every signature also stands for a **minor key** with the same notes, its **relative minor**. Its key note is the major key's **6th note**, three half steps below the major key note.",
                staff: treble(gMajor),
                sound: [64, 67, 71]
            ),
            LessonStep(
                "One sharp is G major, or **E minor**. Play E.",
                staff: treble(gMajor),
                task: .play(every(4))
            ),
            LessonStep(
                "Two flats is B♭ major. Its relative minor is three half steps below B♭. Play it.",
                staff: treble(bFlatMajor),
                task: .play(every(7))
            ),
            LessonStep(
                "Two sharps is D major, or which minor key? Play its key note.",
                staff: treble(dMajor),
                task: .play(every(11))
            ),
            LessonStep(
                "To tell which one a piece is in, look at where it starts and ends: music in E minor usually ends on E. Minor music often raises its 7th, written as an accidental: the **D♯** here is a clue for E minor.",
                staff: treble(gMajor, [("E4", "E"), ("G4", "G"), ("B4", "B"), ("D#5", "D♯"), ("E5", "E")]),
                sound: [64, 67, 71, 75, 76]
            ),
            LessonStep(
                "When jamming, the same holds by ear: if a tune keeps coming home to E and its notes fit one sharp, play in E minor (and G major's notes all fit). Turn on **Minor** in Practice's Keys menu to be asked for minor keys too."
            ),
        ],
        cheatSheet: CheatSheet(
            staff: treble(gMajor, [("E4", "E"), ("G4", "G"), ("B4", "B"), ("D#5", "D♯")]),
            [
                "Relative minor": "Same signature, same notes. Its key note is the major key's **6th note**.",
                "Counting": "Three half steps **below** the major key note: G → E, D → B, F → D, B♭ → G.",
                "None": "**A minor**.",
                "Major or minor?": "Look where the music starts and ends. A raised 7th as an accidental (D♯ in E minor) points to minor.",
            ]
        )
    )
}
