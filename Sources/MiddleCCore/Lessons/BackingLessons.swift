/// Lessons for Chord Backing.
public enum BackingLessons {
    public static let all: [Lesson] = [behindAMelody, smallMoves]

    private static func keys(_ highlighted: [Int], _ names: [String]) -> KeyboardIllustration {
        KeyboardIllustration(highlighted: Set(highlighted), labels: Dictionary(uniqueKeysWithValues: zip(highlighted, names)))
    }

    public static let behindAMelody = Lesson(
        id: "backing.behind",
        title: "Chords Behind a Melody",
        summary: "One chord for each bar, on time, under somebody else’s tune.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "In a band, most of what a pianist plays isn’t the melody. It’s the **backing**: chords that carry the singer or the soloist. Players also call it **comping**."
            ),
            LessonStep(
                "A **chord chart** is all you need: a symbol for each bar, such as C, F, G, C. You decide where on the keyboard and in what rhythm. Play the first one, **C**.",
                keyboard: keys([60, 64, 67], ["C", "E", "G"]),
                sound: [60, 64, 67],
                task: .playEach([60, 64, 67])
            ),
            LessonStep(
                "The next bar is **F**. The shape is the same, further to the right: every other white key from F.",
                keyboard: keys([65, 69, 72], ["F", "A", "C"]),
                sound: [65, 69, 72],
                task: .playEach([65, 69, 72])
            ),
            LessonStep(
                "**The first beat matters most.** That’s where the ear expects the new chord. Tap on the first beat of each bar, and count the others.",
                rhythm: RhythmIllustration(RhythmPattern(beatsPerBar: 4, bars: [[.quarter, .quarterRest, .quarterRest, .quarterRest],
                                                                             [.quarter, .quarterRest, .quarterRest, .quarterRest]])!, labels: .counting),
                task: .playRhythm
            ),
            LessonStep(
                "So **look ahead**: while one chord sounds, your eyes are on the next symbol and your hand is getting ready. A simple chord on time beats a fine one that’s late."
            ),
            LessonStep(
                "You can also play the notes **one at a time**, a **broken chord**. It fills a slow tune without getting in its way.",
                keyboard: keys([60, 64, 67], ["C", "E", "G"]),
                sound: [60, 64, 67, 64],
                task: .playInOrder([60, 64, 67, 64])
            ),
            LessonStep(
                "**Leave room.** Play softer than the melody and stay below it. When the tune is busy, hold the chord; when it rests, there’s space for a little rhythm."
            ),
            LessonStep(
                "**When you produce**, the same holds: start a chord track with one long chord for each bar, then try other rhythms. The bass usually has the **root** already, so the chords don’t need to go down there."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: keys([60, 64, 67], ["C", "E", "G"]),
            [
                "Backing": "Chords under somebody else’s melody. Also called comping.",
                "Chord chart": "A symbol for each bar. Where and how you play it is up to you.",
                "First beat": "That’s where the new chord is expected.",
                "Look ahead": "Eyes on the next symbol while this chord sounds.",
                "Broken chord": "Its notes one at a time.",
                "Leave room": "Softer than the melody, and below it.",
            ]
        )
    )

    public static let smallMoves = Lesson(
        id: "backing.smallMoves",
        title: "Small Moves",
        summary: "Turn chords around so the hand hardly moves.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "With the root lowest, the hand jumps for every chord. But a chord is the same chord **whichever of its notes is lowest**, so you can choose the way up that’s nearest."
            ),
            LessonStep(
                "Here is **C** with E lowest: E G C.",
                keyboard: keys([52, 55, 60], ["E", "G", "C"]),
                sound: [52, 55, 60],
                task: .playEach([52, 55, 60])
            ),
            LessonStep(
                "**A minor** has two of the same notes, C and E. Keep them, and move only G up to **A**.",
                keyboard: keys([52, 57, 60], ["E", "A", "C"]),
                sound: [52, 57, 60],
                task: .playEach([52, 57, 60])
            ),
            LessonStep(
                "On to **F**: A and C stay, and E moves up to **F**. Three chords, and the hand has hardly moved.",
                keyboard: keys([53, 57, 60], ["F", "A", "C"]),
                sound: [53, 57, 60],
                task: .playEach([53, 57, 60])
            ),
            LessonStep(
                "The rule is short: **keep the notes that both chords have, and move the others to the nearest place**. It’s called **voice leading**, and it sounds smoother too, as if each finger sang a line of its own."
            ),
            LessonStep(
                "**Seventh chords** share even more. This is **Dm7** with F lowest: F A C D.",
                keyboard: keys([53, 57, 60, 62], ["F", "A", "C", "D"]),
                sound: [53, 57, 60, 62],
                task: .playEach([53, 57, 60, 62])
            ),
            LessonStep(
                "For **G7**, F and D stay. A goes down to **G**, and C down to **B**.",
                keyboard: keys([53, 55, 59, 62], ["F", "G", "B", "D"]),
                sound: [53, 55, 59, 62],
                task: .playEach([53, 55, 59, 62])
            ),
            LessonStep(
                "**In a piano roll** you can see it: with small moves the notes form nearly level lines, and with jumps they form blocks that go up and down. Move single notes by an octave until the lines are level."
            ),
            LessonStep(
                "In Chord Backing, choose **Close Together** in the menu to see these shapes on the keys."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: keys([52, 57, 60], ["E", "A", "C"]),
            [
                "Any way up": "A chord is the same whichever of its notes is lowest.",
                "Keep": "Notes that both chords have stay where they are.",
                "Move": "The others go to the nearest note of the new chord.",
                "Voice leading": "What this is called: each finger has a line of its own.",
                "C to Am": "Only G moves, up to A.",
                "Dm7 to G7": "F and D stay. A goes to G, and C to B.",
            ]
        )
    )
}
