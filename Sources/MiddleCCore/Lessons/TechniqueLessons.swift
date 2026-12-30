/// Lessons about what the app can't hear: how you sit, how your hands feel, how you practise, and what makes notes into music.
/// They have no practice of their own, so each says what to look, feel or listen for instead.
public enum TechniqueLessons {
    /// Not a practice mode's stats prefix, as nothing is recorded; the id of the page.
    public static let mode = "technique"

    public static let all: [Lesson] = [sitting, looseHands, choosingFingers, practising, interpreting, styles, fromMemory]

    private static func fingers(_ numbers: [Int], on keys: [Int]) -> [Int: String] {
        Dictionary(uniqueKeysWithValues: zip(keys, numbers.map(String.init)))
    }

    public static let sitting = Lesson(
        id: "technique.sitting",
        title: "Sitting at the Piano",
        summary: "Height, distance and the shape of your hand.",
        offersPractice: false,
        steps: [
            LessonStep(
                "The app hears which keys go down, but it **can’t see you**. So this lesson gives you things to check yourself. A mirror, or a phone filming from the side, helps a lot.",
                symbol: "video"
            ),
            LessonStep(
                "**Height:** with your fingers on the keys, your forearms are about level with them. If your wrists hang below the keys, sit higher; if your shoulders creep up, sit lower. An ordinary chair is often too low: a firm cushion will do.",
                symbol: "chair"
            ),
            LessonStep(
                "**Distance:** sit on the front half of the seat, feet flat on the floor, elbows a little in front of your body. You should be able to reach both ends of the keyboard by leaning, without getting up.",
                symbol: "figure.seated.side.right"
            ),
            LessonStep(
                "**Hands:** let an arm hang by your side and look at your hand. The fingers curve by themselves. Lift it onto the keys without changing that shape: you play on the fingertips, and the thumb on its side.",
                symbol: "hand.raised.fingers.spread"
            ),
            LessonStep(
                "Try it: rest your **right hand on C to G**, one finger to a key, and play them slowly. Shoulders down, wrist level. Does the shape stay when the little finger plays?",
                keyboard: KeyboardIllustration(labels: fingers([1, 2, 3, 4, 5], on: [60, 62, 64, 65, 67])),
                sound: [60, 62, 64, 65, 67],
                task: .playInOrder([60, 62, 64, 65, 67])
            ),
            LessonStep(
                "**Where on the key?** Near the front edge for white keys. When a black key comes up, the whole hand moves a little further in, so the fingers don’t have to stretch or curl.",
                keyboard: KeyboardIllustration(labels: fingers([1, 2, 3, 4, 5], on: [62, 64, 66, 67, 69])),
                sound: [62, 64, 66, 67, 69],
                task: .playInOrder([62, 64, 66, 67, 69])
            ),
            LessonStep(
                "**A small keyboard on a desk** is usually too high. Lower the desk or raise the chair until your forearms are level again, and put the keyboard in front of you, not to one side of the screen.",
                symbol: "pianokeys"
            ),
        ],
        cheatSheet: CheatSheet([
            "Height": "Forearms about **level with the keys**.",
            "Distance": "Front half of the seat, elbows a little in front of the body, feet flat.",
            "Shoulders": "Down. If they creep up, you sit too low or are holding your breath.",
            "Hand": "The curve it has when your arm **hangs loose**. Fingertips, and the thumb on its side.",
            "On the keys": "Near the edge; further in when there are black keys.",
            "Check": "Film yourself from the side for a minute.",
        ])
    )

    public static let looseHands = Lesson(
        id: "technique.looseHands",
        title: "Loose Hands",
        summary: "Find tension, let it go, and know when to stop.",
        offersPractice: false,
        steps: [
            LessonStep(
                "A key takes very little to press, and **nothing more** once it’s down. Any squeezing after that only makes the next note harder.",
                symbol: "hand.point.down"
            ),
            LessonStep(
                "**Drop and rest.** Lift your forearm a little and let it fall onto **C** with your 3rd finger. Hold the key, and let go of everything else: your wrist should be able to move gently up and down while the note sounds.",
                keyboard: KeyboardIllustration(labels: [60: "3"]),
                sound: [60],
                task: .play([60])
            ),
            LessonStep(
                "**Two notes, one movement.** Sink into the first, float up out of the second. The wrist does it, not the fingers.",
                keyboard: KeyboardIllustration(labels: [64: "3", 62: "2"]),
                sound: [64, 62],
                task: .playInOrder([64, 62])
            ),
            LessonStep(
                "**The usual places it hides:** raised shoulders, a stiff thumb, a little finger sticking up, a tight jaw, holding your breath. Pick one and look for it each time you reach the end of a line.",
                symbol: "wind"
            ),
            LessonStep(
                "**Wide chords and octaves** are held for a moment, not all the time. Let the hand close again on the way to the next one.",
                keyboard: KeyboardIllustration(labels: [60: "1", 72: "5"]),
                sound: [60, 72],
                task: .playEach([60, 72])
            ),
            LessonStep(
                "**Fast isn’t tense.** If a passage only works when you grip, it’s too fast for now. Find the speed where it’s easy, and go up from there.",
                symbol: "tortoise"
            ),
            LessonStep(
                "**Pain is a stop sign.** Tired is normal; pain, tingling or numbness isn’t. Stop, rest, and don’t play through it. If it comes back, see a doctor or physiotherapist, and have a teacher look at how you play.",
                symbol: "cross.case"
            ),
        ],
        cheatSheet: CheatSheet([
            "Down is enough": "Press, then let go of all effort but holding the key.",
            "Test": "While a note is held, can your **wrist move freely**?",
            "Look for it in": "Shoulders, thumb, little finger, jaw, breath.",
            "Octaves": "Open for the chord, **close** on the way.",
            "Speed": "Only as fast as it stays easy.",
            "Breaks": "A few minutes at least every half hour.",
            "Pain": "**Stop.** If it comes back, see a doctor.",
        ])
    )

    public static let choosingFingers = Lesson(
        id: "technique.fingers",
        title: "Choosing Your Fingers",
        summary: "Which finger to use when nobody tells you.",
        offersPractice: false,
        audiences: [.sheetMusic],
        steps: [
            LessonStep(
                "The app can’t tell **which finger** played a key. But fingers decide how a passage feels, so it pays to choose them once and then use the same ones every time.",
                symbol: "hand.raised.fingers.spread"
            ),
            LessonStep(
                "**First, look at the span.** Five neighbouring white keys need no moving at all: a finger each. Find where the line goes beyond five, and only move there.",
                keyboard: KeyboardIllustration(labels: fingers([1, 2, 3, 4, 5], on: [60, 62, 64, 65, 67])),
                sound: [60, 64, 62, 65, 64, 67],
                task: .playInOrder([60, 64, 62, 65, 64, 67])
            ),
            LessonStep(
                "**Running on upwards:** the right thumb passes under after 3 or 4. Choose the place so the thumb lands on a **white key**, ideally straight after a black one.",
                keyboard: KeyboardIllustration(labels: fingers([1, 2, 3, 1, 2, 3], on: [62, 64, 66, 67, 69, 71])),
                sound: [62, 64, 66, 67, 69, 71],
                task: .playInOrder([62, 64, 66, 67, 69, 71])
            ),
            LessonStep(
                "**Black keys** suit the long fingers, 2, 3 and 4. The thumb and little finger are short: in a run, keep them for white keys. In chords and wide leaps they can go anywhere.",
                keyboard: KeyboardIllustration(highlighted: [66, 68, 70], labels: [66: "2", 68: "3", 70: "4"]),
                sound: [66, 68, 70],
                task: .playInOrder([66, 68, 70])
            ),
            LessonStep(
                "**Triads:** in root position, 1 3 5 in either hand. In the first inversion the right hand usually takes 1 2 5, as the wide gap is on top.",
                keyboard: KeyboardIllustration(labels: [64: "1", 67: "2", 72: "5"]),
                sound: [64, 67, 72],
                task: .playEach([64, 67, 72])
            ),
            LessonStep(
                "**Think backwards.** Look at where the hand has to *be* next, and work out from there which finger must play the note before. Trouble usually starts a few notes before the place where you stumble.",
                symbol: "arrow.left.and.right"
            ),
            LessonStep(
                "**Write it down**, just the numbers that aren’t obvious: where the thumb goes, and the first note after a leap. Printed fingerings are suggestions for an average hand. Change them if yours is different. The same goes for the ones the app suggests with **Fingers** on the Songs page.",
                symbol: "pencil"
            ),
        ],
        cheatSheet: CheatSheet([
            "Five keys": "A finger each, and no moving.",
            "Thumb under": "After **3 or 4**, onto a white key.",
            "Black keys": "**2, 3, 4**. In runs, 1 and 5 stay on white keys.",
            "Triads": "Root position **1 3 5**; first inversion, right hand **1 2 5**.",
            "Plan": "Start from where the hand must be next, and work back.",
            "Write": "The thumb crossings, and the note after a leap.",
            "Then": "The **same fingers every time**, even slowly.",
        ])
    )

    public static let practising = Lesson(
        id: "technique.practising",
        title: "How to Practise a Piece",
        summary: "Small parts, slowly, and what to do with a mistake.",
        offersPractice: false,
        steps: [
            LessonStep(
                "Playing a piece from start to end, again and again, mostly practises the beginning. **Practising** is finding what doesn’t work yet and working on just that.",
                symbol: "repeat"
            ),
            LessonStep(
                "**1. Look first.** Key, time signature, the hardest bars, and what repeats. Often a page has only half a page of new music on it.",
                symbol: "eye"
            ),
            LessonStep(
                "**2. Take two or four bars,** one hand, then the other, then both. Always play on to the **first note of the next bar**, so the parts join up later.",
                symbol: "scissors"
            ),
            LessonStep(
                "**3. Slow enough to be right.** Your hands learn whatever they do, mistakes included. A good speed is one where you know the next note before you need it.",
                symbol: "tortoise"
            ),
            LessonStep(
                "**4. A mistake is a place, not a failure.** Stop, and find the exact two notes it’s between. Play only those until they’re easy, then with one bar before and one after.",
                symbol: "ruler"
            ),
            LessonStep(
                "**5. Speed comes last.** Go up a few beats per minute at a time. If it falls apart, go back to where it was easy. Three good times in a row is a fair test.",
                symbol: "metronome"
            ),
            LessonStep(
                "**Little and often:** fifteen minutes a day teaches more than two hours on Sunday, as much of the learning settles between sessions. Mix things too: a new piece, an old one, something technical.",
                symbol: "calendar"
            ),
            LessonStep(
                "**In this app:** on the Songs page, click a bar and ⇧-click another to practise only those, choose a hand, and turn on Loop. At your own pace it waits for you; turn on In Time when the notes are there.",
                symbol: "music.pages"
            ),
        ],
        cheatSheet: CheatSheet([
            "Look": "Key, time, hard bars, what repeats.",
            "Small parts": "Two to four bars, **and the first note after**.",
            "Hands": "Each alone, then together.",
            "Slowly": "Slow enough to be right the first time.",
            "Mistakes": "Find the **two notes** it’s between and practise those.",
            "Speed": "Last, a few BPM at a time, after three good times in a row.",
            "Time": "A little every day.",
        ])
    )

    public static let interpreting = Lesson(
        id: "technique.interpreting",
        title: "From Notes to Music",
        summary: "Phrases, balance between the hands, and time that breathes.",
        offersPractice: false,
        steps: [
            LessonStep(
                "The right keys at the right time can still sound like typing. What’s left is **yours to decide**, and nobody can mark it right or wrong. These are the questions to ask.",
                symbol: "theatermasks"
            ),
            LessonStep(
                "**Where are the sentences?** Sing the melody and notice where you breathe. Those are the ends of the phrases. Let the hand lift there, as your breath does.",
                symbol: "lungs"
            ),
            LessonStep(
                "**Where is it going?** Most phrases lean towards one note, often a high or long one. Grow towards it and relax after. Here it’s the **A**: play it, and listen to whether the line arrives there.",
                keyboard: KeyboardIllustration(highlighted: [69], labels: [69: "A"]),
                sound: [60, 64, 67, 69, 67, 65, 64],
                task: .playInOrder([60, 64, 67, 69, 67, 65, 64])
            ),
            LessonStep(
                "**Who’s singing?** Usually one line carries the tune and the rest keeps it company. Play the accompaniment much softer than feels natural: a melody that seems a little too loud to you is often just right to a listener.",
                symbol: "person.wave.2"
            ),
            LessonStep(
                "**Repeats want a reason.** When the same bars come again, decide what’s different: softer, warmer, more certain. Doing nothing is a choice too, as long as you chose it.",
                symbol: "repeat"
            ),
            LessonStep(
                "**Time can breathe.** Stretching a little before a high point or at the end of a phrase and then moving on again is called **rubato**. Learn it strictly in time first, so the beat is still felt underneath.",
                symbol: "timer"
            ),
            LessonStep(
                "**Listen as someone else.** While playing, you hear what you meant. Record a minute on your phone, wait a while, and listen for just one thing: the melody, the pulse, or the ends of phrases.",
                symbol: "ear"
            ),
        ],
        cheatSheet: CheatSheet([
            "Phrases": "Sing it: where you **breathe**, the hand lifts.",
            "Direction": "Find the note each phrase leans to. Grow to it, relax after.",
            "Balance": "Melody out, the rest **softer than feels natural**.",
            "Repeats": "Decide what’s different the second time.",
            "Rubato": "Stretch, then move on. Learn it in time first.",
            "Recording": "Listen back later, for one thing at a time.",
        ])
    )

    public static let styles = Lesson(
        id: "technique.styles",
        title: "Playing in a Style",
        summary: "What to do differently with Baroque, Classical and Romantic music.",
        offersPractice: false,
        audiences: [.sheetMusic],
        steps: [
            LessonStep(
                "The same signs didn’t always mean the same thing, and the instruments have changed. Knowing **when** a piece was written answers many questions the page leaves open. These are habits to start from, not laws.",
                symbol: "books.vertical"
            ),
            LessonStep(
                "**Baroque** (about 1600–1750): written mostly for harpsichord, clavichord or organ. A harpsichord can’t get louder by touch, so interest comes from **clear, separate lines**, steady time and ornaments. Use little pedal, and give each voice its own shape.",
                symbol: "building.columns"
            ),
            LessonStep(
                "**Classical** (about 1750–1820): balanced phrases, often four bars asking and four answering. A light touch, clear differences between loud and soft, accompaniment well under the tune. Pedal for colour, changed often.",
                symbol: "scale.3d"
            ),
            LessonStep(
                "**Romantic** (roughly the 1800s): long singing lines, rich harmony, the pedal as part of the sound. Here rubato belongs, and the melody can float over a steadier left hand.",
                symbol: "wind"
            ),
            LessonStep(
                "**Around 1900 and after,** it depends on the composer. Some want washes of sound with the pedal held through several harmonies, some want it dry and exact. Read the words in the score: they’re often very precise.",
                symbol: "quote.opening"
            ),
            LessonStep(
                "**Ragtime and jazz** come from dancing. The pulse stays steady, and the life is in what pushes against it. Ragtime is usually played with straight eighths, and not too fast; much jazz swings them.",
                symbol: "metronome"
            ),
            LessonStep(
                "**Before you decide,** listen to two or three recordings of the same piece. Not to copy one, but to hear how much can differ and still work.",
                symbol: "ear"
            ),
        ],
        cheatSheet: CheatSheet([
            "Baroque": "Clear lines, steady time, little pedal.",
            "Classical": "Balanced phrases, light touch, soft accompaniment.",
            "Romantic": "Singing melody, rubato, pedal as colour.",
            "After 1900": "Read the composer’s words.",
            "Ragtime, jazz": "Steady pulse; the rhythm pushes against it.",
            "Recordings": "Compare **two or three**, then choose for yourself.",
        ])
    )

    public static let fromMemory = Lesson(
        id: "technique.memory",
        title: "Playing from Memory, and for Others",
        summary: "Knowing a piece in more than one way, and staying calm.",
        offersPractice: false,
        steps: [
            LessonStep(
                "Fingers remember by themselves after enough repeats, but only as a chain: break one link and it’s gone. A secure memory knows the piece in **several ways at once**.",
                symbol: "brain.head.profile"
            ),
            LessonStep(
                "**Know what it’s made of.** “C chord, then G in the left hand, the tune climbs a scale” is far less to remember than thirty notes. This is where knowing chords and keys pays off.",
                keyboard: KeyboardIllustration(highlighted: [48, 52, 55], labels: [48: "C", 52: "E", 55: "G"]),
                sound: [48, 52, 55]
            ),
            LessonStep(
                "**Places to start from.** Choose a few bars, every eight or so, and practise starting from each without the ones before. If you ever get lost, jump to the next one.",
                symbol: "list.number"
            ),
            LessonStep(
                "**Test it away from the piano.** Close your eyes and play it in your head. Where it goes foggy is the place to look at next. Do the same with the left hand alone: it’s usually the weaker memory.",
                symbol: "moon.zzz"
            ),
            LessonStep(
                "**Playing for others is a skill of its own,** so practise that too: for a phone that’s recording, then one friend, then more. Once through, without stopping, whatever happens.",
                symbol: "person.wave.2"
            ),
            LessonStep(
                "**Before you start,** breathe out, hear the first bar in your head at the right speed, and only then play. If you slip, keep the pulse and carry on: listeners notice a stop far more than a wrong note.",
                symbol: "lungs"
            ),
            LessonStep(
                "**Nerves are normal,** and they don’t mean you’re unprepared. It helps to choose something you find easy, and to play it through a few times on the day, slowly.",
                symbol: "figure.mind.and.body"
            ),
        ],
        cheatSheet: CheatSheet([
            "More than fingers": "Know the chords, the shape and the sound too.",
            "Starting places": "Every eight bars or so, each from cold.",
            "Test": "In your head, and the **left hand alone**.",
            "Run-throughs": "Once, without stopping. For a phone, a friend, then more.",
            "Beginning": "Breathe out, hear the first bar, then play.",
            "A slip": "Keep the **pulse** and carry on.",
        ])
    )
}
