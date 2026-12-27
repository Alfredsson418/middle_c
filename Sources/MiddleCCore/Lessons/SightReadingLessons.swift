/// Lessons for Sight-Reading Phrases, in order. In bass clef, like the mode's default.
public enum SightReadingLessons {
    public static let all: [Lesson] = [readingByShape, beforeYouPlay, howMelodiesMove]

    private static let gMajor = KeySignature(fifths: 1)!
    private static let fMajor = KeySignature(fifths: -1)!

    /// A melody in bass clef, written by name; `labels` go under notes by index.
    private static func bass(_ melody: String, _ key: KeySignature? = nil, labels: [Int: String] = [:]) -> StaffIllustration {
        StaffIllustration(clef: .bass, notes: names(melody).enumerated().map { note($1, .bass, labels[$0]) }, key: key)
    }

    private static func names(_ melody: String) -> [String] { melody.split(separator: " ").map(String.init) }

    private static func keys(_ melody: String) -> [Int] { names(melody).map { key($0) } }

    /// A melody to read and play. No sound: hearing it first would give it away.
    private static func play(_ text: String, _ melody: String, _ key: KeySignature? = nil,
                             labels: [Int: String] = [:]) -> LessonStep {
        LessonStep(text, staff: bass(melody, key, labels: labels), task: .playInOrder(keys(melody)))
    }

    public static let readingByShape = Lesson(
        id: "sightReading.shape",
        title: "Reading by Shape",
        summary: "Name the first note, then follow the ups and downs.",
        steps: [
            LessonStep(
                "Naming every note of a melody is slow. Instead, name the **first** note, then follow the **shape**: does the next note go up or down, and how far?",
                staff: bass("C3 D3 E3 C3", labels: [0: "C"]),
                sound: keys("C3 D3 E3 C3")
            ),
            play(
                "From a line to the space next to it, or a space to the line next to it, is a **step**: the next letter. Start on C, step up twice, then step back.",
                "C3 D3 E3 D3", labels: [0: "C"]
            ),
            play(
                "From a line to the next **line**, or a space to the next **space**, is a **3rd**: skip one letter. Start on C and go up in 3rds, then back one.",
                "C3 E3 G3 E3", labels: [0: "C"]
            ),
            play(
                "A **4th** goes from a line to a space, or a space to a line, like a step but clearly wider: skip two letters. Start on G: up a 4th, a step down, a step up.",
                "G2 C3 B2 C3", labels: [0: "G"]
            ),
            play(
                "Now mixed. Only the first note is named; let the shape give you the rest.",
                "G3 F3 E3 C3 D3 C3", labels: [0: "G"]
            ),
            LessonStep(
                "If you lose your place, find the nearest **landmark** and carry on from there: C in the 2nd space, F on the 4th line, middle C just above the staff.",
                staff: bass("C3 F3 C4", labels: [0: "C", 1: "F", 2: "C"]),
                sound: keys("C3 F3 C4")
            ),
            LessonStep(
                "In Practice, a cursor marks the note to play. After a wrong key it waits for the right one, so take the time you need."
            ),
        ],
        cheatSheet: CheatSheet(
            staff: bass("C3 D3 C3 E3 C3 F3", labels: [1: "step", 3: "3rd", 5: "4th"]),
            [
                "First note": "Name it. After that, read **up or down, and how far**.",
                "Step": "Line to the next space, or space to the next line: the **next letter**.",
                "3rd": "Line to line, or space to space: **skip one** letter.",
                "4th": "Line to space or space to line, wider than a step: **skip two** letters.",
                "Lost?": "Go to the nearest landmark. In bass clef: C in the 2nd space, F on the 4th line, middle C above the staff.",
            ]
        )
    )

    public static let beforeYouPlay = Lesson(
        id: "sightReading.before",
        title: "Before You Play",
        summary: "What to look for first, and where to keep your eyes.",
        audiences: [.sheetMusic],
        steps: [
            LessonStep(
                "A few seconds of looking saves most mistakes. Check the **clef**, the **key signature**, the **first note**, and the **highest and lowest** notes, so your hand starts in the right place.",
                staff: bass("G3 F#3 E3 D3 B2 G2", gMajor)
            ),
            LessonStep(
                "Next, find the notes the signature changes. One sharp makes every F an F♯. Click the line where this melody has its F♯.",
                staff: bass("G3 F#3 E3 D3 B2 G2", gMajor),
                task: .clickStaff(position: StaffPositionName.line(4))
            ),
            play("Now play it.", "G3 F#3 E3 D3 B2 G2", gMajor),
            LessonStep(
                "Look for **groups** you can take in at one glance. This melody is just two: a C major chord, one note at a time, then a run of steps back down.",
                staff: bass("C3 E3 G3 F3 E3 D3 C3", labels: [1: "chord", 4: "run down"]),
                sound: keys("C3 E3 G3 F3 E3 D3 C3")
            ),
            play("Play it: think of two groups, not seven notes.", "C3 E3 G3 F3 E3 D3 C3"),
            LessonStep(
                "Keep your eyes on the page and **ahead of your hands**: while one note sounds, read the next. Find keys by feeling for the groups of black keys instead of looking down."
            ),
            LessonStep(
                "Pick a tempo slow enough to keep going. Practice waits for you at a wrong note. With other players, do the opposite: let the mistake go and stay with the beat."
            ),
        ],
        cheatSheet: CheatSheet(
            staff: bass("G3 F#3 E3 D3 B2 G2", gMajor, labels: [1: "F♯"]),
            [
                "Look first": "Clef, key signature, first note, highest and lowest notes.",
                "Key": "Find the notes the signature changes **before** you start.",
                "Groups": "Runs of steps, and chords played one note at a time. Read each as one thing.",
                "Eyes": "On the page, **one note ahead** of your hands.",
                "Hands": "Feel for the groups of black keys instead of looking down.",
                "Tempo": "Slow enough to keep going.",
            ]
        )
    )

    public static let howMelodiesMove = Lesson(
        id: "sightReading.melodies",
        title: "How Melodies Move",
        summary: "Steps, leaps and coming home: for reading, improvising and writing.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "Most melodies move mainly by **step**, with a leap now and then for interest. Expecting that makes them easier to read, and easier to make up.",
                staff: bass("E3 D3 C3 D3 E3 G3 F3 E3"),
                sound: keys("E3 D3 C3 D3 E3 G3 F3 E3")
            ),
            play(
                "After a wide leap, a melody often **turns back by step**. Here it goes up a 4th, then steps down. Play it.",
                "G2 C3 B2 A2 G2"
            ),
            play(
                "Many melodies start on a note of the key's main chord and end on the **home note**, where they sound finished. This one is in F major: it starts on A and comes home to F. Play it, and mind the B♭.",
                "A2 Bb2 C3 Bb2 G2 F2", fMajor, labels: [0: "A", 5: "home"]
            ),
            LessonStep(
                "End on another note and the melody stays open, like a question. Listen: the first phrase stops on D, the second comes home to C.",
                staff: bass("C3 E3 D3 C3 E3 D3 C3", labels: [2: "open", 6: "home"]),
                sound: keys("C3 E3 D3 C3 E3 D3 C3")
            ),
            LessonStep(
                "To **improvise**, use the same recipe: start on a chord note, walk mostly by step, leap once, and come home. Try singing a short phrase first, then find it on the keys."
            ),
            LessonStep(
                "In a **piano roll** the shape is just as easy to see. Within a major or minor key, a step is 1 or 2 rows and a 3rd is 3 or 4. If a melody you've drawn sounds aimless, try fewer leaps and a last note on the home note."
            ),
        ],
        cheatSheet: CheatSheet(
            staff: bass("A2 Bb2 C3 Bb2 G2 F2", fMajor, labels: [0: "chord note", 5: "home"]),
            [
                "Movement": "Mostly **steps**, a leap now and then.",
                "After a leap": "Often a step back the other way.",
                "Start": "Often on a note of the key's main chord.",
                "End": "On the **home note** it sounds finished. On another note it stays open, like a question.",
                "Improvising": "Chord note, steps, one leap, home. Sing it first.",
                "Piano roll": "Step: 1–2 rows. 3rd: 3–4 rows.",
            ]
        )
    )
}
