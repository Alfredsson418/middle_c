/// Lessons for the Note Identification section, in order.
public enum NoteIdentificationLessons {
    public static let all: [Lesson] = [theStaff, bassClef, trebleClef, ledgerLines, grandStaff, sharpsAndFlats]

    typealias Note = StaffIllustration.Note
    private static let line = StaffPositionName.line
    private static let space = StaffPositionName.space

    /// Before any clef: lines, spaces, counting from the bottom, and higher on the staff = higher in pitch.
    public static let theStaff = Lesson(
        id: "noteID.staff",
        title: "The Staff",
        summary: "Five lines, four spaces, and which way is up.",
        offersPractice: false,
        steps: [
            LessonStep(
                "Music is written on a **staff**: five horizontal lines, with four spaces between them.",
                staff: StaffIllustration()
            ),
            LessonStep(
                "The lines are counted from the **bottom** up. The bottom line is the 1st line; the top line is the 5th.",
                staff: StaffIllustration(positionLabels: Dictionary(uniqueKeysWithValues: (1...5).map { (line($0), "\($0)") }))
            ),
            LessonStep(
                "The spaces are counted the same way, from the 1st space at the bottom to the 4th at the top.",
                staff: StaffIllustration(positionLabels: Dictionary(uniqueKeysWithValues: (1...4).map { (space($0), "\($0)") }))
            ),
            LessonStep("Your turn: click the **2nd line**.", staff: StaffIllustration(), task: .clickStaff(position: line(2))),
            LessonStep("Now click the **3rd space**.", staff: StaffIllustration(), task: .clickStaff(position: space(3))),
            LessonStep(
                "A note sits either **on a line**, with the line running through its middle, or **in a space**, between two lines.",
                staff: StaffIllustration(notes: [Note(line(2), label: "Line"), Note(space(3), label: "Space")],
                                         highlighted: [line(2), space(3)])
            ),
            LessonStep(
                "The higher a note sits on the staff, the **higher it sounds**. Each step up, from a line to the space above or from a space to the line above, is the next note up.",
                staff: StaffIllustration(notes: (0...8).map { Note($0) }),
                sound: [64, 65, 67, 69, 71, 72, 74, 76, 77]
            ),
            LessonStep(
                "Notes can also go above or below the staff. Short extra lines, called **ledger lines**, extend the staff for them.",
                staff: StaffIllustration(notes: [Note(-2), Note(-1), Note(9), Note(10)])
            ),
            LessonStep("Click the **space just above the 4th line**.", staff: StaffIllustration(),
                       task: .clickStaff(position: line(4) + 1)),
            LessonStep("And the **1st line**, at the bottom.", staff: StaffIllustration(), task: .clickStaff(position: line(1))),
            LessonStep(
                "So far the notes have no names. A **clef** at the start of the staff fixes which note each line and space stands for. That's the next lesson: the bass clef.",
                staff: StaffIllustration(clef: .bass)
            ),
        ]
    )

    // MARK: Clefs

    public static let bassClef = Lesson(
        id: "noteID.bassClef",
        title: "The Bass Clef",
        summary: "The F line, and naming every line and space from it.",
        steps: [
            LessonStep(
                "The **bass clef** is also called the **F clef**. Its two dots sit either side of the 4th line, and that line is **F**: the F just below middle C (F3).",
                staff: StaffIllustration(clef: .bass, notes: [note("F3", .bass, "F")], highlighted: [line(4)]),
                sound: [key("F3")]
            ),
            LessonStep(
                "Find the note on the F line on your keyboard: the F just below middle C. Play it.",
                staff: StaffIllustration(clef: .bass, notes: [note("F3", .bass)]),
                task: .play([key("F3")])
            ),
            LessonStep(
                "Each step down from F goes back one letter: the space below is **E**, the line below that is **D**, then **C**, **B**, **A**, and the bottom line is **G**.",
                staff: StaffIllustration(clef: .bass, notes: ["F3", "E3", "D3", "C3", "B2", "A2", "G2"].map { note($0, .bass, letter($0)) }),
                sound: ["F3", "E3", "D3", "C3", "B2", "A2", "G2"].map(key)
            ),
            LessonStep(
                "The lines from the bottom up are **G B D F A**: \"**G**ood **B**oys **D**o **F**ine **A**lways\".",
                staff: StaffIllustration(clef: .bass, notes: ["G2", "B2", "D3", "F3", "A3"].map { note($0, .bass, letter($0)) },
                                         highlighted: Set((1...5).map(line)))
            ),
            LessonStep(
                "The spaces are **A C E G**: \"**A**ll **C**ows **E**at **G**rass\".",
                staff: StaffIllustration(clef: .bass, notes: ["A2", "C3", "E3", "G3"].map { note($0, .bass, letter($0)) },
                                         highlighted: Set((1...4).map(space)))
            ),
            LessonStep("Play this note: the bottom line.", staff: StaffIllustration(clef: .bass, notes: [note("G2", .bass)]),
                       task: .play([key("G2")])),
            LessonStep("This one is in the 2nd space.", staff: StaffIllustration(clef: .bass, notes: [note("C3", .bass)]),
                       task: .play([key("C3")])),
            LessonStep("The top line.", staff: StaffIllustration(clef: .bass, notes: [note("A3", .bass)]),
                       task: .play([key("A3")])),
            LessonStep("The middle line. Count down from F, or up from the bottom line.",
                       staff: StaffIllustration(clef: .bass, notes: [note("D3", .bass)]), task: .play([key("D3")])),
            LessonStep(
                "Above the top line (A) comes the space B, and then **middle C**, on a ledger line just above the bass staff. Play middle C.",
                staff: StaffIllustration(clef: .bass, notes: [note("A3", .bass, "A"), note("B3", .bass, "B"), note("C4", .bass, "Middle C")]),
                task: .play([key("C4")])
            ),
            LessonStep(
                "That's the bass clef: the left hand's staff in piano music, and where bass lines are written. Practice draws notes on it at random; start with **Landmarks** or **Lines Only** under Notes if all of them at once is too much.",
                staff: StaffIllustration(clef: .bass, notes: ["C2", "C3", "F3", "C4"].map { note($0, .bass, letter($0)) })
            ),
        ]
    )

    public static let trebleClef = Lesson(
        id: "noteID.trebleClef",
        title: "The Treble Clef",
        summary: "The G line, and the lines and spaces above middle C.",
        steps: [
            LessonStep(
                "The **treble clef** is the **G clef**. Its curl wraps around the 2nd line, and that line is **G**: the G just above middle C (G4).",
                staff: StaffIllustration(clef: .treble, notes: [note("G4", .treble, "G")], highlighted: [line(2)]),
                sound: [key("G4")]
            ),
            LessonStep("Play the G on the G line.", staff: StaffIllustration(clef: .treble, notes: [note("G4", .treble)]),
                       task: .play([key("G4")])),
            LessonStep(
                "The lines from the bottom up are **E G B D F**: \"**E**very **G**ood **B**oy **D**oes **F**ine\".",
                staff: StaffIllustration(clef: .treble, notes: ["E4", "G4", "B4", "D5", "F5"].map { note($0, .treble, letter($0)) },
                                         highlighted: Set((1...5).map(line)))
            ),
            LessonStep(
                "The spaces spell **F A C E**, from the bottom up.",
                staff: StaffIllustration(clef: .treble, notes: ["F4", "A4", "C5", "E5"].map { note($0, .treble, letter($0)) },
                                         highlighted: Set((1...4).map(space)))
            ),
            LessonStep("Play this note: the bottom line.", staff: StaffIllustration(clef: .treble, notes: [note("E4", .treble)]),
                       task: .play([key("E4")])),
            LessonStep("The 3rd space.", staff: StaffIllustration(clef: .treble, notes: [note("C5", .treble)]),
                       task: .play([key("C5")])),
            LessonStep("The top line.", staff: StaffIllustration(clef: .treble, notes: [note("F5", .treble)]),
                       task: .play([key("F5")])),
            LessonStep(
                "Step down from the bottom line, E: **D** hangs below the staff, and **middle C** sits on a ledger line. It's the same key as the C above the bass staff. Play it.",
                staff: StaffIllustration(clef: .treble, notes: [note("E4", .treble, "E"), note("D4", .treble, "D"), note("C4", .treble, "Middle C")]),
                task: .play([key("C4")])
            ),
        ]
    )

    // MARK: Beyond the staff

    public static let ledgerLines = Lesson(
        id: "noteID.ledgerLines",
        title: "Ledger Lines",
        summary: "Reading notes above and below the staff.",
        steps: [
            LessonStep(
                "Ledger lines carry on the pattern of the staff: line, space, line. Every step is still the next letter. Above the bass staff: **B** in the space, **C** on the first ledger line, **D** above it, **E** on the second.",
                staff: StaffIllustration(clef: .bass, notes: ["A3", "B3", "C4", "D4", "E4"].map { note($0, .bass, letter($0)) }),
                sound: ["A3", "B3", "C4", "D4", "E4"].map(key)
            ),
            LessonStep(
                "Below the bass staff, going down from the bottom-line G: **F** hangs below the staff, **E** is on the first ledger line, then **D**, and **C** on the second ledger line.",
                staff: StaffIllustration(clef: .bass, notes: ["G2", "F2", "E2", "D2", "C2"].map { note($0, .bass, letter($0)) }),
                sound: ["G2", "F2", "E2", "D2", "C2"].map(key)
            ),
            LessonStep("Play this one. Count down from the bottom line.", staff: StaffIllustration(clef: .bass, notes: [note("E2", .bass)]),
                       task: .play([key("E2")])),
            LessonStep("Two ledger lines below the bass staff.", staff: StaffIllustration(clef: .bass, notes: [note("C2", .bass)]),
                       task: .play([key("C2")])),
            LessonStep("Two ledger lines above the bass staff.", staff: StaffIllustration(clef: .bass, notes: [note("E4", .bass)]),
                       task: .play([key("E4")])),
            LessonStep(
                "The treble staff works the same way. Above it: **G** above the top line, **A** on the first ledger line, then **B**, and **C** on the second.",
                staff: StaffIllustration(clef: .treble, notes: ["F5", "G5", "A5", "B5", "C6"].map { note($0, .treble, letter($0)) }),
                sound: ["F5", "G5", "A5", "B5", "C6"].map(key)
            ),
            LessonStep("Play this one.", staff: StaffIllustration(clef: .treble, notes: [note("A5", .treble)]),
                       task: .play([key("A5")])),
            LessonStep("And one below the treble staff: two ledger lines down.", staff: StaffIllustration(clef: .treble, notes: [note("A3", .treble)]),
                       task: .play([key("A3")])),
        ]
    )

    public static let grandStaff = Lesson(
        id: "noteID.grandStaff",
        title: "The Grand Staff and Landmarks",
        summary: "Both clefs together, and the anchor notes to read from.",
        steps: [
            LessonStep(
                "Piano music uses the **grand staff**: a treble staff for the right hand above a bass staff for the left, joined by a brace. **Middle C** sits between them, on a ledger line of either staff.",
                grandStaff: GrandStaffIllustration(note: .middleC, clef: .treble),
                sound: [key("C4")]
            ),
            LessonStep(
                "Reading every note from scratch is slow. **Landmarks** are a few notes you know instantly; read the others as steps from the nearest one. In the bass: **C2** two ledger lines below, **C3** in the 2nd space, **F3** on the F line, and middle C.",
                staff: StaffIllustration(clef: .bass, notes: ["C2", "C3", "F3", "C4"].map { note($0, .bass, $0) }),
                sound: ["C2", "C3", "F3", "C4"].map(key)
            ),
            LessonStep(
                "Play all four bass landmarks, in any order. You'll need the lower part of the keyboard for C2.",
                staff: StaffIllustration(clef: .bass, notes: ["C2", "C3", "F3", "C4"].map { note($0, .bass) }),
                task: .playEach(Set(["C2", "C3", "F3", "C4"].map(key)))
            ),
            LessonStep(
                "In the treble: middle C, **G4** on the G line, **C5** in the 3rd space, and **C6** two ledger lines above.",
                staff: StaffIllustration(clef: .treble, notes: ["C4", "G4", "C5", "C6"].map { note($0, .treble, $0) }),
                sound: ["C4", "G4", "C5", "C6"].map(key)
            ),
            LessonStep(
                "Play the treble landmarks.",
                staff: StaffIllustration(clef: .treble, notes: ["C4", "G4", "C5", "C6"].map { note($0, .treble) }),
                task: .playEach(Set(["C4", "G4", "C5", "C6"].map(key)))
            ),
            LessonStep(
                "Now use them. This note is one step above a landmark: which one, and so which note?",
                staff: StaffIllustration(clef: .bass, notes: [note("G3", .bass)]),
                task: .play([key("G3")])
            ),
            LessonStep(
                "And this one is a step below a treble landmark.",
                staff: StaffIllustration(clef: .treble, notes: [note("B4", .treble)]),
                task: .play([key("B4")])
            ),
            LessonStep(
                "Practice can ask only the landmarks: choose **Landmarks** in the Notes menu on the Practice screen. Once they're instant, switch back to All Notes.",
                grandStaff: GrandStaffIllustration(note: SpelledPitch(.f, octave: 3), clef: .bass)
            ),
        ]
    )

    public static let sharpsAndFlats = Lesson(
        id: "noteID.sharpsAndFlats",
        title: "Sharps and Flats",
        summary: "Accidentals: one key up or down.",
        steps: [
            LessonStep(
                "A **sharp** (♯) before a note raises it to the very next key up, usually a black key. This is **F♯**: the black key just right of F.",
                staff: StaffIllustration(clef: .bass, notes: [note("F3", .bass, "F"), note("F#3", .bass, "F♯")]),
                keyboard: KeyboardIllustration(highlighted: [key("F3"), key("F#3")], labels: [key("F3"): "F", key("F#3"): "F♯"]),
                sound: [key("F3"), key("F#3")]
            ),
            LessonStep("Play F♯.", staff: StaffIllustration(clef: .bass, notes: [note("F#3", .bass)]), task: .play([key("F#3")])),
            LessonStep(
                "A **flat** (♭) lowers a note to the very next key down. This is **B♭**: the black key just left of B.",
                staff: StaffIllustration(clef: .bass, notes: [note("B2", .bass, "B"), note("Bb2", .bass, "B♭")]),
                keyboard: KeyboardIllustration(highlighted: [key("B2"), key("Bb2")], labels: [key("B2"): "B", key("Bb2"): "B♭"]),
                sound: [key("B2"), key("Bb2")]
            ),
            LessonStep("Play B♭.", staff: StaffIllustration(clef: .bass, notes: [note("Bb2", .bass)]), task: .play([key("Bb2")])),
            LessonStep(
                "The accidental is written on the same line or space as its note, just in front of it. Read the note first, then move one key.",
                staff: StaffIllustration(clef: .bass, notes: [note("C#3", .bass)]),
                task: .play([key("C#3")])
            ),
            LessonStep(
                "One black key has two names: **F♯** and **G♭** are the same key, written on different lines. Which name is used depends on the music around it.",
                staff: StaffIllustration(clef: .bass, notes: [note("F#3", .bass, "F♯"), note("Gb3", .bass, "G♭")]),
                keyboard: KeyboardIllustration(highlighted: [key("F#3")], labels: [key("F#3"): "F♯\nG♭"]),
                task: .play([key("Gb3")])
            ),
            LessonStep(
                "Where there's no black key in between, a sharp or flat lands on a white key: **E♯** is F, and **C♭** is B. They're rare; Practice leaves them out unless you switch them on.",
                staff: StaffIllustration(clef: .bass, notes: [note("E#3", .bass, "E♯"), note("F3", .bass, "F")]),
                keyboard: KeyboardIllustration(highlighted: [key("F3")], labels: [key("F3"): "F\nE♯"])
            ),
            LessonStep(
                "One more: a flat in the treble.",
                staff: StaffIllustration(clef: .treble, notes: [note("Eb5", .treble)]),
                task: .play([key("Eb5")])
            ),
            LessonStep(
                "To practise them, switch on **Accidentals** in the Practice toolbar.",
                staff: StaffIllustration(clef: .bass, notes: [note("F#3", .bass, "F♯"), note("Bb2", .bass, "B♭"), note("C#3", .bass, "C♯"), note("Ab2", .bass, "A♭")])
            ),
        ]
    )
}

// MARK: Content helpers

/// A note written by name ("F#3", scientific octaves) on a clef: its staff position, accidental and label.
func note(_ name: String, _ clef: Clef, _ label: String? = nil) -> StaffIllustration.Note {
    let pitch = SpelledPitch(name)!
    return StaffIllustration.Note(clef.staffPosition(of: pitch), pitch.accidental, label: label)
}

/// The MIDI key for a note name.
func key(_ name: String) -> Int {
    SpelledPitch(name)!.midiNumber
}

/// The letter of a note name, for labels.
func letter(_ name: String) -> String {
    String(name.prefix(1))
}
