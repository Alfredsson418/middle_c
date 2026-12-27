import MiddleCCore
import SwiftUI

/// Chord Identification: a chord symbol ("Am") or a chord on the staff, and you play it. Judged when every key is
/// up, so the chord can be rolled or played in any voicing. A wrong answer names what was actually played.
struct ChordPracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(ChordController.self) private var quiz

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                ChordPrompt()
                ChordFeedbackRow()
                    .frame(height: 64)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeOut(duration: 0.15), value: quiz.lastAttempt)

            Divider()

            ChordKeyboard()
                .frame(height: 130)
                .padding(12)
        }
        .navigationTitle("Chord Identification")
        .navigationSubtitle(sessionSummary)
        .toolbar {
            if !hasFixedSetup {
                ToolbarItem {
                    ChordChoiceMenu(settings: $settings.value.chords)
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
                    .help("Skip to the next chord (Return)")
            }
            ToolbarItem {
                Button("New Session", systemImage: "arrow.counterclockwise") { quiz.resetSession() }
                    .help("Reset session score")
            }
        }
        .onAppear { quiz.activate() }
        .onDisappear { quiz.deactivate() }
        .onChange(of: settings.value.chords) { quiz.settingsChanged() }
    }

    private var sessionSummary: String {
        let session = quiz.session
        guard let accuracy = session.accuracy else { return "Play the chord" }
        var parts = ["\(session.correctCount) of \(session.attempts.count) correct (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"]
        if let time = session.averageCorrectResponseTime {
            parts.append("avg \(time.formatted(.units(allowed: [.seconds], fractionalPart: .show(length: 1))))")
        }
        return parts.joined(separator: " · ")
    }

    /// Wrong: the middle note a half step up (major becomes minor and back).
    private func debugAnswer(_ fake: FakeInputSource, correct: Bool) {
        guard let item = quiz.session.currentItem else { return }
        var notes = item.pitches.compactMap(\.midiNote)
        if !correct { notes[1] = notes[1] &+ 1 }
        fake.chord(notes)
    }
}

/// Which chords: qualities, how they're shown, the staff, inversions and black-key roots.
struct ChordChoiceMenu: View {
    @Binding var settings: ChordSettings

    var body: some View {
        Menu("Chords", systemImage: "slider.horizontal.3") {
            Section("Triads") { Self.toggles(ChordQuality.triads, in: $settings.qualities) }
            Section("Sevenths") { Self.toggles(ChordQuality.sevenths, in: $settings.qualities) }
            Section("Shown As") {
                ForEach(ChordPresentation.allCases, id: \.self) { presentation in
                    Toggle(presentation.title, isOn: Self.binding(presentation, in: $settings.presentations))
                }
                Picker("Staff", selection: $settings.clef) {
                    ForEach(ClefSetting.allCases, id: \.self) { Text($0.title) }
                }
            }
            Section {
                Toggle("Inversions", isOn: $settings.inversions)
                Toggle("Roots on Black Keys", isOn: $settings.blackKeyRoots)
            }
        }
        .help("Choose which chords to practise")
    }

    /// One toggle per quality; sevenths show their symbol too ("Dominant seventh (7)").
    static func toggles(_ qualities: [ChordQuality], in set: Binding<Set<ChordQuality>>) -> some View {
        ForEach(qualities, id: \.self) { quality in
            Toggle(quality.title.capitalizedFirst + (quality.isSeventh ? " (\(quality.symbolSuffix))" : ""),
                   isOn: binding(quality, in: set))
        }
    }

    /// A toggle over a set that keeps at least one member.
    static func binding<Value: Hashable>(_ value: Value, in set: Binding<Set<Value>>) -> Binding<Bool> {
        Binding {
            set.wrappedValue.contains(value)
        } set: { on in
            if on {
                set.wrappedValue.insert(value)
            } else if set.wrappedValue.count > 1 {
                set.wrappedValue.remove(value)
            }
        }
    }
}

/// The symbol in large type, or the chord on its staff. Green or red after the answer.
private struct ChordPrompt: View {
    @Environment(ChordController.self) private var quiz

    private var color: Color {
        guard let attempt = quiz.lastAttempt else { return .primary }
        return attempt.isCorrect ? .green : .red
    }

    var body: some View {
        if let item = quiz.session.currentItem {
            if item.presentation == .symbol {
                Text(item.symbol)
                    .font(.system(size: 120, weight: .semibold, design: .rounded))
                    // "G♯m7♭5/F♯" is wider than a small window.
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .foregroundStyle(color)
                    .accessibilityLabel("Play \(item.spokenName)")
                    .frame(maxHeight: 240)
            } else if let clef = item.clef {
                StaffView(kind: .single(clef),
                          events: [StaffEvent(clef: clef, notes: item.pitches.map { StaffNote(pitch: $0, color: color) },
                                              color: color)])
                    .frame(maxWidth: 560, maxHeight: 240)
            }
        }
    }
}

/// Before the answer: how to play it. After: the chord and its notes, and what was played if it was wrong.
private struct ChordFeedbackRow: View {
    @Environment(ChordController.self) private var quiz

    var body: some View {
        VStack(spacing: 4) {
            if let attempt = quiz.lastAttempt {
                let item = attempt.item
                Text("\(item.spokenName.capitalizedFirst): \(item.pitches.map(\.pitchClassName).joined(separator: " "))")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(attempt.isCorrect ? Color.green : .red)
                Text(attempt.isCorrect ? " " : "You played \(Self.describe(attempt.playedNotes))")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            } else if let item = quiz.session.currentItem {
                Text(hint(item))
                    .font(.title3)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func hint(_ item: ChordItem) -> String {
        switch (item.presentation, item.inversion) {
        case (.symbol, 0): "Play the chord in any voicing, then let go"
        case (.symbol, _): "Play the chord with \(item.bass) lowest, then let go"
        case (.staff, _): "Play the written notes, bottom note lowest, then let go"
        }
    }

    /// "C E G (C major)", naming the chord when the analyser recognises one.
    static func describe(_ notes: [UInt8]) -> String {
        let set = Set(notes)
        let names = set.sorted().map { SpelledPitch(midi: Int($0)).pitchClassName }.joined(separator: " ")
        if case .chord(let chord, _) = ChordAnalyzer.analyze(set) { return "\(names) (\(chord.symbol))" }
        return names
    }
}

/// Played notes green when they belong to the chord, red when not; after a miss, the chord's own voicing in green.
private struct ChordKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(ChordController.self) private var quiz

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
        guard let attempt = quiz.lastAttempt else { return [:] }
        var marks: [UInt8: Color] = [:]
        if !attempt.isCorrect {
            for pitch in attempt.item.pitches { if let key = pitch.midiNote { marks[key] = .green } }
        }
        let classes = Set(attempt.item.pitches.map { (($0.midiNumber % 12) + 12) % 12 })
        for note in attempt.playedNotes { marks[note] = classes.contains(Int(note) % 12) ? .green : .red }
        return marks
    }
}

// MARK: Statistics

struct ChordStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(SettingsStore.self) private var settings
    @Environment(ChordController.self) private var quiz

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                SessionSummary(session: quiz.session, lifetimeAttempts: lifetimeAttempts)
                ForEach(ChordPresentation.allCases, id: \.self) { presentation in
                    ChordHeatmap(presentation: presentation, settings: settings.value.chords, book: stats.book)
                }
                MasteryLegend()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Chord Identification")
        .navigationSubtitle("Statistics")
    }

    private var lifetimeAttempts: Int {
        stats.book.entries.filter { $0.key.hasPrefix(ChordItem.statsPrefix) }.values.reduce(0) { $0 + $1.attempts }
    }
}

/// Roots (rows, C to B) by quality (columns), for one presentation.
struct ChordHeatmap: View {
    let presentation: ChordPresentation
    let settings: ChordSettings
    let book: StatsBook

    private let cellSize: CGFloat = 42
    private let cellWidth: CGFloat = 62

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(presentation == .symbol ? "Chord Symbols" : "Written Chords").font(.headline)
                if !settings.presentations.contains(presentation) {
                    Text("Not in current practice").font(.caption).foregroundStyle(.tertiary)
                }
            }
            Grid(alignment: .leading, horizontalSpacing: 2, verticalSpacing: 2) {
                GridRow {
                    Color.clear.frame(width: 1, height: 1)
                    ForEach(ChordQuality.allCases, id: \.self) { quality in
                        Text(quality.isSeventh ? quality.symbolSuffix : quality.title.capitalizedFirst)
                            .font(.caption)
                            .foregroundStyle(settings.qualities.contains(quality) ? .secondary : .tertiary)
                            .frame(width: cellWidth)
                            .accessibilityLabel(quality.title)
                    }
                }
                ForEach(0..<12, id: \.self) { pitchClass in
                    GridRow {
                        Text(PitchName.forRoot(pitchClass, minorish: false).description)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 28, alignment: .leading)
                        ForEach(ChordQuality.allCases, id: \.self) { quality in
                            cell(pitchClass: pitchClass, quality: quality)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func cell(pitchClass: Int, quality: ChordQuality) -> some View {
        if let root = SpelledChord.roots(for: quality, blackKeys: true).first(where: { $0.pitchClass == pitchClass }) {
            let chord = SpelledChord(root: root, quality: quality)
            HeatmapCell(label: chord.symbol, stats: book.entries[ChordItem.statsKey(chord, presentation)], name: chord.name)
                .frame(width: cellWidth, height: cellSize)
        } else {
            Color.clear.frame(width: cellWidth, height: cellSize)
        }
    }
}
