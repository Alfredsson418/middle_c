import MiddleCCore
import SwiftUI

/// The quiz: a note on the staff, answered on the piano or with Musical Typing.
struct PracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(QuizController.self) private var quiz

    private var staffKind: StaffKind {
        switch settings.value.clefSetting {
        case .treble: .single(.treble)
        case .bass: .single(.bass)
        case .grand: .grand
        }
    }

    private var noteColor: Color {
        guard let attempt = quiz.lastAttempt else { return .primary }
        return attempt.isCorrect ? .green : .red
    }

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            StaffView(kind: staffKind, note: quiz.session.currentItem, noteColor: noteColor)
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(.easeOut(duration: 0.15), value: quiz.lastAttempt != nil)

            FeedbackRow(attempt: quiz.lastAttempt, naming: settings.value.octaveNaming,
                        acceptAnyOctave: settings.value.acceptAnyOctave,
                        emptyPick: settings.value.noteSetIsEmpty)
                .frame(height: 44)
                .padding(.bottom, 8)

            Divider()

            PracticeKeyboard()
                .frame(height: 120)
                .padding(12)
        }
        .navigationTitle("Note Identification")
        .navigationSubtitle(sessionSummary)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Staff", selection: $settings.value.clefSetting) {
                    ForEach(ClefSetting.allCases, id: \.self) { Text($0.title) }
                }
                .pickerStyle(.segmented)
                .fixedSize()
            }
            ToolbarItem {
                Picker("Notes", systemImage: "scope", selection: $settings.value.noteSet) {
                    ForEach(NoteSet.allCases, id: \.self) { Text($0.title) }
                }
                .pickerStyle(.menu)
                .help(NoteSetDescription.text(for: settings.value))
            }
            ToolbarItem {
                Toggle("Accidentals", systemImage: "number", isOn: $settings.value.includeAccidentals)
                    .help("Include sharps and flats")
            }
            ToolbarItem {
                Toggle("Any Octave", systemImage: "arrow.up.arrow.down", isOn: $settings.value.acceptAnyOctave)
                    .help("Accept the right note in any octave (F5 and F6 both count for F5)")
            }
            if let fake = input.fake {
                ToolbarItem {
                    Menu("Debug", systemImage: "ladybug") {
                        Button("Answer Correctly") { debugAnswer(fake, correct: true) }
                            .keyboardShortcut("1", modifiers: .command)
                        Button("Answer Wrong") { debugAnswer(fake, correct: false) }
                            .keyboardShortcut("2", modifiers: .command)
                    }
                    .help("Fake input (debug mode)")
                }
            }
            ToolbarItem {
                Button("Skip", systemImage: "forward") { quiz.skip() }
                    .keyboardShortcut(.return, modifiers: [])
                    .help("Skip to the next note (Return)")
            }
            ToolbarItem {
                Button("New Session", systemImage: "arrow.counterclockwise") { quiz.resetSession() }
                    .help("Reset session score")
            }
        }
        .onAppear { quiz.activate() }
        .onDisappear { quiz.deactivate() }
        .onChange(of: settings.value) { quiz.settingsChanged() }
    }

    private var sessionSummary: String {
        let session = quiz.session
        guard let accuracy = session.accuracy else { return "Play the note you see" }
        var parts = ["\(session.correctCount) of \(session.attempts.count) correct (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"]
        if let time = session.averageCorrectResponseTime {
            parts.append("avg \(time.formatted(.units(allowed: [.seconds], fractionalPart: .show(length: 1))))")
        }
        return parts.joined(separator: " · ")
    }

    private func debugAnswer(_ fake: FakeInputSource, correct: Bool) {
        guard let target = quiz.session.currentItem?.pitch.midiNumber else { return }
        fake.tap(UInt8(clamping: correct ? target : target + 1))
    }
}

/// Result line under the staff. Fixed height, so the staff doesn't jump when feedback appears.
private struct FeedbackRow: View {
    let attempt: QuizSession.Attempt?
    let naming: OctaveNaming
    let acceptAnyOctave: Bool
    /// The custom pick has nothing on this staff, so every note in range is being asked.
    let emptyPick: Bool

    var body: some View {
        Group {
            if let attempt {
                if attempt.isCorrect {
                    Label(attempt.item.pitch.name(naming), systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                } else {
                    HStack(spacing: 8) {
                        Label(attempt.item.pitch.name(naming), systemImage: "xmark.circle.fill")
                            .foregroundStyle(.red)
                        Text("You played \(attempt.playedName(naming))")
                            .foregroundStyle(.secondary)
                    }
                }
            } else if emptyPick {
                Text("No notes picked for this staff: practising all notes")
                    .foregroundStyle(.tertiary)
            } else {
                Text(acceptAnyOctave ? "Play this note in any octave" : "Play this note, or click it on the keyboard below")
                    .foregroundStyle(.tertiary)
            }
        }
        .font(.title2.weight(.medium))
        .contentTransition(.opacity)
        .animation(.easeOut(duration: 0.15), value: attempt)
    }
}

/// The piano under the staff: held keys, Musical Typing caps, and after an answer, the correct key in green
/// (and a wrong key in red).
private struct PracticeKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(QuizController.self) private var quiz

    var body: some View {
        let typing = input.musicalTyping
        let value = settings.value
        PianoKeyboardView(
            range: PianoLayout.displayRange(covering: practiceRanges + (typing.isEnabled ? [typing.keyboard.playableRange] : [])),
            heldNotes: input.heldNotes,
            marks: marks,
            keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
            naming: value.octaveNaming,
            input: input.onScreen
        )
    }

    private var practiceRanges: [ClosedRange<Int>] {
        let midis = settings.value.candidates().map(\.pitch.midiNumber)
        guard let low = midis.min(), let high = midis.max() else { return [] }
        return [low...high]
    }

    private var marks: [UInt8: Color] {
        guard let attempt = quiz.lastAttempt, let target = attempt.item.pitch.midiNote else { return [:] }
        var marks: [UInt8: Color] = [target: .green]
        marks[attempt.played] = attempt.isCorrect ? .green : .red
        return marks
    }
}
