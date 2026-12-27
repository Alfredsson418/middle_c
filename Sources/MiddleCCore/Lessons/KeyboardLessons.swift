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
    public static let all: [Lesson] = [highAndLow, stepsFromC, hearingIntervals, majorOrMinor, tunes]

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

    public static let hearingIntervals = Lesson(
        id: "playBack.intervals",
        title: "Hearing Intervals",
        summary: "Knowing how far apart two notes are by their sound.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "The distance between two notes, an **interval**, has a sound of its own, wherever on the keyboard it's played. Listen to a small one, then a large one.",
                keyboard: KeyboardIllustration(highlighted: [60]),
                sound: [60, 62, 60, 67]
            ),
            LessonStep(
                "Four semitones up is a **major 3rd**: bright and warm. Play both notes, C then E.",
                keyboard: KeyboardIllustration(highlighted: [60]),
                sound: [60, 64],
                task: .playInOrder([60, 64])
            ),
            LessonStep(
                "Three semitones is a **minor 3rd**: one key closer, and darker. Play C, then the black key E♭.",
                keyboard: KeyboardIllustration(highlighted: [60]),
                sound: [60, 63],
                task: .playInOrder([60, 63])
            ),
            LessonStep(
                "Seven semitones is a **perfect 5th**: open and steady, neither bright nor dark. It's the sound of a power chord. Play C, then G.",
                keyboard: KeyboardIllustration(highlighted: [60]),
                sound: [60, 67],
                task: .playInOrder([60, 67])
            ),
            LessonStep(
                "Five semitones is a **perfect 4th**: nearly as open, but it wants to move on. Play C, then F.",
                keyboard: KeyboardIllustration(highlighted: [60]),
                sound: [60, 65],
                task: .playInOrder([60, 65])
            ),
            LessonStep(
                "The same distance from another key sounds the same, only higher. This starts on F. Which of the four is it? Play both notes.",
                keyboard: KeyboardIllustration(highlighted: [65]),
                sound: [65, 69],
                task: .playInOrder([65, 69])
            ),
            LessonStep(
                "Intervals go **down** too. This is a perfect 5th down from G. Play both notes.",
                keyboard: KeyboardIllustration(highlighted: [67]),
                sound: [67, 60],
                task: .playInOrder([67, 60])
            ),
            LessonStep(
                "To find a melody by ear, you hear each move as an interval from the note before. In a **piano roll**, an interval is a number of rows: count them once, and you know how far to move the next note. In Practice, choose **Intervals**: the first key is marked, and you play both notes."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: [60], labels: [60: "C", 63: "3", 64: "4", 65: "5", 67: "7"]),
            [
                "Minor 3rd": "**3** semitones. Darker.",
                "Major 3rd": "**4** semitones. Bright and warm.",
                "Perfect 4th": "**5** semitones. Open, and wants to move on.",
                "Perfect 5th": "**7** semitones. Open and steady: a power chord.",
                "Anywhere": "The same number of semitones sounds the same from every key.",
                "Piano roll": "An interval is a number of rows up or down.",
            ]
        )
    )

    public static let majorOrMinor = Lesson(
        id: "playBack.chords",
        title: "Major or Minor by Ear",
        summary: "One note in the middle makes the difference.",
        audiences: [.improvising, .production],
        steps: [
            LessonStep(
                "A **major chord** sounds bright. Here are its notes one at a time, from the lowest, the **root**: C, E, G. Play all three.",
                keyboard: KeyboardIllustration(highlighted: [60]),
                sound: [60, 64, 67],
                task: .playEach([60, 64, 67])
            ),
            LessonStep(
                "A **minor chord** sounds darker. Only the middle note changes: it's **one semitone lower**. Play C, E♭ and G.",
                keyboard: KeyboardIllustration(highlighted: [60]),
                sound: [60, 63, 67],
                task: .playEach([60, 63, 67])
            ),
            LessonStep(
                "So listen for the **middle note**. The outer two are the same in both: a perfect 5th apart. Hear major, then minor.",
                keyboard: KeyboardIllustration(highlighted: [60, 67]),
                sound: [60, 64, 67, 60, 63, 67]
            ),
            LessonStep(
                "Bright or dark? The root is F. Play the three notes you hear.",
                keyboard: KeyboardIllustration(highlighted: [65]),
                sound: [65, 68, 72],
                task: .playEach([65, 68, 72])
            ),
            LessonStep(
                "And this one? The root is G.",
                keyboard: KeyboardIllustration(highlighted: [67]),
                sound: [67, 71, 74],
                task: .playEach([67, 71, 74])
            ),
            LessonStep(
                "When you jam, find the **bass note** first: it's most often the root. Then try the middle note above it: four semitones up for major, three for minor. One of them fits. In Practice, choose **Chords**: the notes sound together, and the root is marked."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: [60, 67], labels: [60: "root", 63: "minor", 64: "major", 67: "5th"]),
            [
                "Major": "**Bright.** Middle note 4 semitones above the root.",
                "Minor": "**Darker.** Middle note 3 semitones above the root.",
                "Outer notes": "The same in both: a perfect 5th, 7 semitones.",
                "By ear": "Find the bass note, then try both middle notes. One fits.",
            ]
        )
    )

    public static let tunes = Lesson(
        id: "playBack.melodies",
        title: "Playing a Tune Back",
        summary: "First note, direction, step or leap.",
        audiences: [.improvising],
        steps: [
            LessonStep(
                "To play back a tune, find its **first note**, then follow the moves: **up or down**, a **step** or a **leap**? This one starts on C and goes up by step.",
                keyboard: KeyboardIllustration(highlighted: [60]),
                sound: [60, 62, 64],
                task: .playInOrder([60, 62, 64])
            ),
            LessonStep(
                "This one starts on G and goes the other way.",
                keyboard: KeyboardIllustration(highlighted: [67]),
                sound: [67, 65, 64],
                task: .playInOrder([67, 65, 64])
            ),
            LessonStep(
                "Now with a **leap**: you skip over a key or more. It starts on C, leaps up, then takes a step.",
                keyboard: KeyboardIllustration(highlighted: [60]),
                sound: [60, 64, 65],
                task: .playInOrder([60, 64, 65])
            ),
            LessonStep(
                "**Sing or hum it** before you play. If you can hum it, you've already heard it right; what's left is finding the keys. This starts on E.",
                keyboard: KeyboardIllustration(highlighted: [64]),
                sound: [64, 62, 60, 67],
                task: .playInOrder([64, 62, 60, 67])
            ),
            LessonStep(
                "Listen for **home**, the note where a tune comes to rest. When you know it's C, you can hear where every other note lies. No key marked this time: it starts on G and comes home.",
                sound: [67, 64, 62, 60],
                task: .playInOrder([67, 64, 62, 60])
            ),
            LessonStep(
                "Work out tunes you know in the same way, a few notes at a time. Then change a note or two: that's how **improvising** begins. In Practice, choose **Melodies**. C plays first, then the melody."
            ),
        ],
        cheatSheet: CheatSheet(
            keyboard: KeyboardIllustration(highlighted: [60], labels: [60: "home", 62: "D", 64: "E", 65: "F", 67: "G"]),
            [
                "First note": "Find it before anything else.",
                "Each move": "Up or down? A step to the next key, or a leap?",
                "Hum it": "What you can hum, you've heard right.",
                "Home": "The note where the tune comes to rest.",
                "A few at a time": "Three or four notes, then the next ones.",
            ]
        )
    )
}
