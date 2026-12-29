/// Lessons for First Tunes.
public enum FirstTunesLessons {
    public static let all: [Lesson] = [hand, answering, fiveFingers, positions, bothHands]

    private static let right = Hand.right.keys()
    private static let left = Hand.left.keys()
    private static func fingers(_ hand: Hand, _ keys: [Int]? = nil, in position: HandPosition = .c) -> [Int: String] {
        Dictionary(uniqueKeysWithValues: (keys ?? hand.keys(in: position)).map { ($0, "\(hand.finger(on: $0, in: position)!)") })
    }

    public static let hand = Lesson(
        id: "firstTunes.hand",
        title: "Your Hand on the Keys",
        summary: "How to sit, where your fingers go, and what they’re called.",
        steps: [
            LessonStep(
                "Sit facing the **middle of the keyboard**, close enough to reach the keys with your elbows a little in front of you. Forearms about level with the keys, shoulders loose."
            ),
            LessonStep(
                "Let your hand hang by your side for a moment, then lift it onto the keys **without changing its shape**. The fingers stay a little curved, and the wrist level and loose."
            ),
            LessonStep(
                "Fingers have **numbers**: the thumb is **1** and the little finger **5**, in both hands."
            ),
            LessonStep(
                "**Right thumb on middle C**, and one finger on each white key after it: five fingers, five keys. This is called **C position**.",
                keyboard: KeyboardIllustration(highlighted: Set(right), labels: fingers(.right)),
                sound: right
            ),
            LessonStep(
                "Play them one at a time, from the thumb to the little finger: **1 2 3 4 5**. Keep the other fingers resting on their keys.",
                keyboard: KeyboardIllustration(labels: fingers(.right)),
                sound: right,
                task: .playInOrder(right)
            ),
            LessonStep(
                "Now only fingers **3, 2 and 1**, going down: E D C.",
                keyboard: KeyboardIllustration(labels: fingers(.right, Array(right.prefix(3)))),
                sound: [64, 62, 60],
                task: .playInOrder([64, 62, 60])
            ),
            LessonStep(
                "The **left hand** is the mirror image. Its little finger, **5**, goes on the C below middle C, and its thumb on G.",
                keyboard: KeyboardIllustration(labels: fingers(.left)),
                sound: left,
                task: .playInOrder(left)
            ),
            LessonStep(
                "In **First Tunes** the next key lights up, with the finger to use, and the app waits for you. If something starts to ache, stop and shake out your hands: playing shouldn’t hurt."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: Set(right), labels: fingers(.right)),
            [
                "Sitting": "Facing the middle, forearms about level with the keys, shoulders loose.",
                "Hand": "Fingers a little curved, wrist level and loose.",
                "Finger numbers": "**1** is the thumb, **5** the little finger, in both hands.",
                "C position, right hand": "Thumb (**1**) on middle C, then a finger on each white key up to G.",
                "C position, left hand": "Little finger (**5**) on the C below middle C, thumb (**1**) on G.",
            ]
        )
    )

    public static let answering = Lesson(
        id: "firstTunes.answering",
        title: "Listen and Answer",
        summary: "Hear a few notes, play them back, and join the band.",
        audiences: [.improvising],
        steps: [
            LessonStep(
                "You don’t need written notes to make music. **Call and response** is as old as singing together: one plays something short, and another answers."
            ),
            LessonStep(
                "Here are **three notes** to listen for: C, D and E. Going to the right sounds **higher**, going to the left **lower**.",
                keyboard: KeyboardIllustration(highlighted: [60, 62, 64], labels: [60: "C", 62: "D", 64: "E"]),
                sound: [60, 62, 64]
            ),
            LessonStep(
                "Listen, then play it back. It starts on **C** and goes **up a step**.",
                keyboard: KeyboardIllustration(labels: [60: "C", 62: "D", 64: "E"]),
                sound: [60, 62],
                task: .playInOrder([60, 62])
            ),
            LessonStep(
                "This one starts on **E**. Does it go up or down?",
                keyboard: KeyboardIllustration(labels: [60: "C", 62: "D", 64: "E"]),
                sound: [64, 62, 60],
                task: .playInOrder([64, 62, 60])
            ),
            LessonStep(
                "One more, from **C**. This time a key is **skipped**.",
                keyboard: KeyboardIllustration(labels: [60: "C", 62: "D", 64: "E"]),
                sound: [60, 64],
                task: .playInOrder([60, 64])
            ),
            LessonStep(
                "**Answer the Band**, at the top of First Tunes, does this with drums, bass and chords. The band plays a phrase in one bar, and the next bar is yours. If you miss it, it comes again, with the keys lit."
            ),
            LessonStep(
                "The same three notes are enough to **make up your own**: play them in any order over the band, leave gaps, and repeat what you like. That’s improvising."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: [60, 62, 64], labels: [60: "C", 62: "D", 64: "E"]),
            [
                "Call and response": "One plays something short, another answers.",
                "Higher and lower": "To the right is higher, to the left is lower.",
                "Step or skip": "A step goes to the key beside it, a skip leaves one out.",
                "Your turn": "The band’s phrase takes one bar, and the next bar is for your answer.",
                "Your own": "Any order of C, D and E fits. Leave gaps, and repeat what you like.",
            ]
        )
    )

    public static let fiveFingers = Lesson(
        id: "firstTunes.fiveFingers",
        title: "Tunes with All Five Fingers",
        summary: "Repeated notes, skips, and playing along without stopping.",
        steps: [
            LessonStep(
                "With **five notes** under one hand there are many tunes you can play without moving it. What changes is only which finger is next.",
                keyboard: KeyboardIllustration(highlighted: Set(right), labels: fingers(.right)),
                sound: right
            ),
            LessonStep(
                "**The 4th finger** is the least independent one, as it shares tendons with its neighbours. Give it time: play 3 4 5 4 3, slowly and evenly.",
                keyboard: KeyboardIllustration(labels: fingers(.right)),
                sound: [64, 65, 67, 65, 64],
                task: .playInOrder([64, 65, 67, 65, 64])
            ),
            LessonStep(
                "**Repeated notes** use the same finger here. Let the key come all the way up before playing it again.",
                keyboard: KeyboardIllustration(labels: fingers(.right)),
                sound: [64, 64, 65, 67],
                task: .playInOrder([64, 64, 65, 67])
            ),
            LessonStep(
                "**Skips** need no looking down: the finger is already over its key. Play **1 3 5**, C E G. Those three notes are a chord, C major.",
                keyboard: KeyboardIllustration(labels: fingers(.right)),
                sound: [60, 64, 67],
                task: .playInOrder([60, 64, 67])
            ),
            LessonStep(
                "**Look ahead.** While one note sounds, your eyes can already be on the next one. That’s what keeps a tune going."
            ),
            LessonStep(
                "**With the band**, the beat doesn’t wait. If you miss a note, let it go and come back in where you can. Going on is a skill of its own, and the one other players notice. After a round with every note the band gets a little faster, and if it gets hard it slows down again."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: Set(right), labels: fingers(.right)),
            [
                "C position": "Five fingers on C D E F G. The hand stays where it is.",
                "4th finger": "Shares tendons with its neighbours, so give it time.",
                "Repeated notes": "Let the key come up before playing it again.",
                "Skips": "The finger is already there: 1 3 5 is C E G.",
                "Looking ahead": "Eyes on the next note while this one sounds.",
                "With the band": "Missed a note? Let it go and come back in.",
            ]
        )
    )

    private static let g = Hand.right.keys(in: .g), d = Hand.right.keys(in: .d)

    public static let positions = Lesson(
        id: "firstTunes.positions",
        title: "Other Places for Your Hand",
        summary: "The same five fingers on G, D and A, and music in three.",
        audiences: [.improvising],
        steps: [
            LessonStep(
                "So far your thumb was on C. The hand can lie on **any five neighbouring keys**: its shape and the finger numbers stay the same, only the names change.",
                keyboard: KeyboardIllustration(highlighted: Set(right), labels: fingers(.right)),
                sound: right
            ),
            LessonStep(
                "**G position**: the right thumb on the **G above middle C**. G is the white key between the first and second of the **three black keys**. Play all five.",
                keyboard: KeyboardIllustration(highlighted: Set(g), labels: fingers(.right, in: .g)),
                sound: g,
                task: .playInOrder(g)
            ),
            LessonStep(
                "It sounds like C position, only higher, since the distances between the keys are the same. So a tune you know can be played from here with **the same fingers**. Play **3 2 1**: B A G.",
                keyboard: KeyboardIllustration(labels: fingers(.right, in: .g)),
                sound: [71, 69, 67],
                task: .playInOrder([71, 69, 67])
            ),
            LessonStep(
                "**D position** has the thumb on D, between the **two black keys**. Listen to the third note: it’s a half step nearer now, and that makes it **minor**, a darker sound.",
                keyboard: KeyboardIllustration(highlighted: Set(d), labels: fingers(.right, in: .d)),
                sound: d,
                task: .playInOrder(d)
            ),
            LessonStep(
                "**A position** is minor too. Whichever it is, **find the first key before you begin**, let the other fingers fall beside it, and then leave your hand there."
            ),
            LessonStep(
                "Some of these tunes are **waltzes**, with **three beats** in a bar instead of four: **one** two three, **one** two three. The band counts you in with three clicks.",
                rhythm: RhythmIllustration(RhythmPattern(beatsPerBar: 3, bars: [[.quarter, .quarter, .quarter], [.quarter, .quarter, .quarter]])!)
            ),
            LessonStep(
                "To **make up your own**, start and end on the note under your right thumb: it sounds like home. From D or A you get something wistful, from C or G something brighter."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: Set(g), labels: fingers(.right, in: .g)),
            [
                "Position": "Five neighbouring keys, a finger on each. Named after the lowest.",
                "G position": "Right thumb on the G above middle C: G A B C D.",
                "D and A": "D E F G A and A B C D E. The third note is a half step nearer: minor.",
                "Before you begin": "Find the first key, then leave the hand where it is.",
                "Waltz": "Three beats in a bar: **one** two three.",
            ]
        )
    )

    private static let both = fingers(.left).merging(fingers(.right)) { a, _ in a }

    public static let bothHands = Lesson(
        id: "firstTunes.bothHands",
        title: "Both Hands Together",
        summary: "A long note under the tune, and then a chord.",
        audiences: [.improvising],
        steps: [
            LessonStep(
                "Both hands at once sounds like twice the work, but the left hand can start with very little: **one long note in every bar**, held while the right hand plays."
            ),
            LessonStep(
                "Put both hands in **C position**: the left little finger on the C below middle C, the right thumb on middle C.",
                keyboard: KeyboardIllustration(highlighted: Set(left + right), labels: both)
            ),
            LessonStep(
                "Play **both Cs together**: finger 5 on the left and 1 on the right. Let them land at the same moment, like clapping.",
                keyboard: KeyboardIllustration(highlighted: [48, 60], labels: both),
                sound: [48, 60],
                task: .playEach([48, 60])
            ),
            LessonStep(
                "Now **hold the left C** and play C D E with the right hand over it. Only one hand moves at a time.",
                keyboard: KeyboardIllustration(highlighted: [48], labels: both),
                sound: [48, 60, 62, 64],
                task: .playInOrder([48, 60, 62, 64])
            ),
            LessonStep(
                "On paper there are **two staves** joined by a brace: the right hand on the upper one, the left on the lower. Notes **right above each other** are played together. Read from the bottom up: first the left hand’s note, then the right’s."
            ),
            LessonStep(
                "The long note is usually the **root**, the note the bar’s chord is named after. When it isn’t under your hand, another note of the chord does as well. Here is G, under the thumb.",
                keyboard: KeyboardIllustration(highlighted: [55], labels: both),
                sound: [55],
                task: .play([55])
            ),
            LessonStep(
                "Next come **chords**: two or three notes held together. Play **C, E and G** with fingers 5, 3 and 1. In the tunes the left hand never moves, so some chords are only two notes: the ones that lie under it.",
                keyboard: KeyboardIllustration(highlighted: [48, 52, 55], labels: fingers(.left)),
                sound: [48, 52, 55],
                task: .playEach([48, 52, 55])
            ),
            LessonStep(
                "**If it falls apart**, play each hand by itself again, and then both, much slower. Your hands aren’t failing: they’re learning to do two things as one."
            ),
            LessonStep(
                "It’s also a way to **make things up**: hold C with the left hand, wander over the white keys with the right, then change the left hand to G and hear the same notes turn into something else."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: Set(left + right), labels: both),
            [
                "Long notes": "The left hand holds one note through the bar while the right hand plays.",
                "Two staves": "Right hand above, left hand below. What’s right above each other is played together.",
                "Root": "The note a chord is named after. It’s the first choice for the left hand.",
                "Chords": "C E G is 5 3 1 in the left hand. Others can be just two notes.",
                "If it falls apart": "One hand, the other hand, then both, slower.",
            ]
        )
    )
}
