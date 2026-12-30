/// Lessons for Scale Practice.
public enum ScalePracticeLessons {
    public static let all: [Lesson] = [evenly, everyKey, handsTogether, arpeggios, twoAtOnce, overADrone]

    private static let cMajor = [60, 62, 64, 65, 67, 69, 71, 72]
    private static let fMajor = [65, 67, 69, 70, 72, 74, 76, 77]
    private static let bFlatMajor = [58, 60, 62, 63, 65, 67, 69, 70]
    private static let eFlatMajor = [51, 53, 55, 56, 58, 60, 62, 63]
    private static let dFlatMajor = [61, 63, 65, 66, 68, 70, 72, 73]
    private static let cArpeggio = [60, 64, 67, 72, 76, 79, 84]
    private static let thirds = ScoreIllustration(right: "C4+E4 D4+F4 E4+G4-", bpm: 60)
    private static let octaves = ScoreIllustration(right: "C4+C5 D4+D5 E4+E5-", bpm: 60)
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

    public static let everyKey = Lesson(
        id: "scalePractice.everyKey",
        title: "Fingers for Every Key",
        summary: "One rule that gives you the fingers for all the black keys.",
        steps: [
            LessonStep(
                "Every major and minor scale has seven notes, played as a group of **three** fingers and a group of **four**: 1 2 3, 1 2 3 4, over and over. Only the place where you start in that pattern changes."
            ),
            LessonStep(
                "**The rule:** the thumb is short, so it plays **white keys**, and long fingers play the black ones. In B♭ major with the right hand the thumb takes **C** and **F**.",
                keyboard: KeyboardIllustration(labels: fingers([2, 1, 2, 3, 1, 2, 3, 4], on: bFlatMajor)),
                sound: bFlatMajor,
                task: .playInOrder(bFlatMajor)
            ),
            LessonStep(
                "**With only two white keys the thumb has no choice.** D♭ major is the easiest scale under the hand, although it looks the hardest: 2 3 on the pair of black keys, 2 3 4 on the group of three, and the thumb on **F** and **C**.",
                keyboard: KeyboardIllustration(labels: fingers([2, 3, 1, 2, 3, 4, 1, 2], on: dFlatMajor)),
                sound: dFlatMajor,
                task: .playInOrder(dFlatMajor)
            ),
            LessonStep(
                "**The left hand** follows the same rule. B♭, E♭, A♭ and D♭ major all go **3 2 1, 4 3 2 1, 3**. Here’s E♭: the thumb takes **G** and **D**.",
                keyboard: KeyboardIllustration(labels: fingers([3, 2, 1, 4, 3, 2, 1, 3], on: eFlatMajor)),
                sound: eFlatMajor,
                task: .playInOrder(eFlatMajor)
            ),
            LessonStep(
                "**The 4th finger comes once in each octave,** so it’s the one to remember. If you know which key it plays, the rest falls into place: in F major with the right hand, it’s **B♭**.",
                keyboard: KeyboardIllustration(labels: fingers([1, 2, 3, 4, 1, 2, 3, 4], on: fMajor)),
                sound: fMajor,
                task: .playInOrder(fMajor)
            ),
            LessonStep(
                "**White-key minor scales** (A, D, E, G and C minor) take the fingers of C major in both hands."
            ),
            LessonStep(
                "In Practice, the usual fingers stand over the notes. The app can’t see which ones you use, so check that yourself, and turn the numbers off once you know them. Add keys in the **Scales** menu, one sharp or flat at a time."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: Set(bFlatMajor), labels: fingers([2, 1, 2, 3, 1, 2, 3, 4], on: bFlatMajor)),
            [
                "Pattern": "Groups of **3** and **4** fingers, over and over.",
                "Thumb": "On **white** keys, straight after a black one if possible.",
                "4th finger": "Once an octave: remember which key it plays.",
                "Right hand, flats": "B♭: thumb on C and F. E♭: F and C. A♭: C and F. D♭: F and C.",
                "Left hand, flats": "B♭ E♭ A♭ D♭: **3 2 1 4 3 2 1 3**.",
                "Minor": "A, D, E, G and C minor like C major.",
            ]
        )
    )

    public static let handsTogether = Lesson(
        id: "scalePractice.together",
        title: "Scales with Both Hands",
        summary: "When the thumbs don’t cross at the same time.",
        steps: [
            LessonStep(
                "Both hands play the same notes, an octave apart. What makes it hard is that the thumbs **don’t cross together**: going up in C major, the right thumb goes under to **F**, and the left hand crosses over to **A**."
            ),
            LessonStep(
                "**Learn the meeting points.** In C, G, D, A and E major, both **3rd fingers** play together, twice in every octave. In C that’s on **E** and **A**. Play E in both hands, then A.",
                keyboard: KeyboardIllustration(labels: [52: "3", 57: "3", 64: "3", 69: "3"]),
                sound: [52, 64, 57, 69],
                task: .playEach([52, 64, 57, 69])
            ),
            LessonStep(
                "**Start in opposite directions.** With both thumbs on middle C and moving apart, the hands mirror each other and cross at the same moment. It’s a good way to get used to playing two scales at once."
            ),
            LessonStep(
                "**Then the same way, an octave apart.** First only the first five notes. Then add one note at a time, always up to the next crossing, and stop there."
            ),
            LessonStep(
                "**The weaker hand sets the speed.** If one hand is late, play it alone at the speed you want, then join them again a little slower."
            ),
            LessonStep(
                "In Practice, choose **Both Hands** in the Scales menu. You’ll see how even it was and how many milliseconds apart the hands were: under about 30 sounds like one."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(labels: [48: "5", 52: "3", 57: "3", 60: "1", 64: "3", 69: "3", 72: "5"]),
            [
                "The hard part": "The two thumbs cross at **different notes**.",
                "Meeting points": "In C, G, D, A and E major both **3rd fingers** play together: in C on E and A.",
                "First": "Opposite directions from one note: the hands mirror each other.",
                "Then": "The same way, adding a note at a time.",
                "Speed": "What the weaker hand can do.",
            ]
        )
    )

    public static let twoAtOnce = Lesson(
        id: "scalePractice.twoAtOnce",
        title: "Thirds, Octaves and Repeated Notes",
        summary: "Three things that tire a hand, and how to do them loosely.",
        audiences: [.sheetMusic],
        steps: [
            LessonStep(
                "Longer pieces ask for things a plain scale doesn’t: two notes at once in one hand, or the same key again and again. They’re hard because the hand wants to **stiffen**. So the rule here is: short, slow and loose, a few minutes a day.",
                symbol: "hand.raised"
            ),
            LessonStep(
                "**Thirds** are every other note of the scale, played together. In C the right hand takes C and E with **1 and 3**, D and F with **2 and 4**, E and G with **3 and 5**. Then the whole hand moves on to F with 1 and 3.",
                score: thirds,
                task: thirds.task
            ),
            LessonStep(
                "Both notes have to land **at the same moment**. If they don’t, one finger is lifting higher than the other. Rest both on their keys first, and press them as one. Practice shows how far apart they were."
            ),
            LessonStep(
                "It helps to play the **lower** notes legato alone, and then the **upper** ones, with the same fingers as in the thirds. The upper line is mostly the one that sings."
            ),
            LessonStep(
                "In **octaves** the hand is a fixed frame: thumb and little finger, with the wrist as a loose hinge. Move from the **forearm** and let the hand fall. On black keys many use the 4th finger instead of the 5th.",
                score: octaves,
                task: octaves.task
            ),
            LessonStep(
                "Don’t hold the stretch between two octaves: let the hand **close** a little on the way. If your hand can’t reach an octave without strain, leave them out. A piece loses little when you play only the outer note."
            ),
            LessonStep(
                "For **fast repeated notes**, change the finger each time: **3 2 1, 3 2 1**. Each one brushes the key and slides off towards you, so the next has room. On some keyboards a key has to come most of the way up before it sounds again.",
                keyboard: KeyboardIllustration(labels: [67: "3 2 1"]),
                sound: [67, 67, 67, 67, 67, 67],
                task: .playInOrder([67, 67, 67, 67, 67, 67])
            ),
            LessonStep(
                "**Stop when it burns.** An ache in the forearm means the muscles are holding on: shake the arm out, and come back slower or tomorrow. Real pain means stop for the day. The app hears how even it was, but not how tense.",
                symbol: "cross.case"
            ),
        ],
        cheatSheet: CheatSheet(
            [
                "Thirds": "1 3, 2 4, 3 5, and the hand moves on. Both notes at one moment.",
                "Practising thirds": "The lower notes alone, then the upper, with the same fingers.",
                "Octaves": "A loose wrist, the forearm moves. Close the hand on the way.",
                "Repeated notes": "Change fingers: 3 2 1. Brush the key and slide off.",
                "How much": "A few minutes, slow and loose.",
                "Burning or pain": "Stop, and shake the arm out.",
            ]
        )
    )

    public static let arpeggios = Lesson(
        id: "scalePractice.arpeggios",
        title: "Arpeggios and Broken Chords",
        summary: "A chord one note at a time, and why it’s everywhere.",
        audiences: [.sheetMusic, .improvising, .production],
        steps: [
            LessonStep(
                "An **arpeggio** is a chord played one note after another, on and on up the keyboard. In accompaniments it’s everywhere, as it keeps a chord sounding and gives it movement."
            ),
            LessonStep(
                "**Broken chords** stay in one hand position: the chord, then its next inversion, and so on. No crossing yet, so begin here. This is C, then the same chord from E.",
                keyboard: KeyboardIllustration(highlighted: [60, 64, 67, 72], labels: [60: "C", 64: "E", 67: "G", 72: "C"]),
                sound: [60, 64, 67, 64, 67, 72],
                task: .playInOrder([60, 64, 67, 64, 67, 72])
            ),
            LessonStep(
                "**An arpeggio crosses:** right hand **1 2 3**, then the thumb goes on to the next C. That’s a wide step, so don’t reach for it under the hand: let the **arm carry** the hand along.",
                keyboard: KeyboardIllustration(labels: fingers([1, 2, 3, 1, 2, 3, 5], on: cArpeggio)),
                sound: cArpeggio,
                task: .playInOrder(cArpeggio)
            ),
            LessonStep(
                "**The left hand** goes up with **5 4 2 1**, then 4 2 1. When the third is a black key in a major chord, as in D, A and E, it takes the 3rd finger: 5 3 2 1.",
                keyboard: KeyboardIllustration(labels: fingers([5, 4, 2, 1, 4, 2, 1], on: cArpeggio.map { $0 - 24 })),
                sound: cArpeggio.map { $0 - 24 },
                task: .playInOrder(cArpeggio.map { $0 - 24 })
            ),
            LessonStep(
                "**It doesn’t have to be legato** at the crossing. At speed nobody hears a tiny gap there, but everyone hears a bump from a thumb that lands heavily. Keep the thumb light."
            ),
            LessonStep(
                "**When improvising,** arpeggios are the safest notes over a chord: every one belongs to it. Mix them with steps from the scale, so it doesn’t sound like an exercise.",
                keyboard: KeyboardIllustration(highlighted: [60, 64, 67, 72], labels: [60: "C", 64: "E", 67: "G", 72: "C"]),
                sound: [60, 64, 67, 69, 67, 64, 62, 60]
            ),
            LessonStep(
                "**In a DAW,** an **arpeggiator** does this for you: hold a chord, and it plays the notes one by one in time. Knowing the shapes lets you draw or play patterns it doesn’t have, such as two notes up and one down."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: Set(cArpeggio), labels: fingers([1, 2, 3, 1, 2, 3, 5], on: cArpeggio)),
            [
                "Arpeggio": "A chord one note at a time, up through the octaves.",
                "Broken chord": "The same, but one inversion after another, without crossing.",
                "Right hand": "1 2 3 **1** 2 3 5 from a white key.",
                "Left hand": "5 4 2 1 **4** 2 1; **3** for a black third in a major chord.",
                "Crossing": "The arm carries the hand along. Thumb light.",
                "Improvising": "Every note fits the chord. Mix with steps.",
                "In a DAW": "An arpeggiator plays held chords this way.",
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
