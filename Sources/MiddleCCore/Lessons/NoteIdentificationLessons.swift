/// Lessons for the Note Identification section, in order.
public enum NoteIdentificationLessons {
    public static let all: [Lesson] = [theStaff]

    typealias Note = StaffIllustration.Note
    private static let line = StaffPositionName.line
    private static let space = StaffPositionName.space

    /// Before any clef: lines, spaces, counting from the bottom, and higher on the staff = higher in pitch.
    public static let theStaff = Lesson(
        id: "noteID.staff",
        title: "The Staff",
        summary: "Five lines, four spaces, and which way is up.",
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
                staff: StaffIllustration(notes: (0...8).map { Note($0) },
                                         sound: [64, 65, 67, 69, 71, 72, 74, 76, 77])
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
}
