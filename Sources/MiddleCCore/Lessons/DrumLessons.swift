/// Finger Drumming's lessons: the kit, where it is on the pads, the step grid, and a first beat built up a hand at a time.
public enum DrumLessons {
    public static let forPads = [kit, pads]
    public static let forGrooves = [grid, firstBeat]
    public static let all = forPads + forGrooves

    /// A beat drawn in a lesson: rows as in `Groove`.
    private static func beat(_ rows: [DrumPiece: String], bpm: Int = 80) -> Groove {
        Groove(id: "lesson", title: "The beat in this step", level: .first, bpm: bpm, rows: rows)!
    }

    /// Hit what the grid shows, in order.
    private static func hit(_ text: String, _ groove: Groove) -> LessonStep {
        LessonStep(text, groove: groove, task: .hitPads(groove.hits.map(\.piece)))
    }

    public static let kit = Lesson(
        id: "drums.kit",
        title: "The Drum Kit",
        summary: "Kick, snare and hi-hat, and what each does in a beat.",
        audiences: [.production],
        steps: [
            LessonStep("Most beats rest on three sounds: a low one, a sharp one and a quick, bright one. On a kit they are the **kick**, the **snare** and the **hi-hat**.",
                       pads: [.kick, .snare, .closedHat]),
            LessonStep("The **kick** is the big drum played with the foot. It’s the lowest sound, and often marks beat 1. Hit it.",
                       pads: [.kick], task: .hitPads([.kick])),
            LessonStep("The **snare** cracks. In very many styles it answers the kick on beats 2 and 4, which is called the **backbeat**. Hit it.",
                       pads: [.snare], task: .hitPads([.snare])),
            LessonStep("The **hi-hat** is two cymbals that open and close. **Closed** it’s a short tick that keeps time; **open** it rings. Hit closed, then open.",
                       pads: [.closedHat, .openHat], task: .hitPads([.closedHat, .openHat])),
            LessonStep("Closing the hi-hat stops the open sound. Drum machines and samplers copy this by letting one hi-hat cut off the other. Try it: open, then closed.",
                       pads: [.closedHat, .openHat], task: .hitPads([.openHat, .closedHat])),
            LessonStep("The rest is colour: **toms** for fills, the **crash** to mark a new section, the **ride** instead of the hi-hat, and a **clap** with the snare or in its place.",
                       pads: [.floorTom, .lowTom, .highTom, .crash, .ride, .clap]),
            LessonStep("Put the three together, slowly: kick, hi-hat, snare, hi-hat.",
                       pads: [.kick, .snare, .closedHat], task: .hitPads([.kick, .closedHat, .snare, .closedHat])),
        ],
        cheatSheet: CheatSheet([
            "Kick": "The **lowest** sound. Often on beat 1.",
            "Snare": "The **crack** on beats 2 and 4: the backbeat.",
            "Hi-hat": "Keeps time. **Closed** is short, **open** rings until it’s closed.",
            "Toms": "Deep to high. Mostly for **fills**.",
            "Crash and ride": "The crash marks a **new section**; the ride keeps time like a hi-hat.",
            "Clap": "With the snare, or in its place.",
        ])
    )

    public static let pads = Lesson(
        id: "drums.pads",
        title: "Finding the Pads",
        summary: "The standard drum map, and where it lands on a 4×4 grid.",
        audiences: [.production],
        steps: [
            LessonStep("A pad is a key like any other: it sends a MIDI note. **General MIDI** is a standard that says which note is which drum, and many drum kits in DAWs follow it."),
            LessonStep("It starts with the kick on note **36**. In a DAW that calls middle C **C3**, as Logic does, that note is **C1**. On these pads it’s at the bottom left.",
                       pads: [.kick], task: .hitPads([.kick])),
            LessonStep("Pads count up from there, a row at a time from the bottom. The snare is **38**, two pads to the right of the kick, and again at **40**.",
                       pads: [.kick, .snare], task: .hitPads([.kick, .snare])),
            LessonStep("The hi-hats sit above each other: closed on **42**, open on **46**, in the third column.",
                       pads: [.closedHat, .openHat], task: .hitPads([.closedHat, .openHat, .closedHat])),
            LessonStep("The **clap** is **39**, right beside the snare, and the **crash** is **49**, in the top row.",
                       pads: [.clap, .crash], task: .hitPads([.clap, .crash])),
            LessonStep("Your controller may be laid out differently, and many let you change it. Use **Set Up Pads** on the practice screen to match these pads to yours. Without a controller, the Mac’s keys from **1**, **Q**, **A** and **Z** are the four rows."),
            LessonStep("Once more without a hint: kick, snare, closed hi-hat, open hi-hat.", task: .hitPads([.kick, .snare, .closedHat, .openHat])),
        ],
        cheatSheet: CheatSheet([
            "Kick": "Note **36**, bottom left. C1 where middle C is C3.",
            "Snare": "**38**, and again at 40.",
            "Clap": "**39**, beside the snare.",
            "Hi-hats": "Closed **42**, open **46** above it.",
            "Crash and ride": "**49** and **51**, in the top row.",
            "Mac keys": "The rows from **1**, **Q**, **A** and **Z**, four keys each.",
        ])
    )

    public static let grid = Lesson(
        id: "drums.grid",
        title: "Reading the Step Grid",
        summary: "Sixteen steps to a bar, a row for each drum.",
        audiences: [.production],
        steps: [
            LessonStep("A **step grid** shows one bar as sixteen steps, like a step sequencer or a piano roll set to sixteenth notes. Time runs from left to right, and each drum has its own row.",
                       groove: beat([.kick: "x... .... .... ...."])),
            hit("Four steps make a beat, so the beats start on steps **1, 5, 9 and 13**. A kick on each of them is called **four on the floor**. Hit it four times.",
                beat([.kick: "x... x... x... x..."], bpm: 110)),
            hit("Hits in different rows alternate. Read from left to right: kick, snare, kick, snare.",
                beat([.snare: ".... x... .... x...", .kick: "x... .... x... ...."])),
            LessonStep("Hits **above each other** are played together. Here the hi-hat falls with the kick and with the snare. Listen to it.",
                       groove: beat([.closedHat: "x... x... x... x...", .snare: ".... x... .... x...", .kick: "x... .... x... ...."])),
            LessonStep("Every other step makes **eighth notes**, two to a beat. All sixteen are **sixteenth notes**. The hi-hat goes from one to the other here.",
                       groove: beat([.closedHat: "x.x. x.x. xxxx xxxx"], bpm: 75)),
            hit("A hit halfway between two beats is **off the beat**. Kick, then the open hi-hat after it, twice.",
                beat([.openHat: "..x. ..x. .... ....", .kick: "x... x... .... ...."], bpm: 100)),
        ],
        cheatSheet: CheatSheet(
            groove: beat([.closedHat: "x.x. x.x. x.x. x.x.", .snare: ".... x... .... x...", .kick: "x... .... x... ...."]),
            [
                "Steps": "**16** to a bar of 4/4, each a sixteenth note.",
                "Beats": "On steps **1, 5, 9 and 13**.",
                "Rows": "One for each drum. Hits above each other are played **together**.",
                "Eighths": "Every other step.",
                "Off the beat": "Halfway between beats: steps 3, 7, 11 and 15.",
            ]
        )
    )

    public static let firstBeat = Lesson(
        id: "drums.firstBeat",
        title: "Your First Beat",
        summary: "Build the basic rock beat a layer at a time, and make it sit.",
        audiences: [.production, .improvising],
        steps: [
            LessonStep("This is the basic rock beat. Listen first: a steady hi-hat, with the kick and snare taking turns below it.",
                       groove: beat([.closedHat: "x.x. x.x. x.x. x.x.", .snare: ".... x... .... x...", .kick: "x... .... x... ...."], bpm: 75)),
            LessonStep("Give each drum a finger and keep it. One way is the kick with your left hand, and the snare and hi-hat with two fingers of your right. Any split works that leaves the hi-hat hand free to keep going."),
            hit("Start with the hi-hat alone: eight even hits.", beat([.closedHat: "x.x. x.x. x.x. x.x."], bpm: 75)),
            hit("Now the kick and snare alone. Say “one, two, three, four” as you play.",
                beat([.snare: ".... x... .... x...", .kick: "x... .... x... ...."], bpm: 75)),
            hit("Join them loosely: kick, hi-hat, snare, hi-hat, and again. This leaves out the hi-hats on the beat, so you can feel how the hands fit.",
                beat([.closedHat: "..x. ..x. ..x. ..x.", .snare: ".... x... .... x...", .kick: "x... .... x... ...."], bpm: 75)),
            LessonStep("In **Grooves** you play the whole beat with a click. Set the tempo low enough that it comes out clean; it goes up by itself when it does."),
            LessonStep("After each run you see whether a drum tends to come **early** or **late**. When you record in a DAW, **quantising** moves every hit onto the grid. Playing close to it first lets you keep some of your own feel by quantising less."),
            LessonStep("When you **jam**, keep the snare on 2 and 4 and change only the kick. The beat stays easy to follow, and every new place for the kick gives it another character."),
        ],
        cheatSheet: CheatSheet(
            groove: beat([.closedHat: "x.x. x.x. x.x. x.x.", .snare: ".... x... .... x...", .kick: "x... .... x... ...."], bpm: 75),
            [
                "Layers": "Hi-hat alone, then kick and snare, then all together.",
                "Fingers": "One for each drum, always the **same** one.",
                "Tempo": "Slow enough to be **clean**, then a little faster.",
                "Early or late": "Watch which drum leans which way.",
                "Quantising": "Moves hits onto the grid. Less of it keeps more of your **feel**.",
                "Variations": "Keep the snare on 2 and 4, and move the **kick**.",
            ]
        )
    )
}
