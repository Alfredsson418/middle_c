/// Lessons for Legato and Pedal.
public enum ConnectionLessons {
    public static let all: [Lesson] = [joining, pedal, changing]

    private static let hand = [60, 62, 64, 65, 67]
    private static let names = KeyboardIllustration(labels: [60: "C", 62: "D", 64: "E", 65: "F", 67: "G"])

    public static let joining = Lesson(
        id: "connection.joining",
        title: "Legato and Staccato",
        summary: "What happens between two notes, and how it’s written.",
        audiences: [.sheetMusic, .production],
        steps: [
            LessonStep(
                "A note has two moments: when its key goes **down**, and when it comes **up**. The second one decides whether a tune sings or skips. How you join notes is called **articulation**."
            ),
            LessonStep(
                "**Legato** is Italian for tied together. Hold each key until the **next one is down**, and let go right then. It feels like walking: one foot stays on the ground until the other has landed. Play these five that way.",
                keyboard: names,
                sound: hand,
                task: .playInOrder(hand)
            ),
            LessonStep(
                "On the page, a curved line over the notes, a **slur**, means legato: everything under it is joined. A curve between two notes of the **same** pitch is something else, a **tie**: one long note, played once."
            ),
            LessonStep(
                "**Staccato** means detached. A **dot above or below** the note makes it short. Touch the key and let it spring back at once, from a loose wrist. (A dot **beside** a note is another thing: it makes it longer.)",
                keyboard: names,
                sound: hand,
                task: .playInOrder(hand)
            ),
            LessonStep(
                "**Short isn’t early.** The next note still comes on its own beat. What’s cut from the note becomes silence. It isn’t louder either, though the hand would like it to be."
            ),
            LessonStep(
                "A slur over **two notes** is a small sigh: lean into the first, join the second to it, and **lift** out of that one softly. Play E D, F E, G F, with a breath after every pair.",
                keyboard: names,
                sound: [64, 62, 65, 64, 67, 65],
                task: .playInOrder([64, 62, 65, 64, 67, 65])
            ),
            LessonStep(
                "**In a piano roll** it’s the length of the bars. Bars that reach the next one, or a little over it, are legato; short ones are staccato. Many instruments glide from note to note, or leave out the attack, only when the notes overlap."
            ),
        ],
        cheatSheet: CheatSheet(
            [
                "Legato": "Joined: a key comes up just as the next goes down.",
                "Slur": "A curve over different notes: play them legato.",
                "Tie": "A curve between two notes of the same pitch: one long note.",
                "Staccato": "A dot above or below: short, but still on its beat.",
                "Slur of two": "Lean into the first, lift softly out of the second.",
                "Piano roll": "Overlapping bars are legato, short ones staccato.",
            ]
        )
    )

    public static let pedal = Lesson(
        id: "connection.pedal",
        title: "The Sustain Pedal",
        summary: "What it does to the strings, and when to leave it alone.",
        audiences: [.sheetMusic, .improvising, .production],
        steps: [
            LessonStep(
                "The **right pedal** is the one you’ll use most. In a piano, a **damper** rests on every string and silences it when its key comes up. The pedal lifts all the dampers at once: whatever you play **goes on ringing**, and the other strings ring along a little."
            ),
            LessonStep(
                "Keep your **heel on the floor** and rest the ball of the foot on the pedal. Only the ankle moves. Press it all the way, without a thump, and let it up again. (Without a pedal, hold **⇧** on the Mac’s keyboard.)",
                task: .pressPedal
            ),
            LessonStep(
                "Try it: press the pedal, play these four one after another, and **let go of every key**. They pile up into a chord that your hand could hardly hold.",
                keyboard: KeyboardIllustration(highlighted: [60, 64, 67, 72], labels: [60: "C", 64: "E", 67: "G", 72: "C"]),
                sound: [60, 64, 67, 72],
                task: .playInOrder([60, 64, 67, 72])
            ),
            LessonStep(
                "Now hold the pedal and play **neighbours**. They pile up too, and turn to mud. So the rule of thumb: the pedal may hold notes of **one chord**. When the harmony changes, the pedal has to change with it.",
                keyboard: names,
                sound: hand,
                task: .playInOrder(hand)
            ),
            LessonStep(
                "In written music, ***Ped.*** under the staff, or a **line with a hook** at its end, says where it goes down and up. A **notch** in the line is a quick change. Often nothing is written, and it’s left to you."
            ),
            LessonStep(
                "**First without.** Learn a piece with no pedal at all, so your fingers do the joining they can. Then add the pedal for warmth, and for what hands can’t reach. It can’t hide a gap that’s in the rhythm."
            ),
            LessonStep(
                "The **left** pedal makes the sound softer and a little veiled. The **middle** one differs from piano to piano: it may hold only the notes that are down when you press it, or be a very quiet practice pedal."
            ),
            LessonStep(
                "**In MIDI** the pedal is **controller 64**: 0 is up and 127 down. DAWs record it as automation beside the notes. If a part sounds blurred for no reason, look there: a pedal that was never let up is a common cause."
            ),
        ],
        cheatSheet: CheatSheet(
            [
                "Right pedal": "Lifts the dampers: everything rings on until it comes up.",
                "Foot": "Heel on the floor, ball of the foot on the pedal.",
                "One harmony": "Hold the notes of one chord, and change when it changes.",
                "On the page": "Ped., or a line with hooks. A notch is a quick change.",
                "Practising": "Without it first, so the fingers do their share.",
                "MIDI": "Controller 64, from 0 (up) to 127 (down).",
            ]
        )
    )

    public static let changing = Lesson(
        id: "connection.changing",
        title: "Changing the Pedal",
        summary: "Up with the new chord, down just after it.",
        audiences: [.sheetMusic, .improvising],
        steps: [
            LessonStep(
                "Hand and foot want to go down together. But a pedal pressed **with** the chord often catches a bit of the old one. The clean way is to press it **just after**. That’s called **legato pedalling**."
            ),
            LessonStep(
                "The order is: **play** the chord, foot **down** while you hold it, hand free to move. At the next chord, the foot comes **up as the keys go down**, and then down again. The foot does the opposite of the hand."
            ),
            LessonStep(
                "Say it out loud, slowly: “**play – down**, **play – down**”. At every “play” the foot comes up, and at every “down” it catches. Try it on one note, four times.",
                keyboard: KeyboardIllustration(highlighted: [60], labels: [60: "C"]),
                sound: [60, 60, 60, 60],
                task: .playInOrder([60, 60, 60, 60])
            ),
            LessonStep(
                "Two things can go wrong. Lift **before** the new chord, and there’s a hole. Lift **long after**, and the chords blur. Listen for the moment when the old sound has gone and the new one is alone."
            ),
            LessonStep(
                "The pedal also lets one hand be in **two places**. Play a low bass note, catch it with the pedal, and move up to its chord while the bass goes on sounding. Try: the low C, then the chord above.",
                keyboard: KeyboardIllustration(highlighted: [48, 60, 64, 67], labels: [48: "C", 60: "C", 64: "E", 67: "G"]),
                sound: [48, 60, 64, 67],
                task: .playInOrder([48, 60, 64, 67])
            ),
            LessonStep(
                "**Your ear decides**, not a rule. A big room and low notes need more changes, a dry room and high notes fewer. Some music likes a little haze, and some hardly any pedal at all."
            ),
            LessonStep(
                "In Practice, a line under the bars shows when your foot was down, so you can see a hole or a blur as well as hear it."
            ),
        ],
        cheatSheet: CheatSheet(
            [
                "Order": "Play, then foot down. Up with the next chord, and down again.",
                "Say it": "“Play – down, play – down”, slowly.",
                "A hole": "The foot came up before the new chord.",
                "A blur": "The foot came up too late, or caught the old chord again.",
                "Bass, then chord": "Catch the low note, and the hand is free to jump.",
                "How often": "At each new harmony. More for low notes and in big rooms.",
            ]
        )
    )
}
