/// Lessons for Two Against Three.
public enum CrossRhythmLessons {
    public static let all: [Lesson] = [twoAgainstThree, inMusic]

    private static let wide = ScoreIllustration(right: "G4t Gt Gt G-", left: "C4 C C-", bpm: 60)
    private static let turned = ScoreIllustration(right: "G4 G G-", left: "C4t Ct Ct C-", bpm: 60)
    private static let tune = ScoreIllustration(right: "E4't F't G't E't F't G't | E4=", left: "C3' G3' C3' G3' | C3=", bpm: 44)
    private static let four = ScoreIllustration(right: "G4'' G'' G'' G'' G G-", left: "C4't C't C't C C-", bpm: 40)

    public static let twoAgainstThree = Lesson(
        id: "crossRhythm.twoAgainstThree",
        title: "Two Against Three",
        summary: "Two notes in one hand over three in the other, and how they fit.",
        audiences: [.sheetMusic, .improvising],
        steps: [
            LessonStep(
                "Sometimes one hand divides the time in **three** while the other divides it in **two**. That’s a **cross rhythm**. It sounds like two people walking at different speeds who meet again on every beat.",
                score: wide
            ),
            LessonStep(
                "Don’t try to think of two rhythms at once. Learn the **one** they make together. Split the time in **six**: the threes come on 1, 3 and 5, the twos on 1 and 4. So the hands go **together, right, left, right**."
            ),
            LessonStep(
                "The words “**not diff-i-cult**” have that rhythm: long, short, short, long. *Not* is both hands, *diff* the right, *i* the left, *cult* the right. Say it evenly, again and again, and tap it on your knees."
            ),
            LessonStep(
                "Now on the keys, as slowly as you like: C in the left hand, G in the right. Say the words and let the hands follow them.",
                score: wide,
                task: wide.task
            ),
            LessonStep(
                "The other way round, the left hand has the three: **together, left, right, left**. It feels like a new piece at first, because it is one for your hands.",
                score: turned,
                task: turned.task
            ),
            LessonStep(
                "The usual slip: the hand with **two** gives in, and its second note falls together with one of the threes. It belongs **between** them, on its own. If that happens, slow down until you can hear all four taps."
            ),
            LessonStep(
                "When the pattern runs by itself, **listen to one hand**, then to the other. Each should sound like a plain, even rhythm. That’s the goal: not four taps, but two lines."
            ),
        ],
        cheatSheet: CheatSheet(
            [
                "Three over two": "Together – three – two – three, and again.",
                "Count to six": "The threes on 1, 3, 5. The twos on 1 and 4.",
                "Words": "“Not diff-i-cult”: long, short, short, long.",
                "The usual slip": "The second of the two falls on one of the threes. It belongs between.",
                "In the end": "Listen to one hand at a time: each is even.",
            ]
        )
    )

    public static let inMusic = Lesson(
        id: "crossRhythm.inMusic",
        title: "Cross Rhythms in Music",
        summary: "From tapping to playing, and four against three.",
        audiences: [.sheetMusic, .improvising, .production],
        steps: [
            LessonStep(
                "In piano music it’s mostly a **melody in eighths over triplets**, or triplets over eighths, above all in the 19th century. The two lines float past each other, and nobody should hear the arithmetic."
            ),
            LessonStep(
                "Here the right hand has triplets, and the left goes between C and G. Play each hand alone until it needs no thought, and then both.",
                score: tune,
                task: tune.task
            ),
            LessonStep(
                "**To practise it in a piece**: play one beat, and stop on the next one. Then two beats. Put the hands together on the **beats**, where they meet, and let what’s between them stay light."
            ),
            LessonStep(
                "**Four against three** works the same way, over **twelve**: the fours on 1, 4, 7 and 10, the threes on 1, 5 and 9. In order: together, four, three, four, three, four. Some say “**pass the gold-en but-ter**”.",
                score: four,
                task: four.task
            ),
            LessonStep(
                "In a fast piece no one counts twelve. Get each hand running by itself, aim for the beats, and the notes between them fall into place. That only works once both hands are really even."
            ),
            LessonStep(
                "**When you improvise**, a few quarter-note triplets over a steady left hand make time seem to stretch. Keep the left hand simple. If it wavers, go back to two notes against three."
            ),
            LessonStep(
                "**In a DAW**, give each part its own grid: **1/8** for one and **1/8T** for the other. They meet on every beat. Three over two is also the core of many patterns with bells and drums from West Africa, and of music that grew from them."
            ),
        ],
        cheatSheet: CheatSheet(
            [
                "Hands alone": "Each until it needs no thought. Then both, one beat at a time.",
                "Meeting points": "The beats. What’s between them stays light.",
                "Four over three": "In twelve: fours on 1, 4, 7, 10, threes on 1, 5, 9.",
                "Words": "“Pass the gold-en but-ter.”",
                "Improvising": "Quarter-note triplets over a steady left hand stretch the time.",
                "DAW": "A grid of 1/8 for one part, 1/8T for the other.",
            ]
        )
    )
}
