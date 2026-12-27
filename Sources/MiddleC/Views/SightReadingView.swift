import MiddleCCore
import SwiftUI

/// Sight-Reading Phrases: a short melody in a key, played in order at your own pace. A cursor shows the next note;
/// a wrong key marks that note red and the cursor waits for the right one.
struct SightReadingPracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(SightReadingController.self) private var quiz

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                if let item = quiz.session.currentItem {
                    PhraseStaff(item: item, played: played, isFinished: quiz.lastAttempt != nil)
                        .frame(maxWidth: 760, maxHeight: 260)
                }
                PhraseFeedbackRow()
                    .frame(height: 64)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeOut(duration: 0.15), value: quiz.lastAttempt)

            Divider()

            PhraseKeyboard()
                .frame(height: 130)
                .padding(12)
        }
        .navigationTitle("Sight-Reading Phrases")
        .navigationSubtitle(sessionSummary)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Clef", selection: $settings.value.sightReading.clef) {
                    ForEach(Clef.allCases, id: \.self) { Text($0.title) }
                }
                .pickerStyle(.segmented)
                .fixedSize()
                .help("Which clef to read")
            }
            if let fake = input.fake {
                ToolbarItem {
                    Menu("Debug", systemImage: "ladybug") {
                        Button("Answer Correctly") { debugAnswer(fake, correct: true) }
                            .keyboardShortcut("1", modifiers: .command)
                        Button("Answer With a Mistake") { debugAnswer(fake, correct: false) }
                            .keyboardShortcut("2", modifiers: .command)
                    }
                    .help("Fake input (debug mode)")
                }
            }
            ToolbarItem {
                Button("Skip", systemImage: "forward") { quiz.skip() }
                    .keyboardShortcut(.return, modifiers: [])
                    .help("Skip to the next phrase (Return)")
            }
            ToolbarItem {
                Button("New Session", systemImage: "arrow.counterclockwise") { quiz.resetSession() }
                    .help("Reset session score")
            }
        }
        .onAppear { quiz.activate() }
        .onDisappear { quiz.deactivate() }
        // The range and keys come from other modes' settings, so any change may matter.
        .onChange(of: settings.value) { quiz.settingsChanged() }
    }

    private var played: [Int] { quiz.session.judge?.played ?? [] }

    private var sessionSummary: String {
        let session = quiz.session
        guard let accuracy = session.accuracy else { return "Play the phrase, at your own pace" }
        return "\(session.correctCount) of \(session.attempts.count) without a mistake (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"
    }

    /// With a mistake: a half step too high before the third note.
    private func debugAnswer(_ fake: FakeInputSource, correct: Bool) {
        guard let item = quiz.session.currentItem else { return }
        var notes = item.pitches.compactMap(\.midiNote)
        if !correct { notes.insert(notes[2] &+ 1, at: 2) }
        notes.forEach { fake.tap($0) }
    }
}

/// The phrase on its staff: played notes green, missed ones red, and the cursor on the next.
struct PhraseStaff: View {
    let item: PhraseItem
    let played: [Int]
    let isFinished: Bool

    var body: some View {
        let marks = item.marks(played: played)
        StaffView(kind: .single(item.clef),
                  events: zip(item.pitches, marks).map { pitch, mark in
                      let color = Self.color(mark)
                      return StaffEvent(clef: item.clef, notes: [StaffNote(pitch: pitch, color: color)], color: color)
                  },
                  cursor: isFinished ? nil : item.nextIndex(played: played),
                  key: item.key)
    }

    static func color(_ mark: PhraseItem.Mark?) -> Color {
        switch mark {
        case .right: .green
        case .missed: .red
        case nil: .primary
        }
    }
}

/// Before the answer: the key. After: the notes' names, and how many keys were wrong.
private struct PhraseFeedbackRow: View {
    @Environment(SightReadingController.self) private var quiz
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        VStack(spacing: 4) {
            if let attempt = quiz.lastAttempt {
                let marks = attempt.item.marks(played: attempt.playedNotes.map(Int.init))
                HStack(spacing: 14) {
                    ForEach(Array(zip(attempt.item.pitches, marks).enumerated()), id: \.offset) { _, note in
                        Text(note.0.name(settings.value.octaveNaming)).foregroundStyle(PhraseStaff.color(note.1))
                    }
                }
                .font(.title2.weight(.semibold))
                Text(attempt.isCorrect ? " " : "\(attempt.mistakes) wrong \(attempt.mistakes == 1 ? "note" : "notes") along the way")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            } else if let item = quiz.session.currentItem {
                Text("\(item.key.majorTonic.description) major")
                    .font(.title3)
                    .foregroundStyle(.tertiary)
            }
        }
    }
}

/// A wrong key is red until the right one is played. Afterwards the keys of missed notes are green.
private struct PhraseKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(SightReadingController.self) private var quiz

    var body: some View {
        let typing = input.musicalTyping
        let range = settings.value.phraseRange
        PianoKeyboardView(
            range: PianoLayout.displayRange(covering: [range.low.midiNumber...range.high.midiNumber]
                                                + (typing.isEnabled ? [typing.keyboard.playableRange] : []),
                                            minimumOctaves: 3),
            heldNotes: input.heldNotes,
            marks: marks,
            keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
            naming: settings.value.octaveNaming,
            noteNames: .cOnly,
            input: input.onScreen
        )
    }

    private var marks: [UInt8: Color] {
        if let attempt = quiz.lastAttempt {
            let results = attempt.item.marks(played: attempt.playedNotes.map(Int.init))
            let missed = zip(attempt.item.pitches, results).filter { $0.1 == .missed }.compactMap(\.0.midiNote)
            return Dictionary(missed.map { ($0, Color.green) }, uniquingKeysWith: { first, _ in first })
        }
        if let step = quiz.session.lastStep, !step.correct, let key = UInt8(exactly: step.note) { return [key: .red] }
        return [:]
    }
}
