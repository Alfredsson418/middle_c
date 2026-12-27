import MiddleCCore
import SwiftUI

/// Keyboard Geography: a note name, and you find the key. No staff: this trains the hand and the keyboard,
/// separately from reading.
struct GeographyPracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(GeographyController.self) private var quiz

    private var promptColor: Color {
        guard let attempt = quiz.lastAttempt else { return .primary }
        return attempt.isCorrect ? .green : .red
    }

    var body: some View {
        @Bindable var settings = settings
        let naming = settings.value.octaveNaming
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                Text(quiz.session.currentItem?.prompt(naming) ?? " ")
                    .font(.system(size: 120, weight: .semibold, design: .rounded))
                    .foregroundStyle(promptColor)
                    .contentTransition(.opacity)
                    .accessibilityLabel(quiz.session.currentItem.map { "Play \($0.prompt(naming))" } ?? "")
                GeographyFeedbackRow(attempt: quiz.lastAttempt, naming: naming,
                                     anyOctave: settings.value.geography.octaveMode == .any)
                    .frame(height: 36)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeOut(duration: 0.15), value: quiz.lastAttempt)

            Divider()

            GeographyKeyboard()
                .frame(height: 160)
                .padding(12)
        }
        .navigationTitle("Keyboard Geography")
        .navigationSubtitle(sessionSummary)
        .toolbar {
            if !hasFixedSetup {
                ToolbarItem(placement: .principal) {
                    Picker("Octave", selection: $settings.value.geography.octaveMode) {
                        ForEach(GeographySettings.OctaveMode.allCases, id: \.self) { Text($0.title) }
                    }
                    .pickerStyle(.segmented)
                    .fixedSize()
                    .help("Any Octave: play the note anywhere. Given Octave: play it in the octave shown.")
                }
                ToolbarItem {
                    Toggle("Accidentals", systemImage: "number", isOn: $settings.value.geography.includeAccidentals)
                        .help("Include sharps and flats")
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
                    .help("Skip to the next note (Return)")
            }
            ToolbarItem {
                Button("New Session", systemImage: "arrow.counterclockwise") { quiz.resetSession() }
                    .help("Reset session score")
            }
        }
        .onAppear { quiz.activate() }
        .onDisappear { quiz.deactivate() }
        .onChange(of: settings.value.geography) { quiz.settingsChanged() }
    }

    private var sessionSummary: String {
        let session = quiz.session
        guard let accuracy = session.accuracy else { return "Find the key" }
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

private struct GeographyFeedbackRow: View {
    let attempt: Quiz<GeographyItem>.Attempt?
    let naming: OctaveNaming
    let anyOctave: Bool

    var body: some View {
        Group {
            if let attempt, !attempt.isCorrect {
                Text("You played \(playedName(attempt))")
                    .foregroundStyle(.secondary)
            } else if attempt == nil {
                Text(anyOctave ? "Play this note anywhere on the keyboard" : "Play this note in the octave shown")
                    .foregroundStyle(.tertiary)
            } else {
                Text(" ")
            }
        }
        .font(.title3)
    }

    private func playedName(_ attempt: Quiz<GeographyItem>.Attempt) -> String {
        let preference: SpelledPitch.SpellingPreference = attempt.item.pitch.accidental == .flat ? .flat : .sharp
        let played = SpelledPitch(midi: Int(attempt.played), preferring: preference)
        return anyOctave ? played.pitchClassName : played.name(naming)
    }
}

/// The keyboard is where the answer happens, so it's taller than in Note Identification. Note names are off
/// (finding the key is the exercise); Musical Typing caps stay, since they're how you play it.
private struct GeographyKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(GeographyController.self) private var quiz

    var body: some View {
        let typing = input.musicalTyping
        PianoKeyboardView(
            range: PianoLayout.displayRange(covering: [practiceRange] + (typing.isEnabled ? [typing.keyboard.playableRange] : []),
                                            minimumOctaves: 4),
            heldNotes: input.heldNotes,
            marks: marks,
            keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
            naming: settings.value.octaveNaming,
            noteNames: .none,
            input: input.onScreen
        )
    }

    private var practiceRange: ClosedRange<Int> {
        let geography = settings.value.geography
        guard geography.octaveMode == .given else { return 48...83 }
        let octaves = geography.octaves
        return SpelledPitch(.c, octave: octaves.lowerBound).midiNumber...SpelledPitch(.b, octave: octaves.upperBound).midiNumber
    }

    private var marks: [UInt8: Color] {
        guard let attempt = quiz.lastAttempt, let target = attempt.targetKey(octaveMatters: attempt.item.octaveMatters) else { return [:] }
        var marks: [UInt8: Color] = [target: .green]
        marks[attempt.played] = attempt.isCorrect ? .green : .red
        return marks
    }
}

/// Session tiles plus two heatmaps: names in any octave, and names in each octave.
struct GeographyStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(SettingsStore.self) private var settings
    @Environment(GeographyController.self) private var quiz

    var body: some View {
        let geography = settings.value.geography
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                SessionSummary(session: quiz.session, lifetimeAttempts: lifetimeAttempts)
                GeographyHeatmap(title: "Any Octave", octaves: nil, settings: geography, book: stats.book,
                                 naming: settings.value.octaveNaming, isPractised: geography.octaveMode == .any)
                GeographyHeatmap(title: "Given Octave", octaves: geography.octaves, settings: geography,
                                 book: stats.book, naming: settings.value.octaveNaming,
                                 isPractised: geography.octaveMode == .given)
                MasteryLegend()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Keyboard Geography")
        .navigationSubtitle("Statistics")
    }

    private var lifetimeAttempts: Int {
        stats.book.entries.filter { $0.key.hasPrefix(GeographyItem.statsPrefix) }.values.reduce(0) { $0 + $1.attempts }
    }
}

/// Keyboard Geography's grid for one octave mode.
struct GeographyHeatmap: View {
    let title: String
    /// nil: the any-octave grid.
    let octaves: ClosedRange<Int>?
    let settings: GeographySettings
    let book: StatsBook
    let naming: OctaveNaming
    var isPractised = true
    var scrollable = true

    var body: some View {
        NameHeatmap(title: title, octaves: octaves, rows: settings.includeAccidentals ? [.sharp, .natural, .flat] : [.natural],
                    naming: naming, isPractised: isPractised, scrollable: scrollable) { pitch in
            if !settings.includeRareSpellings && pitch.isRareSpelling { return nil }
            let item = GeographyItem(pitch: pitch, octaveMatters: octaves != nil)
            let label = item.prompt(naming)
            return HeatmapCell(label: label, stats: book[item], name: label)
        }
    }
}

/// A heatmap of note names: columns are naturals (one octave, or across an octave range), rows are
/// accidentals (sharp on top), like Note Identification's. Modes supply the cell for each pitch, or nil to
/// leave it empty.
struct NameHeatmap: View {
    let title: String
    /// nil: one octave, labelled without octave numbers.
    let octaves: ClosedRange<Int>?
    let rows: [Accidental]
    let naming: OctaveNaming
    var isPractised = true
    /// Off for snapshots: ImageRenderer doesn't draw ScrollView content.
    var scrollable = true
    let cell: (SpelledPitch) -> HeatmapCell?

    private let cellSize: CGFloat = 42

    private var columns: [SpelledPitch] {
        let range = octaves ?? 4...4
        return range.flatMap { octave in Letter.allCases.map { SpelledPitch($0, octave: octave) } }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(title).font(.headline)
                if let first = columns.first, let last = columns.last, octaves != nil {
                    Text("\(first.name(naming))–\(last.name(naming))").foregroundStyle(.secondary)
                }
                if !isPractised {
                    Text("Not in current practice").font(.caption).foregroundStyle(.tertiary)
                }
            }
            horizontalScroll {
                Grid(horizontalSpacing: 2, verticalSpacing: 2) {
                    ForEach(rows, id: \.self) { accidental in
                        GridRow {
                            Text(accidental == .natural ? "♮" : accidental.symbol)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .frame(width: 18)
                                .accessibilityHidden(true)
                            ForEach(columns, id: \.self) { natural in
                                let pitch = SpelledPitch(natural.letter, accidental, octave: natural.octave)
                                if (21...108).contains(pitch.midiNumber) || octaves == nil, let view = cell(pitch) {
                                    view.frame(width: cellSize, height: cellSize)
                                } else {
                                    Color.clear.frame(width: cellSize, height: cellSize)
                                }
                            }
                        }
                    }
                }
                .padding(12)
            }
            .background(Color(nsColor: .textBackgroundColor), in: .rect(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.separator))
        }
    }

    @ViewBuilder
    private func horizontalScroll(@ViewBuilder _ content: () -> some View) -> some View {
        if scrollable {
            ScrollView(.horizontal) { content() }
        } else {
            content().frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
