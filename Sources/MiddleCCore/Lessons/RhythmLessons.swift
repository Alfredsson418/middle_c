/// Lessons for Rhythm Reading, in order. Try-it steps are played with the click, on any key.
public enum RhythmLessons {
    public static let all: [Lesson] = [beatsAndNotes, bars, eighths, offBeats, swing, sixteenths, grid, swingAmount, triplets, compound]

    private static func rhythm(_ bars: [RhythmFigure]..., per beatsPerBar: Int = 4,
                               labels: RhythmIllustration.Labels = .counting, bpm: Int = 70, feel: RhythmFeel = .straight) -> RhythmIllustration {
        RhythmIllustration(RhythmPattern(beatsPerBar: beatsPerBar, bars: bars, feel: feel)!, labels: labels, bpm: bpm)
    }

    private static func play(_ text: String, _ rhythm: RhythmIllustration) -> LessonStep {
        LessonStep(text, rhythm: rhythm, task: .playRhythm)
    }

    public static let triplets = Lesson(
        id: "rhythm.triplets",
        title: "Triplets",
        summary: "Three even notes where there are usually two.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "A beat usually splits in two. In a **triplet** it splits in **three** even parts. The notes look like eighths, with a small **3** above them.",
                rhythm: rhythm([.quarter, .eighthTriplet, .quarter, .eighthTriplet], bpm: 66)
            ),
            play(
                "Say **1-trip-let**, all three the same length, and land on the next click. Play it.",
                rhythm([.quarter, .eighthTriplet, .quarter, .quarter], bpm: 60)
            ),
            play(
                "Now two, then three. The beat stays where it is; only what’s inside it changes.",
                rhythm([.quarter, .eighths, .quarter, .eighthTriplet], [.eighths, .eighthTriplet, .half], bpm: 60)
            ),
            play(
                "A quarter and an eighth can share a triplet too: **long-short**, on **1** and **let**. It’s what swung eighths sound like, written out.",
                rhythm([.quarterEighthTriplet, .quarter, .quarterEighthTriplet, .quarter], bpm: 60)
            ),
            LessonStep(
                "A **quarter-note triplet** is wider: three even notes over **two** beats. Count two small triplets and play every other part: **1** trip **let** 2 **trip** let.",
                rhythm: rhythm([.quarterTriplet, .quarter, .quarter], bpm: 60)
            ),
            play(
                "Try it. The first note is on the click, and the second beat falls between the other two.",
                rhythm([.quarterTriplet, .quarter, .quarter], bpm: 60)
            ),
            LessonStep(
                "When you **improvise**, one triplet among eighths gives a line a turn or a roll. In a **DAW**, choose a triplet grid, often written **1/8T**: it has 12 steps to a 4/4 bar instead of 8."
            ),
        ],
        cheatSheet: CheatSheet(
            rhythm: rhythm([.eighthTriplet, .quarterEighthTriplet, .quarterTriplet]),
            [
                "Triplet": "**Three** even notes in the time of two. A small 3 marks them.",
                "Counting": "**1-trip-let**, 2-trip-let.",
                "Long-short": "Quarter and eighth: on **1** and **let**, like swing.",
                "Quarter-note triplet": "Three even notes over **two** beats: 1, let, trip.",
                "Between twos and threes": "The beat stays; only its inside changes.",
                "In a DAW": "A triplet grid, such as **1/8T**: 12 steps in a 4/4 bar.",
            ]
        )
    )

    public static let compound = Lesson(
        id: "rhythm.compound",
        title: "6/8 and Its Relatives",
        summary: "Beats that split in three.",
        audiences: [.sheetMusic, .improvising, .production],
        steps: [
            LessonStep(
                "**6/8** has six eighth notes in a bar. They’re felt in **two groups of three**, so there are two big beats, and each lasts a **dotted quarter**. Time like this is called **compound**.",
                rhythm: rhythm([.compoundEighths, .compoundEighths], [.compoundBeat, .compoundBeat], per: 2, bpm: 56)
            ),
            play(
                "The click is on **1** and **4**. Count all six evenly, and play.",
                rhythm([.compoundEighths, .compoundEighths], [.compoundBeat, .compoundBeat], per: 2, bpm: 50)
            ),
            LessonStep(
                "**3/4** has six eighths as well, but in **three groups of two**. The beams show which it is. Listen to this one, then go back and listen to 6/8.",
                rhythm: rhythm([.eighths, .eighths, .eighths], [.quarter, .quarter, .quarter], per: 3, bpm: 84)
            ),
            play(
                "**Quarter and eighth**, long-short, is what gives a jig or a lullaby its rocking. Play on 1, 3, 4 and 6.",
                rhythm([.compoundLongShort, .compoundLongShort], [.compoundHold], per: 2, bpm: 50)
            ),
            play(
                "With a dot it leans a little more: the short note comes just before 3.",
                rhythm([.compoundDotted, .compoundBeat], [.compoundLongShort, .compoundBeat], per: 2, bpm: 42)
            ),
            LessonStep(
                "**9/8** has three such beats and **12/8** four. Slow blues, gospel and soul ballads are often in 12/8.",
                rhythm: rhythm([.compoundBeat, .compoundEighths, .compoundBeat, .compoundEighths], per: 4, bpm: 60)
            ),
            LessonStep(
                "In slow pieces six even counts may be easier than two. In a **DAW**, set the time signature to 6/8 or 12/8, or keep 4/4 with a triplet grid: 12/8 and 4/4 in triplets sound the same."
            ),
        ],
        cheatSheet: CheatSheet(
            rhythm: rhythm([.compoundLongShort, .compoundEighths], per: 2),
            [
                "6/8": "Six eighths in **two** groups of three.",
                "The beat": "A **dotted quarter**: count 1 2 3 4 5 6, and lean on **1** and **4**.",
                "Not 3/4": "That’s three groups of **two**. The beams show it.",
                "Long-short": "Quarter and eighth: 1, 3, 4, 6.",
                "9/8 and 12/8": "**Three** and **four** beats of three eighths.",
                "In a DAW": "12/8, or 4/4 with a **triplet** grid.",
            ]
        )
    )

    public static let beatsAndNotes = Lesson(
        id: "rhythm.beats",
        title: "Beats and Note Values",
        summary: "The steady pulse, and how long each note lasts.",
        steps: [
            LessonStep(
                "Music runs on a steady pulse, the **beat**: what you tap your foot to. A metronome clicks it. Its speed is the **tempo**, in beats per minute (**BPM**).",
                rhythm: rhythm([.quarter, .quarter, .quarter, .quarter], labels: .none)
            ),
            play(
                "A **quarter note** has a filled head and a stem, and here lasts one beat. Four clicks count you in; then play one note on every click.",
                rhythm([.quarter, .quarter, .quarter, .quarter])
            ),
            play(
                "A **half note** has a hollow head and lasts two beats. Play on 1 and 3, and keep counting through the beats in brackets.",
                rhythm([.half, .half], [.quarter, .quarter, .half])
            ),
            LessonStep(
                "A **whole note** has no stem and lasts four beats. A **dot** after a note adds half its length: a dotted half note lasts 2 + 1 = three beats.",
                rhythm: rhythm([.whole], [.dottedHalf, .quarter])
            ),
            play(
                "Silence is written too. This sign is a **quarter rest**: one beat of nothing. Count it, but don't play.",
                rhythm([.quarter, .quarterRest, .quarter, .quarter], [.quarter, .quarterRest, .half])
            ),
            LessonStep(
                "In Practice only the **start** of each note is judged. How long you hold it is up to you, but holding it for its full length helps you feel where the next one goes."
            ),
        ],
        cheatSheet: CheatSheet(
            rhythm: rhythm([.quarter, .quarterRest, .half], [.dottedHalf, .quarter]),
            [
                "Beat": "The steady pulse. **BPM** is how many there are in a minute.",
                "Quarter note": "Filled head, stem: **1 beat**.",
                "Half note": "Hollow head, stem: **2 beats**.",
                "Whole note": "Hollow head, no stem: **4 beats**.",
                "Dot": "Adds half the note's length. Dotted half: **3 beats**.",
                "Rest": "Silence. Count it like a note, but don't play.",
            ]
        )
    )

    public static let bars = Lesson(
        id: "rhythm.bars",
        title: "Bars and Time Signatures",
        summary: "How beats are grouped, and what 4/4 and 3/4 mean.",
        steps: [
            LessonStep(
                "Beats come in groups called **bars** (or measures), divided by **bar lines**. The first beat of each bar feels strongest; the metronome gives it a higher click.",
                rhythm: rhythm([.quarter, .quarter, .quarter, .quarter], [.half, .half])
            ),
            LessonStep(
                "The **time signature** stands at the start. The top number says how many beats are in a bar. The bottom one says which note lasts one beat: 4 means a quarter note.",
                rhythm: rhythm([.quarter, .quarter, .quarter, .quarter], [.whole], labels: .none)
            ),
            play(
                "**3/4** has three beats in a bar, as in a waltz. Play it, and lean a little on every 1.",
                rhythm([.quarter, .quarter, .quarter], [.half, .quarter], per: 3, bpm: 90)
            ),
            play(
                "**2/4** has two, as in many marches. Two bars are counted in here, since one would be very short.",
                rhythm([.quarter, .quarter], [.half], per: 2, bpm: 80)
            ),
            LessonStep(
                "Every bar is exactly **full**: its notes and rests add up to the time signature. Check these two: 3 + 1 and 2 + 1 + 1 both make four beats.",
                rhythm: rhythm([.dottedHalf, .quarter], [.half, .quarterRest, .quarter])
            ),
            LessonStep(
                "If you get lost, don't stop. Listen for the higher click, and come back in on the next **1**."
            ),
        ],
        cheatSheet: CheatSheet(
            rhythm: rhythm([.quarter, .quarter, .quarter], [.half, .quarter], per: 3),
            [
                "Bar": "A group of beats, between two **bar lines**. Beat 1 is the strongest.",
                "Top number": "How many **beats** are in a bar.",
                "Bottom number": "Which note lasts one beat. **4** is a quarter note.",
                "4/4": "Four quarter-note beats.",
                "3/4": "Three, as in a waltz.",
                "2/4": "Two, as in many marches.",
                "Lost?": "Keep counting and come back in on the next **1**.",
            ]
        )
    )

    public static let eighths = Lesson(
        id: "rhythm.eighths",
        title: "Eighth Notes",
        summary: "Two to a beat, counted “1 & 2 &”.",
        audiences: [.improvising],
        steps: [
            LessonStep(
                "An **eighth note** lasts half a beat, so two fit in one. Together their stems are joined by a **beam**, so each beat is easy to see.",
                rhythm: rhythm([.quarter, .eighths, .quarter, .eighths], labels: .none)
            ),
            play(
                "Count **1 & 2 &**: the numbers fall on the clicks, and each **&** (“and”) exactly halfway between.",
                rhythm([.quarter, .eighths, .quarter, .quarter], bpm: 60)
            ),
            play(
                "Now more of them. Keep the notes even: the & isn't a hurried run into the next beat.",
                rhythm([.eighths, .eighths, .quarter, .quarter], [.eighths, .quarter, .half], bpm: 60)
            ),
            LessonStep(
                "On its own, an eighth note has a **flag** instead of a beam. The sign with one hook is an **eighth rest**: half a beat of silence.",
                rhythm: rhythm([.quarter, .offbeatEighth, .quarter, .quarter])
            ),
            play(
                "Here the rest is on the click and the note comes after it, on the &. Let the click push you: click, note.",
                rhythm([.quarter, .offbeatEighth, .quarter, .offbeatEighth], bpm: 60)
            ),
            LessonStep(
                "When you **improvise**, try one note on the beat and answer on the &. Notes between the beats give a line its drive, as long as the pulse underneath stays steady."
            ),
        ],
        cheatSheet: CheatSheet(
            rhythm: rhythm([.eighths, .quarter, .offbeatEighth, .quarter]),
            [
                "Eighth note": "**Half a beat**. Two or more share a **beam**; one alone has a flag.",
                "Eighth rest": "Half a beat of silence: one hook.",
                "Counting": "**1 & 2 & 3 & 4 &**. Numbers on the click, & halfway between.",
                "After the click": "A rest on the beat and a note on the &: let the click push you.",
                "Improvising": "Mix notes on the beat with notes on the &, over a steady pulse.",
            ]
        )
    )

    public static let offBeats = Lesson(
        id: "rhythm.offBeats",
        title: "Dots and Off-Beats",
        summary: "Long-short rhythms, and notes that pull against the beat.",
        audiences: [.improvising],
        steps: [
            LessonStep(
                "A **dotted quarter** lasts 1½ beats: a quarter plus half of itself. An eighth note usually follows, to fill up the second beat.",
                rhythm: rhythm([.dottedQuarterEighth, .half])
            ),
            play(
                "Count every &: play on 1, wait through 2, and play on the **& of 2**.",
                rhythm([.dottedQuarterEighth, .quarter, .quarter], bpm: 60)
            ),
            play(
                "The same rhythm twice in a bar. The short note leads into the next beat.",
                rhythm([.dottedQuarterEighth, .dottedQuarterEighth], [.quarter, .quarter, .half], bpm: 60)
            ),
            LessonStep(
                "**Eighth, quarter, eighth**: the quarter starts on an & and is held across the next click. Stressing notes off the beat like this is called **syncopation**.",
                rhythm: rhythm([.eighthQuarterEighth, .half])
            ),
            play(
                "Play it: 1, &, and then nothing on the 2, only on its &.",
                rhythm([.eighthQuarterEighth, .quarter, .quarter], bpm: 60)
            ),
            LessonStep(
                "Syncopation is much of what makes a **groove**. To try it when you improvise, take a line you know and play one of its notes an eighth **early**, then carry on in time."
            ),
        ],
        cheatSheet: CheatSheet(
            rhythm: rhythm([.dottedQuarterEighth, .eighthQuarterEighth]),
            [
                "Dotted quarter": "**1½ beats**. Usually followed by an eighth.",
                "Long-short": "Dotted quarter and eighth: play on **1** and on the **& of 2**.",
                "Syncopation": "Stressing notes **off** the beat.",
                "Eighth, quarter, eighth": "Play on **1**, **&**, and the **& of 2**. Nothing on 2.",
                "Counting": "Say every &, also where you don't play.",
                "Improvising": "Play one note of a line an eighth **early**, then carry on in time.",
            ]
        )
    )

    public static let swing = Lesson(
        id: "rhythm.swing",
        title: "Swing",
        summary: "Pairs of eighths that go long-short.",
        audiences: [.sheetMusic, .improvising],
        steps: [
            LessonStep(
                "Until now two eighths have shared a beat evenly. That’s called **straight**. Press Listen, and tap your foot to the click.",
                rhythm: rhythm([.eighths, .eighths, .eighths, .quarter], bpm: 90)
            ),
            LessonStep(
                "Now the same notes with **swing**. The first of each pair is held longer and the second comes late: **long-short**. The beats stay where they were. Much of jazz and blues is played like this.",
                rhythm: rhythm([.eighths, .eighths, .eighths, .quarter], bpm: 90, feel: .swing)
            ),
            LessonStep(
                "To find the place, split the beat into **three** equal parts and count **1** 2 **3**. The long note takes the first two parts, the short one the third.",
                rhythm: rhythm([.eighths, .eighths, .eighths, .eighths], labels: .notes(["1", "3", "1", "3", "1", "3", "1", "3"]), bpm: 60, feel: .swing)
            ),
            play(
                "Play it. Long notes on the click, short ones just before the next click. It helps to say “**long**-short” along with it, or to press Listen first.",
                rhythm([.eighths, .quarter, .eighths, .quarter], labels: .notes(["long", "short", "beat", "long", "short", "beat"]), bpm: 66, feel: .swing)
            ),
            LessonStep(
                "In **sheet music** it’s still written as plain eighths. The word Swing, or a small sign like the one above this staff, says to play them long-short all the way through.",
                rhythm: rhythm([.quarter, .eighths, .eighths, .quarter], feel: .swing)
            ),
            play(
                "Long, long-short, long, long-short: what a jazz drummer often plays on the ride cymbal.",
                rhythm([.quarter, .eighths, .quarter, .eighths], [.quarter, .eighths, .half], bpm: 72, feel: .swing)
            ),
            play(
                "An eighth on its own swings too. After a dotted quarter it waits for the **late** & of 2.",
                rhythm([.dottedQuarterEighth, .half], [.dottedQuarterEighth, .half], bpm: 66, feel: .swing)
            ),
            LessonStep(
                "To **improvise** with it, choose the **Swing** band on the Jam page. Begin with one note on every beat, then slip a short one in before the next beat now and then."
            ),
        ],
        cheatSheet: CheatSheet(
            rhythm: rhythm([.quarter, .eighths, .quarter, .eighths], feel: .swing),
            [
                "Straight": "Two eighths share the beat **evenly**.",
                "Swing": "**Long-short**: the & comes late, the beats don’t move.",
                "Where the & goes": "Split the beat in three: notes on part **1** and part **3**.",
                "On paper": "Plain eighths, with **Swing** or a sign above the first bar.",
                "Single eighths": "After a dot or a rest they swing **too**.",
                "Improvising": "A note on every beat first, then short ones **before** the beat.",
            ]
        )
    )

    public static let swingAmount = Lesson(
        id: "rhythm.swingAmount",
        title: "How Much Swing",
        summary: "From a hint of it to the full long-short, by hand and in a DAW.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "Swing isn’t just on or off. With the & halfway between the clicks it’s **straight**; two thirds of the way is the full swing of a beat in three parts. Here is something in between, a **light swing**.",
                rhythm: rhythm([.eighths, .eighths, .eighths, .quarter], bpm: 80, feel: .light)
            ),
            LessonStep(
                "The full swing again. Compare them: go back and forth, and listen for how long the short note waits.",
                rhythm: rhythm([.eighths, .eighths, .eighths, .quarter], bpm: 80, feel: .swing)
            ),
            LessonStep(
                "**Tempo** matters. Slowly, the long-short is easy to hear, and easy to overdo. The faster it goes, the more even the pairs tend to get."
            ),
            play(
                "A short note that’s held over the next beat is what gives a line its push. Play 1, the late &, and then nothing until the late & of 2.",
                rhythm([.eighthQuarterEighth, .half], [.eighthQuarterEighth, .half], bpm: 66, feel: .swing)
            ),
            LessonStep(
                "In a **DAW** swing usually belongs to the grid you quantise to, or to the drum machine. Some show it as a percentage where 50% is straight and about 67% the full swing; others count from 0. Your ear settles it either way."
            ),
            LessonStep(
                "**1/8 swing** makes the &s late, as here. **1/16 swing** makes every other sixteenth late and leaves the &s alone, which is common in hip-hop and house."
            ),
            LessonStep(
                "When you **play along**, listen to the hi-hat or the ride cymbal and put your short notes where its short ones are. Being together matters more than any exact amount."
            ),
        ],
        cheatSheet: CheatSheet(
            rhythm: rhythm([.eighths, .eighths, .eighths, .quarter], feel: .swing),
            [
                "Straight": "The & is **halfway** to the next beat.",
                "Light swing": "A little **later** than halfway.",
                "Full swing": "**Two thirds** of the way.",
                "Tempo": "The faster, the more **even** the pairs tend to be.",
                "In a DAW": "Often a percentage: **50%** straight, about **67%** full. Some count from 0.",
                "1/16 swing": "Every other **sixteenth** is late; the &s stay.",
                "Together": "Put your short notes where the **drums** have theirs.",
            ]
        )
    )

    public static let sixteenths = Lesson(
        id: "rhythm.sixteenths",
        title: "Sixteenth Notes",
        summary: "Four to a beat, and the shapes they come in.",
        audiences: [.sheetMusic],
        steps: [
            LessonStep(
                "A **sixteenth note** lasts a quarter of a beat: four to a click. It has **two** beams, or two flags on its own. Count **1 e & a**.",
                rhythm: rhythm([.sixteenths, .quarter, .sixteenths, .quarter], bpm: 60)
            ),
            play(
                "Play four even notes in the first beat. Use whichever fingers you like: different keys make it easier.",
                rhythm([.sixteenths, .quarter, .quarter, .quarter], bpm: 50)
            ),
            play(
                "Learn the mixed ones as **shapes**. An eighth and two sixteenths: long, short-short. Say “1 & a”.",
                rhythm([.eighthTwoSixteenths, .quarter, .eighthTwoSixteenths, .quarter], bpm: 50)
            ),
            play(
                "Turned round: two sixteenths and an eighth. Short-short, long: “1 e &”.",
                rhythm([.twoSixteenthsEighth, .quarter, .twoSixteenthsEighth, .quarter], bpm: 50)
            ),
            play(
                "A **dotted eighth** and a sixteenth: “1”, then the “a” just before the next beat. The little stub of a beam marks the sixteenth.",
                rhythm([.dottedEighthSixteenth, .quarter, .dottedEighthSixteenth, .quarter], bpm: 50)
            ),
            LessonStep(
                "In **sheet music**, look for the fastest notes before you start, and choose a tempo at which you can play *those* evenly. The rest will follow."
            ),
        ],
        cheatSheet: CheatSheet(
            rhythm: rhythm([.sixteenths, .eighthTwoSixteenths, .twoSixteenthsEighth, .dottedEighthSixteenth]),
            [
                "Sixteenth note": "**A quarter of a beat**: two beams, or two flags.",
                "Counting": "**1 e & a**. Four even parts to a click.",
                "Eighth, two sixteenths": "Long, short-short: “1 & a”.",
                "Two sixteenths, eighth": "Short-short, long: “1 e &”.",
                "Dotted eighth, sixteenth": "“1”, then “a” just before the next beat.",
                "Tempo": "Let the **fastest** notes decide it.",
            ]
        )
    )

    public static let grid = Lesson(
        id: "rhythm.grid",
        title: "Rhythm on the Grid",
        summary: "The same rhythms in a piano roll: steps, quantising and swing.",
        audiences: [.production, .improvising],
        steps: [
            LessonStep(
                "A DAW shows time as a **grid**. In 4/4 with a 1/16 grid, a bar has **16 steps**, four to a beat. The beats are steps 1, 5, 9 and 13.",
                rhythm: rhythm([.quarter, .quarter, .quarter, .quarter], labels: .notes(["1", "5", "9", "13"]))
            ),
            LessonStep(
                "The &s are steps 3, 7, 11 and 15. Off-beat hi-hats, for instance, go there. The numbers here are steps, not counts.",
                rhythm: rhythm([.eighths, .eighths, .eighths, .eighths],
                               labels: .notes(["1", "3", "5", "7", "9", "11", "13", "15"]))
            ),
            play(
                "Reading rhythm lets you program what you hear, and hear what you see. This one is steps 1, 4, 5, 7 and 9. Play it.",
                rhythm([.dottedEighthSixteenth, .eighths, .half], labels: .notes(["1", "4", "5", "7", "9"]), bpm: 50)
            ),
            LessonStep(
                "**Quantising** moves recorded notes to the nearest grid line. Pick the grid of the *shortest* note you played: a 1/8 grid would push sixteenths into the wrong place."
            ),
            LessonStep(
                "Perfectly on the grid can sound stiff. **Swing** plays the notes between the beats a little late, so pairs go long-short. Many DAWs can also quantise only part of the way, which keeps some of your own feel."
            ),
            LessonStep(
                "To turn a tempo into time, divide 60,000 by the BPM: at 120 BPM a beat lasts **500 ms**, an eighth 250 and a sixteenth 125. Handy for setting a delay in time with the music."
            ),
            LessonStep(
                "If everything you play lands late by about the same amount, it's probably your equipment: Bluetooth headphones add a delay. Use **Calibrate** in Practice to correct for it, and wired headphones for recording."
            ),
        ],
        cheatSheet: CheatSheet(
            rhythm: rhythm([.eighths, .eighths, .eighths, .eighths], labels: .notes(["1", "3", "5", "7", "9", "11", "13", "15"])),
            [
                "1/16 grid": "**16 steps** to a bar of 4/4, four to a beat.",
                "Beats": "Steps **1, 5, 9, 13**.",
                "The &s": "Steps **3, 7, 11, 15**.",
                "Quantise": "To the grid of the **shortest** note you played.",
                "Swing": "The notes between the beats come a little **late**.",
                "Beat length": "**60,000 ÷ BPM** milliseconds. 120 BPM: 500 ms.",
                "Always late?": "Probably Bluetooth. **Calibrate**, or use wired headphones.",
            ]
        )
    )
}
