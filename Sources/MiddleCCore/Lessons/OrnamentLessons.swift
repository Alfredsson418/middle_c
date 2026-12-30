/// Lessons for Ornaments.
public enum OrnamentLessons {
    public static let all: [Lesson] = [smallNotes, signs, trills]

    private static func line(_ text: String, bpm: Int = 80) -> ScoreIllustration { ScoreIllustration(right: text, bpm: bpm) }

    private static let crushed = line("C4 D (D4)E4 F | G4=")
    private static let leaning = line("G4 F {F4}E4- | D4 F E-")
    private static let upper = line("G4 F E:i D | C4=", bpm: 72)
    private static let lower = line("G4 F E:m F | G4=", bpm: 72)
    private static let turn = line("C4 D E-:s | F4 D C-", bpm: 72)
    private static let trill = line("C4 F E-:tr | D4 E C-", bpm: 72)

    public static let smallNotes = Lesson(
        id: "ornaments.smallNotes",
        title: "Small Notes",
        summary: "Grace notes: the ones that are crushed in, and the ones that lean.",
        audiences: [.sheetMusic, .improvising, .production],
        steps: [
            LessonStep(
                "Some notes are printed **small**. They’re **grace notes**, and they aren’t counted: the bar is full without them. Their time comes out of a note beside them. What makes a tune sparkle this way is called an **ornament**."
            ),
            LessonStep(
                "A small note with a **line through its stem** is **crushed** into the big one: as short as can be. Its Italian name is **acciaccatura**. Let both fingers fall nearly together, and let go of the small one at once.",
                score: crushed,
                task: crushed.task
            ),
            LessonStep(
                "The big note gets the **weight**, the small one only brushes by. If it sounds like two notes of the same worth, it’s too slow or too loud."
            ),
            LessonStep(
                "A small note **without** a line is often another thing in music from the time of Mozart: an **appoggiatura**, from the Italian for leaning. It takes about **half** of the big note’s time, and it’s the louder of the two. Hear how it rubs, and then lets go.",
                score: leaning,
                task: leaning.task
            ),
            LessonStep(
                "Why not write two plain notes? The small one says how to play it: **lean, and release**. In later music the line is sometimes missing though the note is meant to be quick. Listen to what suits the tune, or see what the editor says."
            ),
            LessonStep(
                "**When you improvise**, a crushed note from just below is a favourite in blues and country: slide from a black key onto the white one beside it, with one finger. Here from E♭ to E, in the middle of a C chord.",
                keyboard: KeyboardIllustration(highlighted: [63, 64], labels: [60: "C", 63: "E♭", 64: "E", 67: "G"]),
                sound: [63, 64, 67],
                task: .playInOrder([63, 64, 67])
            ),
            LessonStep(
                "**In a piano roll** a crushed note is a tiny bar just before the beat, or right on it, softer than the one it leads to. Quantizing pulls it onto the grid and spoils it, so quantize first and add small notes after."
            ),
        ],
        cheatSheet: CheatSheet(
            [
                "Grace note": "Printed small, and not counted: it borrows its time.",
                "With a line": "Crushed (acciaccatura): as short as can be.",
                "Without a line": "Often leaning (appoggiatura): about half the big note’s time.",
                "Weight": "Crushed: on the big note. Leaning: on the small one.",
                "Blues": "Slide from a black key onto the white one beside it.",
                "Piano roll": "A tiny, soft bar. Add it after quantizing.",
            ]
        )
    )

    public static let signs = Lesson(
        id: "ornaments.signs",
        title: "Mordents and Turns",
        summary: "Signs over a note that stand for three or four quick ones.",
        audiences: [.sheetMusic, .improvising],
        steps: [
            LessonStep(
                "Other ornaments are signs **over** a note. Each stands for a few quick notes, made from the written one and its **neighbours in the key**: the next letter up or down, with the sharps and flats of the key signature."
            ),
            LessonStep(
                "A short **zigzag** is an **upper mordent**: the note, the one **above**, and the note again. Two quick ones, and then you stay. Here the E becomes E F E.",
                score: upper,
                task: upper.task
            ),
            LessonStep(
                "A zigzag with a **line through it** is a **mordent**, and goes **down**: here E D E. A way to remember it: the line points below.",
                score: lower,
                task: lower.task
            ),
            LessonStep(
                "The names aren’t used the same way everywhere: in some books “mordent” is the one going up, and “inverted mordent” the other. Trust the **sign**. For Bach the plain zigzag was a short trill that began on the note above."
            ),
            LessonStep(
                "A sideways S is a **turn**. It goes all the way round the note: **above, the note, below, the note**. Over this E: F E D E.",
                score: turn,
                task: turn.task
            ),
            LessonStep(
                "The sign can also stand **after** the note. Then play the note first, and turn just before the next one."
            ),
            LessonStep(
                "**Learn the tune bare.** Play it without any ornament until it walks steadily. Then put them in, and keep the walk: an ornament fits **inside** its note, and the next one doesn’t wait. If it can’t be done in time, a simpler ornament is better than a limp."
            ),
            LessonStep(
                "**When you improvise**, these make a plain tune yours: a mordent where a note repeats, a turn on a long one. The piano can’t hold a note as a voice does, so a little movement keeps it alive. A few are enough."
            ),
        ],
        cheatSheet: CheatSheet(
            [
                "Zigzag": "Upper mordent: the note, above, the note.",
                "Zigzag with a line": "Mordent: the note, below, the note.",
                "Sideways S": "Turn: above, the note, below, the note.",
                "Neighbours": "The next letters in the key, with its sharps and flats.",
                "In time": "It fits inside its note. The next one doesn’t wait.",
                "Practising": "The tune bare first, then the ornaments.",
            ]
        )
    )

    public static let trills = Lesson(
        id: "ornaments.trills",
        title: "Trills",
        summary: "Two notes back and forth, and how to keep them even.",
        audiences: [.sheetMusic, .production],
        steps: [
            LessonStep(
                "***tr*** over a note is a **trill**: go back and forth between the note and the one above it for as long as the note lasts. A wavy line after the letters shows how far, if it’s long."
            ),
            LessonStep(
                "Here the E alternates with F. Go slowly for now, and count nothing but the pairs.",
                score: trill,
                task: trill.task
            ),
            LessonStep(
                "**Which note first?** Up to about Mozart’s time, trills usually began on the note **above**. Later ones mostly begin on the **written** note. Both are fine here, and many editions say what they suggest."
            ),
            LessonStep(
                "**How fast?** As fast as you can play it **evenly**, no faster. An even, calm trill sounds better than a hurried one that stumbles, and nobody counts the notes."
            ),
            LessonStep(
                "Keep the fingertips **on the keys** and hardly lift them. Let the forearm **rock** a little from side to side, as when you turn a key in a lock. Fingers 1 and 3, or 2 and 3, are the easiest pairs. If your arm gets tight, stop and shake it out.",
                symbol: "arrow.left.arrow.right"
            ),
            LessonStep(
                "To build one up, play four notes and stop, then six, then eight, always landing softly on the last. Speed comes from staying loose, over days and not in an afternoon.",
                keyboard: KeyboardIllustration(highlighted: [64, 65], labels: [64: "E", 65: "F"]),
                sound: [64, 65, 64, 65, 64],
                task: .playInOrder([64, 65, 64, 65, 64])
            ),
            LessonStep(
                "Many trills **end** with a small turn: the note below and the note once more, leading on. It’s often written out as two small notes."
            ),
            LessonStep(
                "**In a piano roll**, a trill of equal bars at one strength sounds like a machine. Let it start a little slower, vary the velocities, and give the first note the most weight."
            ),
        ],
        cheatSheet: CheatSheet(
            [
                "tr": "Back and forth with the note above, as long as the note lasts.",
                "Starting note": "Above, up to about Mozart. The written note, later.",
                "Speed": "As fast as it stays even.",
                "Hand": "Fingertips on the keys, forearm rocking, nothing tight.",
                "Building it up": "Four notes and stop, then six, then eight.",
                "Ending": "Often the note below and the note again, leading on.",
            ]
        )
    )
}
