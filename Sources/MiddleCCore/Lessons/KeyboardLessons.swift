/// Lessons for Keyboard Geography, in order.
public enum KeyboardGeographyLessons {
    public static let all: [Lesson] = [blackKeyGroups, findingCAndF, blackKeyNames, octaves]

    /// Pitch classes, for "every key with this name" sets.
    private static func every(_ pitchClass: Int) -> Set<Int> { LessonTask.allKeys(pitchClass: pitchClass) }
    private static let twos: Set<Int> = every(1).union(every(3))
    private static let threes: Set<Int> = every(6).union(every(8)).union(every(10))
    /// Middle C's octave, for illustrations.
    private static let octave4 = 60...71

    public static let blackKeyGroups = Lesson(
        id: "geography.groups",
        title: "Groups of Black Keys",
        summary: "The pattern that every key is found from.",
        steps: [
            LessonStep(
                "The black keys come in **groups of two** and **groups of three**, alternating all the way along the keyboard. That pattern is how you find every key without counting.",
                keyboard: KeyboardIllustration(highlighted: twos.union(threes).filter { (48...83).contains($0) })
            ),
            LessonStep(
                "Play any black key in a **group of two**.",
                keyboard: KeyboardIllustration(highlighted: twos.filter { (48...83).contains($0) }),
                task: .play(twos)
            ),
            LessonStep(
                "Now any black key in a **group of three**.",
                keyboard: KeyboardIllustration(highlighted: threes.filter { (48...83).contains($0) }),
                task: .play(threes)
            ),
            LessonStep(
                "Without looking at the screen: play the **middle key of a group of three**.",
                task: .play(every(8))
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: twos.union(threes).filter { (48...83).contains($0) }),
            [
                "Pattern": "Black keys come in **groups of two** and **groups of three**, alternating all along the keyboard.",
                "Why it matters": "Every key is found from these groups, without counting from the end.",
                "Without looking": "Feel for the gaps between groups: two keys, then three.",
            ]
        )
    )

    public static let findingCAndF = Lesson(
        id: "geography.cAndF",
        title: "Finding C and F",
        summary: "The white keys, from the black-key groups.",
        steps: [
            LessonStep(
                "**C** is the white key just left of each group of two black keys. Every C on the piano is found this way.",
                keyboard: KeyboardIllustration(highlighted: every(0).filter { (48...83).contains($0) },
                                               labels: Dictionary(uniqueKeysWithValues: every(0).filter { (48...83).contains($0) }.map { ($0, "C") }))
            ),
            LessonStep("Play any C.", task: .play(every(0))),
            LessonStep(
                "**F** is the white key just left of each group of three.",
                keyboard: KeyboardIllustration(highlighted: every(5).filter { (48...83).contains($0) },
                                               labels: Dictionary(uniqueKeysWithValues: every(5).filter { (48...83).contains($0) }.map { ($0, "F") }))
            ),
            LessonStep("Play any F.", task: .play(every(5))),
            LessonStep(
                "The white keys run **C D E F G A B**, then C again. **D** sits between the two black keys, **E** just right of them; **G** and **A** sit inside the group of three, and **B** just right of it.",
                keyboard: KeyboardIllustration(labels: [60: "C", 62: "D", 64: "E", 65: "F", 67: "G", 69: "A", 71: "B"])
            ),
            LessonStep("Play any D.", task: .play(every(2))),
            LessonStep("Any B.", task: .play(every(11))),
            LessonStep("Any G.", task: .play(every(7))),
            LessonStep("Any E.", task: .play(every(4))),
            LessonStep("And any A.", task: .play(every(9))),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: [60, 65], labels: [60: "C", 62: "D", 64: "E", 65: "F", 67: "G", 69: "A", 71: "B"]),
            [
                "C": "Just left of each **group of two** black keys.",
                "F": "Just left of each **group of three**.",
                "White keys": "**C D E F G A B**, then C again.",
                "Around the two": "**D** between them, **E** just right of them.",
                "Around the three": "**G** and **A** inside the group, **B** just right of it.",
            ]
        )
    )

    public static let blackKeyNames = Lesson(
        id: "geography.blackKeys",
        title: "Sharps and Flats on the Keys",
        summary: "Naming the black keys from their neighbours.",
        steps: [
            LessonStep(
                "A black key is named after a white neighbour: the key just right of C is **C♯** (C sharp), and the same key, seen from D, is **D♭** (D flat).",
                keyboard: KeyboardIllustration(highlighted: [61], labels: [60: "C", 61: "C♯\nD♭", 62: "D"])
            ),
            LessonStep(
                "All five black keys in an octave have two names.",
                keyboard: KeyboardIllustration(highlighted: [61, 63, 66, 68, 70],
                                               labels: [61: "C♯\nD♭", 63: "D♯\nE♭", 66: "F♯\nG♭", 68: "G♯\nA♭", 70: "A♯\nB♭"])
            ),
            LessonStep("Play any F♯.", task: .play(every(6))),
            LessonStep("Any B♭.", task: .play(every(10))),
            LessonStep("Any E♭.", task: .play(every(3))),
            LessonStep("Any G♯.", task: .play(every(8))),
            LessonStep(
                "Between E and F, and between B and C, there's no black key. So **E♯** is the white key F, and **F♭** is E. Play E♯.",
                keyboard: KeyboardIllustration(labels: [64: "E", 65: "F"]),
                task: .play(every(5))
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: [61, 63, 66, 68, 70],
                                           labels: [61: "C♯\nD♭", 63: "D♯\nE♭", 66: "F♯\nG♭", 68: "G♯\nA♭", 70: "A♯\nB♭"]),
            [
                "Naming": "A black key is named after a white neighbour: right of C is **C♯**, and the same key seen from D is **D♭**.",
                "Five black keys": "**C♯/D♭, D♯/E♭, F♯/G♭, G♯/A♭, A♯/B♭**: each has two names.",
                "No black key": "Between E–F and B–C. So **E♯** is the white key F, and **F♭** is E.",
            ]
        )
    )

    public static let octaves = Lesson(
        id: "geography.octaves",
        title: "Octaves and Octave Numbers",
        summary: "Which C is which, and MIDI note numbers.",
        audiences: [.production],
        steps: [
            LessonStep(
                "From one C to the next is an **octave**. A note's number says which octave it's in, and the number goes up at every C. **Middle C**, near the middle of the piano, is **C4**.",
                keyboard: KeyboardIllustration(highlighted: [48, 60, 72], labels: [48: "C3", 60: "C4", 72: "C5"])
            ),
            LessonStep("Play middle C, C4.", task: .play([60])),
            LessonStep(
                "Every key from C4 up to the next B is in octave 4: **D4**, **E4** … **B4**. The B just below middle C is **B3**.",
                keyboard: KeyboardIllustration(highlighted: Set(octave4), labels: [59: "B3", 60: "C4", 71: "B4", 72: "C5"])
            ),
            LessonStep("Play **G4**.", task: .play([67])),
            LessonStep("Play **C3**, an octave below middle C.", task: .play([48])),
            LessonStep("Play **A2**.", task: .play([45])),
            LessonStep("Play **E5**.", task: .play([76])),
            LessonStep(
                "Logic Pro and some keyboards call middle C **C3** instead, numbering every octave one lower. Same keys, different labels. Middle C uses C4 unless you change it in Settings → General.",
                keyboard: KeyboardIllustration(highlighted: [60], labels: [60: "C4\nC3"])
            ),
            LessonStep(
                "MIDI numbers the keys instead of naming them: middle C is note **60**, and each key up adds one (C♯ is 61, D is 62). You'll meet these numbers in MIDI editors, drum maps and plugin settings.",
                keyboard: KeyboardIllustration(highlighted: [60], labels: [59: "59", 60: "60", 61: "61", 62: "62"])
            ),
            LessonStep("Play note **67**. Count up from middle C, black keys included.", task: .play([67])),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: [48, 60, 72], labels: [48: "C3\n48", 60: "C4\n60", 72: "C5\n72"]),
            [
                "Octave": "From one C to the next C.",
                "Octave numbers": "Go up by one at **every C**. Middle C is **C4**; the B just below it is **B3**.",
                "Logic's numbering": "Logic Pro and some keyboards call middle C **C3**: same keys, every octave labelled one lower. Choose in Settings → General.",
                "MIDI numbers": "Middle C is **60**. Each key up adds 1, black keys included; each octave adds 12.",
                "Converting": "MIDI number = 12 × (octave + 1) + semitones above C. G4: 12 × 5 + 7 = **67**.",
            ]
        )
    )
}

/// Lessons for Play It Back, in order.
public enum PlayBackLessons {
    public static let all: [Lesson] = [highAndLow, stepsFromC]

    public static let highAndLow = Lesson(
        id: "playBack.highLow",
        title: "High and Low",
        summary: "Left is low, right is high.",
        steps: [
            LessonStep(
                "Low notes are on the **left** of the keyboard, high notes on the **right**. Listen: a low C, then a high one.",
                keyboard: KeyboardIllustration(highlighted: [36, 84]),
                sound: [36, 84]
            ),
            LessonStep("Listen, then play any note **higher** than the one you hear.", sound: [48], task: .play(Set(49...108))),
            LessonStep("Now any note **lower** than this one.", sound: [72], task: .play(Set(21...71))),
            LessonStep(
                "Two notes: is the second higher or lower? Play the **first** note again, then find the second by moving the way it went.",
                sound: [60, 64],
                task: .play([60])
            ),
            LessonStep("Now find the second one, E. It went up.", sound: [60, 64], task: .play([64])),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: [36, 84]),
            [
                "Direction": "**Low** notes are on the **left**, **high** notes on the **right**.",
                "Higher or lower": "Compare the second note with the first: did it go up or down?",
                "Finding a note": "Play the first note again, then move the way the second one went.",
            ]
        )
    )

    public static let stepsFromC = Lesson(
        id: "playBack.stepsFromC",
        title: "Steps Up from C",
        summary: "Hearing each white key against C.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "In Play It Back, **C** plays first as a reference, then the note. Each white key above C has its own sound against it. Listen to the white keys from C up to the next C.",
                keyboard: KeyboardIllustration(labels: [60: "C", 62: "D", 64: "E", 65: "F", 67: "G", 69: "A", 71: "B", 72: "C"]),
                sound: [60, 62, 64, 65, 67, 69, 71, 72]
            ),
            LessonStep(
                "**C then G** is the sound that opens many tunes: strong and open. Play the second note, G, in any octave.",
                keyboard: KeyboardIllustration(highlighted: [60]),
                sound: [60, 67],
                task: .play(LessonTask.allKeys(pitchClass: 7))
            ),
            LessonStep(
                "**C then E**: bright, the middle of a major chord. Play E.",
                keyboard: KeyboardIllustration(highlighted: [60]),
                sound: [60, 64],
                task: .play(LessonTask.allKeys(pitchClass: 4))
            ),
            LessonStep(
                "**C then D**: just one step up. Play D.",
                keyboard: KeyboardIllustration(highlighted: [60]),
                sound: [60, 62],
                task: .play(LessonTask.allKeys(pitchClass: 2))
            ),
            LessonStep(
                "**C then the next C up**: the same note, higher. That's an octave. Play any C.",
                keyboard: KeyboardIllustration(highlighted: [60]),
                sound: [60, 72],
                task: .play(LessonTask.allKeys(pitchClass: 0))
            ),
            LessonStep(
                "No hint this time: C, then a mystery note.",
                sound: [60, 65],
                task: .play(LessonTask.allKeys(pitchClass: 5))
            ),
            LessonStep(
                "This is the skill behind **playing by ear**: working out a melody or bass line from a recording a note at a time, by hearing each note against one you know. It's also how to find the key of a sample or loop: play along until one note sounds like home."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: [60], labels: [60: "C", 62: "D", 64: "E", 65: "F", 67: "G", 69: "A", 71: "B", 72: "C"]),
            [
                "Reference": "In Play It Back, **C** plays first, then the note. Hear the note **against C**.",
                "C → D": "Just one step up.",
                "C → E": "Bright: the middle of a major chord.",
                "C → G": "Strong and open: the sound that opens many tunes.",
                "C → C": "The same note, higher: an **octave**.",
                "By ear": "Work out a melody a note at a time against one you know. For a sample's key, find the note that sounds like home.",
            ]
        )
    )
}
