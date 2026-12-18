/// Lessons for Scale Identification, in order. Keyboard illustrations around middle C (60).
public enum ScaleLessons {
    public static let all: [Lesson] = [
        steps, majorPattern, oneAccidental, twoAccidentals,
        minor, pentatonic, blues, modes, improvising,
    ]

    private static func every(_ pitchClass: Int) -> Set<Int> { LessonTask.allKeys(pitchClass: pitchClass) }

    /// A scale from `tonic` (MIDI) up an octave, as keys.
    private static func scaleKeys(_ type: ScaleType = .major, from tonic: Int) -> [Int] {
        type.semitones.map { tonic + $0 } + [tonic + 12]
    }

    private static func majorScale(from tonic: Int) -> [Int] { scaleKeys(.major, from: tonic) }

    /// Keys labelled with the scale's spelled names.
    private static func scaleKeyboard(_ tonic: String, _ type: ScaleType = .major, from midi: Int) -> KeyboardIllustration {
        let names = Scale(tonic: PitchName(tonic)!, type: type).notes ?? []
        let keys = scaleKeys(type, from: midi)
        var labels: [Int: String] = [:]
        for (index, key) in keys.enumerated() { labels[key] = names[index % names.count].description }
        return KeyboardIllustration(highlighted: Set(keys), labels: labels)
    }

    /// A "play this scale" step: the tonic labelled, the scale played first.
    private static func playStep(_ text: String, _ tonic: String, _ type: ScaleType, from midi: Int) -> LessonStep {
        LessonStep(text, keyboard: KeyboardIllustration(labels: [midi: PitchName(tonic)!.description]),
                   sound: scaleKeys(type, from: midi), task: .playEach(Set(scaleKeys(type, from: midi))))
    }

    public static let steps = Lesson(
        id: "scales.steps",
        title: "Whole and Half Steps",
        summary: "The two sizes of step scales are built from.",
        offersPractice: false,
        steps: [
            LessonStep(
                "A **half step** is the very next key, black or white, with nothing in between. **E–F** and **B–C** are half steps between two white keys: there's no black key between them.",
                keyboard: KeyboardIllustration(highlighted: [64, 65, 71, 72], labels: [64: "E", 65: "F", 71: "B", 72: "C"]),
                sound: [64, 65, 71, 72]
            ),
            LessonStep(
                "Play the key a half step above any **E**.",
                task: .play(every(5))
            ),
            LessonStep(
                "A **whole step** is two half steps: skip one key. **C–D** is a whole step, with C♯ between them.",
                keyboard: KeyboardIllustration(highlighted: [60, 62], labels: [60: "C", 61: "C♯", 62: "D"]),
                sound: [60, 62]
            ),
            LessonStep(
                "Play a whole step above any **E**. Skip F: it's the black key, **F♯**.",
                task: .play(every(6))
            ),
            LessonStep(
                "And a whole step above any **B**. Skip C: **C♯**.",
                task: .play(every(1))
            ),
        ]
    )

    public static let majorPattern = Lesson(
        id: "scales.major",
        title: "The Major Scale",
        summary: "W W H W W W H, and C major.",
        steps: [
            LessonStep(
                "A **major scale** climbs from a note to the same letter an octave up in eight notes, with steps **whole, whole, half, whole, whole, whole, half**.",
                keyboard: scaleKeyboard("C", from: 60),
                sound: majorScale(from: 60)
            ),
            LessonStep(
                "From C, that pattern lands exactly on the white keys: the half steps fall at **E–F** and **B–C**, where there's no black key. That's why **C major** has no sharps or flats.",
                keyboard: KeyboardIllustration(highlighted: [64, 65, 71, 72], labels: [60: "C", 64: "E", 65: "F", 71: "B", 72: "C"])
            ),
            LessonStep(
                "Play C major, from middle C up to the next C.",
                keyboard: KeyboardIllustration(labels: [60: "C"]),
                sound: majorScale(from: 60),
                task: .playEach(Set(majorScale(from: 60)))
            ),
            LessonStep(
                "A scale uses **every letter once**, in order: C D E F G A B. That rule decides whether a black key is spelled as a sharp or a flat, as the next lessons show."
            ),
        ]
    )

    public static let oneAccidental = Lesson(
        id: "scales.oneAccidental",
        title: "G Major and F Major",
        summary: "One sharp, one flat.",
        steps: [
            LessonStep(
                "Start the pattern on **G**: G A B C D E, and the last whole step lands on a black key. It's spelled **F♯** (the letter after E is F), so **G major has one sharp**.",
                keyboard: scaleKeyboard("G", from: 55),
                sound: majorScale(from: 55)
            ),
            LessonStep(
                "Play G major, from G up to G.",
                keyboard: KeyboardIllustration(labels: [55: "G"]),
                sound: majorScale(from: 55),
                task: .playEach(Set(majorScale(from: 55)))
            ),
            LessonStep(
                "Now start on **F**: F G A, then a **half** step to a black key. It's **B♭**, not A♯: A is already used, and the next letter is B. **F major has one flat**.",
                keyboard: scaleKeyboard("F", from: 53),
                sound: majorScale(from: 53)
            ),
            LessonStep(
                "Play F major, from F up to F.",
                keyboard: KeyboardIllustration(labels: [53: "F"]),
                sound: majorScale(from: 53),
                task: .playEach(Set(majorScale(from: 53)))
            ),
        ]
    )

    public static let twoAccidentals = Lesson(
        id: "scales.twoAccidentals",
        title: "D Major and B♭ Major",
        summary: "Two sharps, two flats.",
        steps: [
            LessonStep(
                "**D major** has two sharps: **F♯** and **C♯**. Each new sharp key adds one, a 5th up the circle: C, G, D, A …",
                keyboard: scaleKeyboard("D", from: 62),
                sound: majorScale(from: 62)
            ),
            LessonStep(
                "Play D major, from D up to D.",
                keyboard: KeyboardIllustration(labels: [62: "D"]),
                sound: majorScale(from: 62),
                task: .playEach(Set(majorScale(from: 62)))
            ),
            LessonStep(
                "**B♭ major** has two flats: **B♭** and **E♭**. Flat keys go the other way round the circle: C, F, B♭, E♭ …",
                keyboard: scaleKeyboard("Bb", from: 58),
                sound: majorScale(from: 58)
            ),
            LessonStep(
                "Play B♭ major, from B♭ up to B♭.",
                keyboard: KeyboardIllustration(labels: [58: "B♭"]),
                sound: majorScale(from: 58),
                task: .playEach(Set(majorScale(from: 58)))
            ),
            LessonStep(
                "C, G, F, D and B♭ major are what Practice asks for first. Add keys in Settings as these become easy."
            ),
        ]
    )

    // MARK: Beyond major

    public static let minor = Lesson(
        id: "scales.minor",
        title: "Minor Scales",
        summary: "Natural minor, and the harmonic minor of classical music.",
        audiences: [.sheetMusic],
        steps: [
            LessonStep(
                "Every major scale has a **relative minor** with the same notes, starting on its 6th degree. C major's is **A minor**: A B C D E F G, all white keys.",
                keyboard: scaleKeyboard("A", .naturalMinor, from: 57),
                sound: scaleKeys(.naturalMinor, from: 57)
            ),
            LessonStep(
                "Its pattern is **W H W W H W W**. The half steps fall in different places from major (after the 2nd and the 5th), and that's what makes minor sound darker.",
                keyboard: KeyboardIllustration(highlighted: [59, 60, 64, 65], labels: [57: "A", 59: "B", 60: "C", 64: "E", 65: "F"])
            ),
            playStep("Play **A natural minor**, from A up to A.", "A", .naturalMinor, from: 57),
            LessonStep(
                "Classical music usually raises the 7th. **A harmonic minor** has **G♯**, a half step below A, so melodies and cadences lean into the tonic. The wide gap from F to G♯ gives it its exotic sound.",
                keyboard: scaleKeyboard("A", .harmonicMinor, from: 57),
                sound: scaleKeys(.harmonicMinor, from: 57)
            ),
            playStep("Play **A harmonic minor**.", "A", .harmonicMinor, from: 57),
            LessonStep(
                "Pop, film and electronic music mostly use **natural minor**; harmonic minor turns up for drama or a classical touch. Turn either on in Practice's **Scales** menu."
            ),
        ]
    )

    public static let pentatonic = Lesson(
        id: "scales.pentatonic",
        title: "Pentatonic Scales",
        summary: "Five notes that never clash: the first scale for improvising.",
        audiences: [.improvising],
        steps: [
            LessonStep(
                "A **pentatonic** scale has five notes. **C major pentatonic** is C major without its 4th and 7th: **C D E G A**.",
                keyboard: scaleKeyboard("C", .majorPentatonic, from: 60),
                sound: scaleKeys(.majorPentatonic, from: 60)
            ),
            LessonStep(
                "Leaving out the 4th and 7th removes both half steps, so no two notes rub against each other. That's why it's the first scale for improvising: over a C major chord, any of these notes sounds fine."
            ),
            LessonStep(
                "**A minor pentatonic** uses the same five notes, starting on A: **A C D E G**. It's the scale behind countless rock, blues and pop solos and riffs.",
                keyboard: scaleKeyboard("A", .minorPentatonic, from: 57),
                sound: scaleKeys(.minorPentatonic, from: 57)
            ),
            playStep("Play **A minor pentatonic**, from A up to A.", "A", .minorPentatonic, from: 57),
            LessonStep(
                "The **black keys** form a pentatonic scale too: G♭ major pentatonic, or E♭ minor pentatonic. Play all five black keys in one octave, then try improvising on the black keys alone: nothing will clash.",
                keyboard: KeyboardIllustration(highlighted: [61, 63, 66, 68, 70]),
                sound: [63, 66, 68, 70, 73],
                task: .playEach([61, 63, 66, 68, 70])
            ),
        ]
    )

    public static let blues = Lesson(
        id: "scales.blues",
        title: "The Blues Scale",
        summary: "Minor pentatonic plus the blue note.",
        audiences: [.improvising],
        steps: [
            LessonStep(
                "The **blues scale** is the minor pentatonic plus one note: the **♭5**, the \"blue note\". In A: **A C D E♭ E G**.",
                keyboard: scaleKeyboard("A", .blues, from: 57),
                sound: scaleKeys(.blues, from: 57)
            ),
            LessonStep(
                "Use the blue note **in passing**: slide through it between the 4th and the 5th (D, E♭, E) rather than resting on it. That brief rub is the blues sound.",
                keyboard: KeyboardIllustration(highlighted: [62, 63, 64], labels: [62: "D", 63: "E♭", 64: "E"]),
                sound: [62, 63, 64]
            ),
            playStep("Play **A blues**, from A up to A.", "A", .blues, from: 57),
            LessonStep(
                "In a 12-bar blues in A, the chords are A, D and E, and A blues fits over all three. That makes it the scale to jam with first, in blues, rock, funk and soul."
            ),
            playStep("Now **C blues**, from middle C: C E♭ F G♭ G B♭ C.", "C", .blues, from: 60),
        ]
    )

    public static let modes = Lesson(
        id: "scales.modes",
        title: "Modes",
        summary: "Dorian, Mixolydian, Lydian and Phrygian: the major scale from another note.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "A **mode** is a major scale's notes played from a different starting note. The white keys from **D to D** make **D Dorian**: like D natural minor, but with a **natural 6th** (B, not B♭).",
                keyboard: scaleKeyboard("D", .dorian, from: 62),
                sound: scaleKeys(.dorian, from: 62)
            ),
            LessonStep(
                "Dorian is the brighter minor, heard all over jazz, funk, soul and house music. Play **D Dorian**.",
                keyboard: KeyboardIllustration(labels: [62: "D"]),
                sound: scaleKeys(.dorian, from: 62),
                task: .playEach(Set(scaleKeys(.dorian, from: 62)))
            ),
            LessonStep(
                "White keys from **G to G**: **G Mixolydian**, a major scale with a **flat 7th** (F, not F♯). Rock, blues and funk riffs live here.",
                keyboard: scaleKeyboard("G", .mixolydian, from: 55),
                sound: scaleKeys(.mixolydian, from: 55)
            ),
            playStep("Play **G Mixolydian**.", "G", .mixolydian, from: 55),
            LessonStep(
                "**F Lydian** (F to F) is major with a **sharp 4th** (B, not B♭): bright and floating, often heard in film and game music.",
                keyboard: scaleKeyboard("F", .lydian, from: 53),
                sound: scaleKeys(.lydian, from: 53)
            ),
            LessonStep(
                "**E Phrygian** (E to E) is minor with a **flat 2nd** (F, not F♯): dark, with a Spanish flavour, and common in metal.",
                keyboard: scaleKeyboard("E", .phrygian, from: 52),
                sound: scaleKeys(.phrygian, from: 52)
            ),
            LessonStep(
                "Every mode works from any note: **C Dorian** is C D E♭ F G A B♭. Turn modes on in Practice's **Scales** menu to learn them in every key."
            ),
        ]
    )

    public static let improvising = Lesson(
        id: "scales.using",
        title: "Scales for Improvising and Producing",
        summary: "Choosing a scale, landing on chord tones, and scales in a DAW.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "**Pick the scale from the key.** Over a track in A minor, A natural minor fits, and A minor pentatonic fits with even fewer wrong turns. Relative keys share their notes: C major and A minor are the same seven notes with a different home.",
                keyboard: scaleKeyboard("A", .minorPentatonic, from: 57)
            ),
            LessonStep(
                "**Land on chord tones.** End a phrase on a note of the chord underneath. Over A minor (A, C, E), stopping on C or E sounds settled; stopping on D or G sounds like the line wants to go on.",
                keyboard: KeyboardIllustration(highlighted: [57, 60, 64], labels: [57: "A", 60: "C", 64: "E"]),
                sound: [57, 60, 64]
            ),
            LessonStep(
                "Play the A minor chord's notes: **A, C and E**.",
                keyboard: KeyboardIllustration(labels: [57: "A"]),
                sound: [57, 60, 64],
                task: .playEach([57, 60, 64])
            ),
            LessonStep(
                "**Chords come from the scale.** Stack every other note of a scale to get the chords of its key: from C major, C–E–G, D–F–A, E–G–B and so on. Chord Identification will drill these.",
                keyboard: KeyboardIllustration(highlighted: [60, 64, 67], labels: [60: "C", 62: "D", 64: "E", 65: "F", 67: "G", 69: "A", 71: "B"])
            ),
            LessonStep(
                "**In a DAW.** Piano rolls can snap MIDI to a scale; in Logic, the Piano Roll's **Scale Quantize** moves notes into a chosen key and scale. Knowing the scale under your fingers means you play ideas in right instead of fixing them afterwards."
            ),
            LessonStep(
                "**A rough mood guide.** Major and Lydian: bright. Mixolydian: bright with an edge. Dorian: minor but hopeful. Natural minor: sad or serious. Phrygian and harmonic minor: dark and tense. Pentatonic: open, and nothing clashes. Blues: gritty."
            ),
        ]
    )
}
