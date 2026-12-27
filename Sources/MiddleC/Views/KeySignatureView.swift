import MiddleCCore
import SwiftUI

/// Key Signatures: a signature, and either name its key (play the key note, any octave) or read a note in it
/// (play it as the key makes it, at the written pitch). One key answers both.
struct KeySignaturePracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(KeySignatureController.self) private var quiz

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                KeySignaturePrompt()
                KeySignatureFeedbackRow()
                    .frame(height: 64)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeOut(duration: 0.15), value: quiz.lastAttempt)

            Divider()

            KeySignatureKeyboard()
                .frame(height: 130)
                .padding(12)
        }
        .navigationTitle("Key Signatures")
        .navigationSubtitle(sessionSummary)
        .toolbar {
            if !hasFixedSetup {
                ToolbarItem {
                    KeySignatureChoiceMenu(settings: $settings.value.keySignatures)
                }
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
                    .help("Skip to the next one (Return)")
            }
            ToolbarItem {
                Button("New Session", systemImage: "arrow.counterclockwise") { quiz.resetSession() }
                    .help("Reset session score")
            }
        }
        .onAppear { quiz.activate() }
        .onDisappear { quiz.deactivate() }
        .onChange(of: settings.value.keySignatures) { quiz.settingsChanged() }
    }

    private var sessionSummary: String {
        let session = quiz.session
        guard let accuracy = session.accuracy else { return "Name the key, or read the note" }
        var parts = ["\(session.correctCount) of \(session.attempts.count) correct (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"]
        if let time = session.averageCorrectResponseTime {
            parts.append("avg \(time.formatted(.units(allowed: [.seconds], fractionalPart: .show(length: 1))))")
        }
        return parts.joined(separator: " · ")
    }

    /// Wrong: the natural note, a half step off the key's sharp or flat (the mistake this mode is about).
    private func debugAnswer(_ fake: FakeInputSource, correct: Bool) {
        guard let target = quiz.session.currentItem?.pitch.midiNumber else { return }
        fake.tap(UInt8(clamping: correct ? target : target + 1))
    }
}

/// Which signatures and exercises.
struct KeySignatureChoiceMenu: View {
    @Binding var settings: KeySignatureSettings

    var body: some View {
        Menu("Keys", systemImage: "slider.horizontal.3") {
            Section("Exercises") {
                ForEach(KeySignatureTaskKind.allCases, id: \.self) { task in
                    Toggle(task.title, isOn: ChordChoiceMenu.binding(task, in: $settings.tasks))
                }
            }
            Section("Name As") {
                ForEach(KeyQuality.allCases, id: \.self) { quality in
                    Toggle(quality.title.capitalizedFirst, isOn: ChordChoiceMenu.binding(quality, in: $settings.qualities))
                }
            }
            Section {
                Picker("Sharps or Flats", selection: $settings.maxAccidentals) {
                    ForEach(Array(KeySignatureSettings.accidentalRange), id: \.self) { Text("Up to \($0)") }
                }
                Picker("Staff", selection: $settings.clef) {
                    ForEach(ClefSetting.allCases, id: \.self) { Text($0.title) }
                }
                Toggle("Only Notes the Key Changes", isOn: $settings.alteredNotesOnly)
            }
        }
        .help("Choose which keys and exercises to practise")
    }
}

/// The question, and the signature on its staff (with the note to read). Green or red after the answer.
private struct KeySignaturePrompt: View {
    @Environment(KeySignatureController.self) private var quiz
    @Environment(SettingsStore.self) private var settings

    private var color: Color {
        guard let attempt = quiz.lastAttempt else { return .primary }
        return attempt.isCorrect ? .green : .red
    }

    var body: some View {
        if let item = quiz.session.currentItem {
            VStack(spacing: 4) {
                Text(item.question)
                    .font(.title.weight(.semibold))
                    .foregroundStyle(quiz.lastAttempt == nil ? Color.primary : color)
                StaffView(kind: kind(for: item), events: events(for: item), key: item.key)
                    .frame(maxWidth: 560, maxHeight: settings.value.keySignatures.clef == .grand ? 300 : 220)
            }
        }
    }

    /// The practice staff: a grand staff when both clefs are chosen, otherwise the note's (or the setting's) clef.
    private func kind(for item: KeySignatureItem) -> StaffKind {
        let setting = settings.value.keySignatures.clef
        if setting == .grand { return .grand }
        return .single(item.clef ?? setting.clefs[0])
    }

    private func events(for item: KeySignatureItem) -> [StaffEvent] {
        guard case .read(let pitch, let clef) = item.task else { return [] }
        return [StaffEvent(clef: clef, notes: [StaffNote(pitch: pitch, color: color)], color: color)]
    }
}

/// Before the answer: how to play it. After: the key and its sharps or flats, or the note; what was played if
/// it was wrong.
private struct KeySignatureFeedbackRow: View {
    @Environment(KeySignatureController.self) private var quiz
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        let naming = settings.value.octaveNaming
        VStack(spacing: 4) {
            if let attempt = quiz.lastAttempt {
                let item = attempt.item
                Text(answer(item, naming))
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(attempt.isCorrect ? Color.green : .red)
                Text(attempt.isCorrect ? " " : "You played \(played(attempt, naming))")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            } else if let item = quiz.session.currentItem {
                Text(item.octaveMatters ? "Play the note as the key makes it" : "Play the key note, in any octave")
                    .font(.title3)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    /// "G major: 1 sharp, F♯" or "F♯5 (F is sharp in G major)".
    private func answer(_ item: KeySignatureItem, _ naming: OctaveNaming) -> String {
        let accidentals = item.key.letters.map { PitchName(letter: $0, accidental: item.key.accidental).description }
        switch item.task {
        case .name:
            let name = item.spokenName(naming).capitalizedFirst
            return accidentals.isEmpty ? "\(name): no sharps or flats" : "\(name): \(item.key.name), \(accidentals.joined(separator: " "))"
        case .read(let pitch, _):
            let rule = pitch.accidental == .natural
                ? "\(pitch.letter.name) stays natural in \(item.key.majorTonic) major"
                : "\(pitch.letter.name) is \(pitch.accidental == .sharp ? "sharp" : "flat") in \(item.key.majorTonic) major"
            return "\(pitch.name(naming)) (\(rule))"
        }
    }

    /// The key played, spelled the way the key spells its black keys; with octave only when reading.
    private func played(_ attempt: Quiz<KeySignatureItem>.Attempt, _ naming: OctaveNaming) -> String {
        let preference: SpelledPitch.SpellingPreference = attempt.item.key.fifths < 0 ? .flat : .sharp
        let pitch = SpelledPitch(midi: Int(attempt.played), preferring: preference)
        return attempt.item.octaveMatters ? pitch.name(naming) : pitch.pitchClassName
    }
}

/// The played key red when wrong; the answer green (for naming, the key note nearest the hand).
private struct KeySignatureKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(KeySignatureController.self) private var quiz

    var body: some View {
        let typing = input.musicalTyping
        PianoKeyboardView(
            range: PianoLayout.displayRange(covering: [48...84] + (typing.isEnabled ? [typing.keyboard.playableRange] : []),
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
        guard let attempt = quiz.lastAttempt, let target = attempt.targetKey(octaveMatters: attempt.item.octaveMatters)
        else { return [:] }
        var marks: [UInt8: Color] = [target: .green]
        marks[attempt.played] = attempt.isCorrect ? .green : .red
        return marks
    }
}

// MARK: Statistics

struct KeySignatureStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(SettingsStore.self) private var settings
    @Environment(KeySignatureController.self) private var quiz

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                SessionSummary(session: quiz.session, lifetimeAttempts: lifetimeAttempts)
                KeySignatureHeatmap(settings: settings.value.keySignatures, book: stats.book)
                MasteryLegend()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Key Signatures")
        .navigationSubtitle("Statistics")
    }

    private var lifetimeAttempts: Int {
        stats.book.entries.filter { $0.key.hasPrefix(KeySignatureItem.statsPrefix) }.values.reduce(0) { $0 + $1.attempts }
    }
}

/// Signatures (rows, 7 sharps down to 7 flats) by exercise (columns: naming major, naming minor, reading).
struct KeySignatureHeatmap: View {
    let settings: KeySignatureSettings
    let book: StatsBook

    private enum Column: CaseIterable {
        case major, minor, read

        var title: String {
            switch self {
            case .major: "Major Key"
            case .minor: "Minor Key"
            case .read: "Reading"
            }
        }
    }

    private let cellSize: CGFloat = 36

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("By Signature").font(.headline)
            Grid(alignment: .leading, horizontalSpacing: 2, verticalSpacing: 2) {
                GridRow {
                    Color.clear.frame(width: 1, height: 1)
                    ForEach(Column.allCases, id: \.self) { column in
                        Text(column.title)
                            .font(.caption)
                            .foregroundStyle(isPractised(column) ? .secondary : .tertiary)
                            .frame(width: 96)
                    }
                }
                ForEach(Array((-7...7).reversed()), id: \.self) { fifths in
                    let key = KeySignature(fifths: fifths)!
                    GridRow {
                        Text(key.name)
                            .font(.callout)
                            .foregroundStyle(abs(fifths) <= settings.maxAccidentals ? .secondary : .tertiary)
                            .frame(minWidth: 130, alignment: .leading)
                        ForEach(Column.allCases, id: \.self) { column in
                            cell(key, column)
                        }
                    }
                }
            }
        }
    }

    private func isPractised(_ column: Column) -> Bool {
        switch column {
        case .major: settings.tasks.contains(.name) && settings.qualities.contains(.major)
        case .minor: settings.tasks.contains(.name) && settings.qualities.contains(.minor)
        case .read: settings.tasks.contains(.read)
        }
    }

    @ViewBuilder
    private func cell(_ key: KeySignature, _ column: Column) -> some View {
        switch column {
        case .major:
            HeatmapCell(label: "\(key.majorTonic)", stats: book.entries[KeySignatureItem.statsKey(key, .name, .major)],
                        name: "\(key.majorTonic) major")
                .frame(width: 96, height: cellSize)
        case .minor:
            HeatmapCell(label: "\(key.minorTonic)m", stats: book.entries[KeySignatureItem.statsKey(key, .name, .minor)],
                        name: "\(key.minorTonic) minor")
                .frame(width: 96, height: cellSize)
        case .read:
            if key == .none {
                // Nothing to read in C major beyond Note Identification.
                Color.clear.frame(width: 96, height: cellSize)
            } else {
                HeatmapCell(label: "\(key.majorTonic)", stats: book.entries[KeySignatureItem.statsKey(key, .read)],
                            name: "Reading in \(key.majorTonic) major")
                    .frame(width: 96, height: cellSize)
            }
        }
    }
}

// MARK: Settings

struct KeySignatureSettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section {
                ForEach(KeySignatureTaskKind.allCases, id: \.self) { task in
                    Toggle(task.title, isOn: ChordChoiceMenu.binding(task, in: $settings.value.keySignatures.tasks))
                }
            } header: {
                Text("Exercises")
            } footer: {
                Text("Name the Key: a signature on its own; play the key note in any octave. Read in the Key: a note with no sign of its own; play it as the signature makes it, at the written pitch.")
            }

            Section {
                ForEach(KeyQuality.allCases, id: \.self) { quality in
                    Toggle(quality.title.capitalizedFirst,
                           isOn: ChordChoiceMenu.binding(quality, in: $settings.value.keySignatures.qualities))
                }
            } header: {
                Text("Name As")
            } footer: {
                Text("Every signature is a major key and its relative minor. Start with major.")
            }

            Section {
                Picker("Sharps or flats", selection: $settings.value.keySignatures.maxAccidentals) {
                    ForEach(Array(KeySignatureSettings.accidentalRange), id: \.self) { Text("Up to \($0)") }
                }
                Picker("Staff", selection: $settings.value.keySignatures.clef) {
                    ForEach(ClefSetting.allCases, id: \.self) { Text($0.title) }
                }
                Toggle("Only notes the key changes", isOn: $settings.value.keySignatures.alteredNotesOnly)
            } header: {
                Text("Keys")
            } footer: {
                Text("Up to 2 covers C, G, D, F and B♭ major, the keys Scale Identification starts with. With Only notes the key changes off, reading also asks the notes that stay natural.")
            }
        }
        .formStyle(.grouped)
    }
}
