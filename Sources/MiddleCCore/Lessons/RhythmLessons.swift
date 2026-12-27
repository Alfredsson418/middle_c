/// Lessons for Rhythm Reading, in order. Try-it steps are played with the click, on any key.
public enum RhythmLessons {
    public static let all: [Lesson] = [beatsAndNotes, bars, eighths, offBeats, sixteenths, grid]

    private static func rhythm(_ bars: [RhythmFigure]..., per beatsPerBar: Int = 4,
                               labels: RhythmIllustration.Labels = .counting, bpm: Int = 70) -> RhythmIllustration {
        RhythmIllustration(RhythmPattern(beatsPerBar: beatsPerBar, bars: bars)!, labels: labels, bpm: bpm)
    }

    private static func play(_ text: String, _ rhythm: RhythmIllustration) -> LessonStep {
        LessonStep(text, rhythm: rhythm, task: .playRhythm)
    }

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
