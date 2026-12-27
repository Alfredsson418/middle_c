/// Lessons for Scale Practice.
public enum ScalePracticeLessons {
    public static let all: [Lesson] = [evenly, overADrone]

    private static let cMajor = [60, 62, 64, 65, 67, 69, 71, 72]
    private static func fingers(_ numbers: [Int], on keys: [Int]) -> [Int: String] {
        Dictionary(uniqueKeysWithValues: zip(keys, numbers.map(String.init)))
    }

    public static let evenly = Lesson(
        id: "scalePractice.evenly",
        title: "Playing a Scale Evenly",
        summary: "Which finger goes where, and how to pass the thumb.",
        steps: [
            LessonStep(
                "Fingers are numbered from the **thumb, 1**, to the **little finger, 5**, in both hands. A scale has more notes than a hand has fingers, so somewhere along it the hand has to move on."
            ),
            LessonStep(
                "**Right hand, going up:** 1 2 3, then the **thumb goes under** to F, then 2 3 4 5. Coming back down, the 3rd finger goes over the thumb.",
                keyboard: KeyboardIllustration(highlighted: Set(cMajor), labels: fingers([1, 2, 3, 1, 2, 3, 4, 5], on: cMajor)),
                sound: cMajor
            ),
            LessonStep(
                "Play it with your right hand: thumb on C, and thumb again on **F**.",
                keyboard: KeyboardIllustration(labels: fingers([1, 2, 3, 1, 2, 3, 4, 5], on: cMajor)),
                sound: cMajor,
                task: .playInOrder(cMajor)
            ),
            LessonStep(
                "**Left hand, going up:** 5 4 3 2 1, then the **3rd finger goes over** the thumb to A, then 2 1.",
                keyboard: KeyboardIllustration(highlighted: Set(cMajor.map { $0 - 12 }),
                                               labels: fingers([5, 4, 3, 2, 1, 3, 2, 1], on: cMajor.map { $0 - 12 })),
                sound: cMajor.map { $0 - 12 },
                task: .playInOrder(cMajor.map { $0 - 12 })
            ),
            LessonStep(
                "**C, G, D, A and E major** all use these fingers, in both hands. **F major** differs in the right hand: 1 2 3 4, with the 4th finger on B♭, then the thumb on C."
            ),
            LessonStep(
                "**Even beats fast.** The usual bump is right at the thumb. Start moving it as soon as its last key is let go, and keep the arm travelling along instead of twisting the wrist. Play slowly enough that you can't hear where the thumb is."
            ),
            LessonStep(
                "In Practice, play at **any speed**. Afterwards a bar per note shows the time before it: the same height all along is an even scale, and an orange bar is where you waited."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: Set(cMajor), labels: fingers([1, 2, 3, 1, 2, 3, 4, 5], on: cMajor)),
            [
                "Finger numbers": "**1** is the thumb, **5** the little finger, in both hands.",
                "Right hand up": "1 2 3 **1** 2 3 4 5: the thumb goes under after the 3rd finger.",
                "Left hand up": "5 4 3 2 1 **3** 2 1: the 3rd finger goes over the thumb.",
                "Same fingers": "C, G, D, A and E major.",
                "F major": "Right hand 1 2 3 4 **1** 2 3 4, with the 4th finger on B♭.",
                "Evenness": "Slow enough that the thumb can't be heard. Speed comes later.",
            ]
        )
    )

    public static let overADrone = Lesson(
        id: "scalePractice.drone",
        title: "Improvising over a Drone",
        summary: "One held note, one scale, and what to do with them.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "A **drone** is a note held under everything else. With only one note underneath, there are no chord changes to follow, so you can listen to what **each note of the scale** does against it."
            ),
            LessonStep(
                "Over a held A, these are the notes of **A minor pentatonic**. The numbers compare each with the major scale: **♭3** is a half step below the major 3rd.",
                keyboard: KeyboardIllustration(highlighted: [57, 60, 62, 64, 67, 69], labels: [57: "1", 60: "♭3", 62: "4", 64: "5", 67: "♭7", 69: "1"]),
                sound: [57, 60, 62, 64, 67, 69]
            ),
            LessonStep(
                "**Notes at rest:** the **1** and the **5** melt into the drone. Play **A**, then **E**.",
                keyboard: KeyboardIllustration(labels: [57: "A", 64: "E"]),
                sound: [57, 64],
                task: .playInOrder([57, 64])
            ),
            LessonStep(
                "**Notes that lean:** the 4 and the ♭7 want to go somewhere. Play **G**, then let it fall to **E**.",
                keyboard: KeyboardIllustration(labels: [67: "G", 64: "E"]),
                sound: [67, 64],
                task: .playInOrder([67, 64])
            ),
            LessonStep(
                "**Say something, then answer it.** Play three or four notes, stop, and play them again with a different ending. Leave a gap between the two: silence is what makes it sound like a phrase.",
                sound: [57, 60, 62, 60]
            ),
            LessonStep(
                "**Outside notes aren't wrong,** they're just tense. If you land on one, move a half step: there's nearly always a note of the scale right beside it."
            ),
            LessonStep(
                "**In a DAW:** put one long note on a pad or bass track, loop a few bars, and record ideas over it. With no chords yet, what you find can still go major, minor or modal when you write them. Keep the best bars and build the track from there."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: [57, 60, 62, 64, 67, 69], labels: [57: "1", 60: "♭3", 62: "4", 64: "5", 67: "♭7", 69: "1"]),
            [
                "Drone": "One note held under everything, so every note of the scale shows its character.",
                "At rest": "The **1** and the **5**: good places to stop.",
                "Leaning": "The **4** and the **♭7**: good places to be on the way.",
                "Phrases": "A few notes, a gap, then an answer with a different ending.",
                "Outside notes": "Move a **half step** to get back into the scale.",
                "In a DAW": "Loop one long note on a pad and record over it.",
            ]
        )
    )
}
