/// Lessons for Loud and Soft. The keys can be played on anything; how hard is for the ear, and for Practice.
public enum DynamicsLessons {
    public static let all: [Lesson] = [softLoud, shaping, balance]

    private static let hand = [60, 62, 64, 65, 67]
    private static let sung = ScoreIllustration(right: "G4 F4 E4 D4 | C4=", left: "C3+G3- C3+G3- | C3+G3=", bpm: 80)
    private static let names = KeyboardIllustration(labels: [60: "C", 62: "D", 64: "E", 65: "F", 67: "G"])

    public static let softLoud = Lesson(
        id: "dynamics.softLoud",
        title: "Loud and Soft",
        summary: "Two letters on the page, and one thing your hand does.",
        audiences: [.sheetMusic, .production],
        steps: [
            LessonStep(
                "The piano’s full name was once **pianoforte**, Italian for soft-loud. On a harpsichord every note is about equally loud. On a piano the **touch** decides, and that’s still what makes it sound alive."
            ),
            LessonStep(
                "In written music, **p** (piano) means **soft** and **f** (forte) means **loud**. An **m** in front makes it moderate: **mp** is fairly soft, **mf** fairly loud. Twice the letter is more: **pp**, **ff**. The sign counts until the next one."
            ),
            LessonStep(
                "What the piano hears is only **how fast the key goes down**. For a soft note, let it **sink slowly**, all the way to the bottom. Stay close to the key: a finger that falls from high up is fast. Play five notes as softly as they’ll sound.",
                keyboard: names,
                sound: hand,
                task: .playInOrder(hand)
            ),
            LessonStep(
                "For a **strong** note, don’t hit harder with the finger. Let the **weight of the arm** go into the key, with a loose wrist. Now play the same five, full and round.",
                keyboard: names,
                sound: hand,
                task: .playInOrder(hand)
            ),
            LessonStep(
                "An **echo** is the quickest way to feel the difference: three strong notes, and the same three far away. Play them.",
                keyboard: names,
                sound: [64, 62, 60, 64, 62, 60],
                task: .playInOrder([64, 62, 60, 64, 62, 60])
            ),
            LessonStep(
                "**Soft isn’t slow**, and loud isn’t fast. When it gets loud, hands like to run away; when it gets soft, they like to drag. Keep the beat, whatever the strength."
            ),
            LessonStep(
                "**In MIDI** it’s a number, the **velocity**, from **1 to 127**, stored with every note. DAWs show it as bars or colours in the piano roll. A part where every note has the same number sounds like a machine: small differences bring it to life."
            ),
            LessonStep(
                "Practice needs a keyboard that senses touch. The Mac’s own keys are always equally strong."
            ),
        ],
        cheatSheet: CheatSheet(
            [
                "p": "Piano: soft. **pp** is very soft, **mp** fairly soft.",
                "f": "Forte: loud. **ff** is very loud, **mf** fairly loud.",
                "Soft": "Let the key sink slowly, all the way. Stay close to it.",
                "Strong": "The weight of the arm, with a loose wrist.",
                "Tempo": "Stays the same, whatever the strength.",
                "Velocity": "The same thing in MIDI: 1 to 127 for every note.",
            ]
        )
    )

    public static let shaping = Lesson(
        id: "dynamics.shaping",
        title: "Shaping a Line",
        summary: "Louder, softer, and notes that stand out.",
        audiences: [.sheetMusic, .improvising, .production],
        steps: [
            LessonStep(
                "Nobody speaks with every word equally loud. A melody is the same: it **goes somewhere** and comes back. That’s its shape, and you decide it."
            ),
            LessonStep(
                "Getting louder is a **crescendo**, getting softer a **diminuendo**. On the page they’re long, thin wedges under the staff: one that **opens** means louder, one that **closes** means softer."
            ),
            LessonStep(
                "The trick of a crescendo is to **start softly**. If the first note is loud already, there’s nowhere to go. Climb these five, a little stronger each time.",
                keyboard: names,
                sound: hand,
                task: .playInOrder(hand)
            ),
            LessonStep(
                "Coming down is harder: the hand likes to let go too early. **Save some** for the last notes, and let the very last be the softest.",
                keyboard: names,
                sound: hand.reversed(),
                task: .playInOrder(hand.reversed())
            ),
            LessonStep(
                "Now a whole **arch**, up and down again. When nothing is written, this is a good first guess: melodies often get a little stronger as they rise.",
                keyboard: names,
                sound: [60, 64, 67, 64, 60],
                task: .playInOrder([60, 64, 67, 64, 60])
            ),
            LessonStep(
                "An **accent** is a small wedge at one single note: make that one stand out. It’s easier to play **the others lighter** than to hit the marked one. Lean on every C.",
                keyboard: KeyboardIllustration(highlighted: [60], labels: names.labels),
                sound: [60, 62, 64, 60, 62, 64],
                task: .playInOrder([60, 62, 64, 60, 62, 64])
            ),
            LessonStep(
                "**When you improvise**, shape does more than many notes. Play the same three notes twice, softly and then strongly: already you’ve said two different things."
            ),
            LessonStep(
                "**When you produce**, draw the velocities as a line that rises and falls with the phrase, and lift the notes on the beats you want people to feel."
            ),
        ],
        cheatSheet: CheatSheet(
            [
                "Crescendo": "Louder little by little: a wedge that opens. Start softly.",
                "Diminuendo": "Softer little by little: a wedge that closes. Save some for the end.",
                "Arch": "Up to the middle and down again. A good first guess.",
                "Accent": "One note stands out. Play the others lighter.",
                "Improvising": "The same notes, softly and then strongly, say two things.",
                "Producing": "Let the velocities rise and fall with the phrase.",
            ]
        )
    )

    public static let balance = Lesson(
        id: "dynamics.balance",
        title: "Melody and Accompaniment",
        summary: "Two hands, or one, at two strengths at once.",
        audiences: [.sheetMusic, .improvising, .production],
        steps: [
            LessonStep(
                "Most piano music is a **singer and a band** in one: a melody, and what goes with it. If everything is equally strong, nobody hears the singer. Bringing one out over the other is called **balance**, or **voicing**."
            ),
            LessonStep(
                "The melody is often in the right hand, over chords in the left. Low strings ring longer and fuller, so hands that press alike already give the left one too much. Listen, and follow the upper line.",
                score: sung
            ),
            LessonStep(
                "The trick is **not to press harder** with the melody, but to let the **accompaniment go back**. Try it without the piano’s help first: tap on your knees, the right hand firmly, the left as if somebody were asleep. It feels odd to begin with, for everyone."
            ),
            LessonStep(
                "Now play both hands’ first notes together: a full G on top, with the two below hardly there. Do it again until you hear the G first.",
                score: ScoreIllustration(right: "G4=", left: "C3+G3=", bpm: 80),
                task: .playEach([48, 55, 67])
            ),
            LessonStep(
                "And the whole phrase. Keep the left hand’s fingers **close to the keys**: small movements are quiet ones.",
                score: sung,
                task: sung.task
            ),
            LessonStep(
                "Sometimes the **left hand sings**, and the right one goes with it. On the page, look for the line that moves like a tune: long notes among short ones, or stems of its own.",
                score: ScoreIllustration(right: "r E4+G4 r E4+G4 | r E4+G4 r E4+G4", left: "C3- E3- | G3- C3-", bpm: 88)
            ),
            LessonStep(
                "The finest version is **within one hand**. In a chord the top note is usually the melody. Lean the hand a little towards the little finger, and let the weight rest there while the others only go along.",
                keyboard: KeyboardIllustration(highlighted: [67], labels: [60: "C", 64: "E", 67: "G"]),
                sound: [60, 64, 67],
                task: .playEach([60, 64, 67])
            ),
            LessonStep(
                "**When you improvise** with both hands, the same goes: chords quieter than the solo, or it sounds crowded. **When you produce**, it’s the velocities again: lower those of the chords, or of all but a chord’s top note, before reaching for the volume."
            ),
        ],
        cheatSheet: CheatSheet(
            [
                "Balance": "The melody in front, the accompaniment behind it.",
                "How": "Play the accompaniment lighter, instead of the melody harder.",
                "Left hand": "Low notes ring fuller, so it needs less than you think.",
                "Quiet fingers": "Close to the keys, with small movements.",
                "In a chord": "The top note is usually the melody: lean towards the little finger.",
                "Producing": "Lower the velocities of the chords, or of all but their top note.",
            ]
        )
    )
}
