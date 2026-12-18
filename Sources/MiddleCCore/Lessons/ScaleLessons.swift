/// Lessons for Scale Identification, in order. Keyboard illustrations around middle C (60).
public enum ScaleLessons {
    public static let all: [Lesson] = [steps, majorPattern, oneAccidental, twoAccidentals]

    private static func every(_ pitchClass: Int) -> Set<Int> { LessonTask.allKeys(pitchClass: pitchClass) }

    /// A major scale from `tonic` (MIDI) up an octave, as keys.
    private static func majorScale(from tonic: Int) -> [Int] {
        ScaleType.major.semitones.map { tonic + $0 } + [tonic + 12]
    }

    /// Keys labelled with the scale's spelled names.
    private static func scaleKeyboard(_ tonic: String, from midi: Int) -> KeyboardIllustration {
        let names = Scale(tonic: PitchName(tonic)!, type: .major).notes ?? []
        let keys = majorScale(from: midi)
        var labels: [Int: String] = [:]
        for (index, key) in keys.enumerated() { labels[key] = names[index % 7].description }
        return KeyboardIllustration(highlighted: Set(keys), labels: labels)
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
}
