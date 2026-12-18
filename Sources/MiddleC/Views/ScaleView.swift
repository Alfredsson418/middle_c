import MiddleCCore
import SwiftUI

/// Scale Identification: a scale is named ("E♭ major") and you play its notes. Notes appear on the staff,
/// spelled, as you find them; a wrong note flashes red on the keyboard and you carry on.
struct ScalePracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(ScaleController.self) private var quiz

    private var promptColor: Color {
        guard let attempt = quiz.lastAttempt else { return .primary }
        return attempt.isCorrect ? .green : .red
    }

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                Text(quiz.session.currentItem?.scale.name ?? " ")
                    .font(.system(size: 64, weight: .semibold, design: .rounded))
                    .foregroundStyle(promptColor)
                    .contentTransition(.opacity)
                    .accessibilityLabel(quiz.session.currentItem.map { "Play \($0.scale.name)" } ?? "")
                ScaleStaff()
                    .frame(maxWidth: 680, maxHeight: 200)
                ScaleNoteNames()
                    .frame(height: 40)
                ScaleHintRow()
                    .frame(height: 28)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeOut(duration: 0.15), value: quiz.lastAttempt)

            Divider()

            ScaleKeyboard()
                .frame(height: 130)
                .padding(12)
        }
        .navigationTitle("Scale Identification")
        .navigationSubtitle(sessionSummary)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Answer", selection: $settings.value.scales.answerMode) {
                    ForEach(ScaleAnswerMode.allCases, id: \.self) { Text($0.title) }
                }
                .pickerStyle(.segmented)
                .fixedSize()
                .help("Up an Octave: tonic to tonic, in order. Any Order: each note once.")
            }
            ToolbarItem {
                Picker("Keys", systemImage: "key", selection: $settings.value.scales.maxAccidentals) {
                    ForEach(Array(ScaleSettings.accidentalChoices), id: \.self) { Text(ScaleKeysLabel.text($0)).tag($0) }
                }
                .pickerStyle(.menu)
                .help("Which keys to practise, by number of sharps or flats")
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
                    .help("Skip to the next scale (Return)")
            }
            ToolbarItem {
                Button("New Session", systemImage: "arrow.counterclockwise") { quiz.resetSession() }
                    .help("Reset session score")
            }
        }
        .onAppear { quiz.activate() }
        .onDisappear { quiz.deactivate() }
        .onChange(of: settings.value.scales) { quiz.settingsChanged() }
    }

    private var sessionSummary: String {
        let session = quiz.session
        guard let accuracy = session.accuracy else { return "Play the scale" }
        var parts = ["\(session.correctCount) of \(session.attempts.count) without a mistake (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"]
        if let time = session.averageCorrectResponseTime {
            parts.append("avg \(time.formatted(.units(allowed: [.seconds], fractionalPart: .show(length: 1))))")
        }
        return parts.joined(separator: " · ")
    }

    /// A wrong answer slips in the natural just above the 4th degree's position before carrying on.
    private func debugAnswer(_ fake: FakeInputSource, correct: Bool) {
        guard let item = quiz.session.currentItem else { return }
        var notes = item.pitches.compactMap(\.midiNote)
        if !correct { notes.insert(notes[3] &+ 1, at: 3) }
        notes.forEach { fake.tap($0) }
    }
}

enum ScaleKeysLabel {
    static func text(_ count: Int) -> String {
        switch count {
        case 0: "C Major Only"
        case 1: "Up to 1 ♯ or ♭"
        case 7: "All Keys (up to 7 ♯ or ♭)"
        default: "Up to \(count) ♯ or ♭"
        }
    }
}

/// What the player has found so far, for the staff and the name row.
@MainActor
private struct ScaleProgress {
    let item: ScaleItem
    /// Indices into `item.pitches` that are shown.
    let shown: Set<Int>
    /// Next index to play, when playing in order.
    let next: Int?
    let attempt: ScaleController.Attempt?

    init?(quiz: ScaleController) {
        guard let item = quiz.session.currentItem else { return nil }
        self.item = item
        attempt = quiz.lastAttempt
        let count = item.pitches.count
        if attempt != nil {
            shown = Set(0..<count)
            next = nil
        } else if item.answerMode == .ascending {
            let progress = quiz.session.judge?.progress ?? 0
            shown = Set(0..<progress)
            next = progress < count ? progress : nil
        } else {
            let played = Set((quiz.session.judge?.played ?? []).map { (($0 % 12) + 12) % 12 })
            // Degrees 1–7; the top tonic is shown once the tonic is found.
            shown = Set((0..<count).filter { played.contains(((item.pitches[$0].midiNumber % 12) + 12) % 12) })
            next = nil
        }
    }

    /// Indices whose degree was missed (in-order answers only).
    var missed: Set<Int> {
        guard let attempt, let results = item.degreeResults(played: attempt.playedNotes.map(Int.init)) else { return [] }
        return Set(item.pitches.indices.filter { !results[$0 % 7] })
    }

    func color(_ index: Int) -> Color {
        guard shown.contains(index) else { return .clear }
        guard let attempt else { return .primary }
        if attempt.isCorrect { return .green }
        return missed.contains(index) ? .red : .primary
    }
}

/// The scale on a treble staff, from the tonic in octave 4. Unfound notes are drawn clear, so notes keep their
/// place as they appear.
private struct ScaleStaff: View {
    @Environment(ScaleController.self) private var quiz

    var body: some View {
        if let progress = ScaleProgress(quiz: quiz) {
            let events = progress.item.pitches.enumerated().map { index, pitch in
                let color = progress.color(index)
                return StaffEvent(clef: .treble, notes: [StaffNote(pitch: pitch, color: color)], color: color)
            }
            StaffView(kind: .single(.treble), events: events, cursor: progress.next)
        } else {
            StaffView(kind: .single(.treble), events: [])
        }
    }
}

/// The spelled names in order, with a dot for each note still to find.
private struct ScaleNoteNames: View {
    @Environment(ScaleController.self) private var quiz

    var body: some View {
        if let progress = ScaleProgress(quiz: quiz) {
            HStack(spacing: 6) {
                ForEach(Array(progress.item.pitches.enumerated()), id: \.offset) { index, pitch in
                    let shown = progress.shown.contains(index)
                    Text(shown ? pitch.pitchClassName : "·")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(shown ? AnyShapeStyle(progress.color(index)) : AnyShapeStyle(.tertiary))
                        .frame(width: 48, height: 36)
                        .background(index == progress.next ? AnyShapeStyle(Color.accentColor.opacity(0.15))
                                                           : AnyShapeStyle(.quaternary.opacity(0.4)),
                                    in: .rect(cornerRadius: 6))
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(progress.shown.sorted().map { progress.item.pitches[$0].pitchClassName }.joined(separator: ", "))
        }
    }
}

private struct ScaleHintRow: View {
    @Environment(ScaleController.self) private var quiz

    var body: some View {
        Group {
            if let attempt = quiz.lastAttempt {
                Text(attempt.isCorrect ? " " : "\(attempt.mistakes) wrong \(attempt.mistakes == 1 ? "note" : "notes") along the way")
                    .foregroundStyle(.secondary)
            } else if let item = quiz.session.currentItem {
                Text(item.answerMode == .ascending
                     ? "Play from the tonic up to the tonic, in any octave"
                     : "Play each note of the scale once, in any order")
                    .foregroundStyle(.tertiary)
            }
        }
        .font(.title3)
    }
}

private struct ScaleKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(ScaleController.self) private var quiz

    var body: some View {
        let typing = input.musicalTyping
        PianoKeyboardView(
            range: PianoLayout.displayRange(covering: [59...84] + (typing.isEnabled ? [typing.keyboard.playableRange] : []),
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
        var marks: [UInt8: Color] = [:]
        if let attempt = quiz.lastAttempt {
            let scaleKeys = Set(attempt.item.pitches.map { (($0.midiNumber % 12) + 12) % 12 })
            for note in attempt.playedNotes where !scaleKeys.contains(Int(note) % 12) { marks[note] = .red }
            for pitch in attempt.item.pitches { if let key = pitch.midiNote { marks[key] = .green } }
        } else if let step = quiz.session.lastStep, !step.correct, let key = UInt8(exactly: step.note) {
            marks[key] = .red
        }
        return marks
    }
}

// MARK: Statistics

struct ScaleStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(SettingsStore.self) private var settings
    @Environment(ScaleController.self) private var quiz

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                SessionSummary(session: quiz.session, lifetimeAttempts: lifetimeAttempts)
                ScaleHeatmap(settings: settings.value.scales, book: stats.book)
                MasteryLegend()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Statistics")
        .navigationSubtitle("Scale Identification")
    }

    /// Whole-scale entries only (`scales:F-major`, not the per-degree `scales:F-major:4`).
    private var lifetimeAttempts: Int {
        stats.book.entries.filter { $0.key.hasPrefix(ScaleItem.statsPrefix) && $0.key.split(separator: ":").count == 2 }
            .values.reduce(0) { $0 + $1.attempts }
    }
}

/// One row per key around the circle of fifths: the whole scale, then each degree, labelled with its spelled
/// note. Degree cells fill in from in-order answers.
struct ScaleHeatmap: View {
    let settings: ScaleSettings
    let book: StatsBook

    private let cellSize: CGFloat = 42

    var body: some View {
        let practised = Set(settings.scales)
        VStack(alignment: .leading, spacing: 10) {
            Text("Major Scales").font(.headline)
            Grid(alignment: .leading, horizontalSpacing: 2, verticalSpacing: 2) {
                GridRow {
                    Color.clear.frame(width: 1, height: 1)
                    Text("Scale").font(.caption).foregroundStyle(.secondary).frame(width: 64)
                    ForEach(1...7, id: \.self) { degree in
                        Text("\(degree)").font(.caption).foregroundStyle(.secondary).frame(width: cellSize)
                    }
                }
                ForEach(Scale.majorTonics, id: \.self) { tonic in
                    let scale = Scale(tonic: tonic, type: .major)
                    GridRow {
                        Text(scale.name.capitalizedFirst)
                            .font(.callout)
                            .foregroundStyle(practised.contains(scale) ? .primary : .tertiary)
                            .frame(minWidth: 96, alignment: .leading)
                        HeatmapCell(label: tonic.description, stats: book.entries[ScaleItem.statsKey(scale)],
                                    name: scale.name)
                            .frame(width: 64, height: cellSize)
                        ForEach(Array((scale.notes ?? []).enumerated()), id: \.offset) { index, note in
                            HeatmapCell(label: note.description,
                                        stats: book.entries[ScaleItem.degreeKey(scale, degree: index + 1)],
                                        name: "\(scale.name), degree \(index + 1), \(note)")
                                .frame(width: cellSize, height: cellSize)
                        }
                    }
                }
            }
            Text("Degree cells count in-order answers: a wrong note before a degree counts against it.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
