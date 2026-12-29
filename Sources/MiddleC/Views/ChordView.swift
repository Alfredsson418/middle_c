import MiddleCCore
import SwiftUI

/// Chord Identification: a chord symbol ("Am") or a chord on the staff, and you play it. Judged when every key is
/// up, so the chord can be rolled or played in any voicing. After a miss it says what was played, and which notes fit.
struct ChordPracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(ChordController.self) private var quiz

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                if let item = quiz.session.currentItem { ChordPrompt(item: item, color: quiz.tint) }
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
        var parts = ["\(session.correctCount) of \(session.attempts.count) on the first try (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"]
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
            Menu("More Chords") {
                ForEach(ChordQuality.Group.allCases.dropFirst(2), id: \.self) { group in
                    Section(group.title) { Self.toggles(group.qualities, in: $settings.qualities) }
                }
            }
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

    /// One toggle per quality; all but triads show their symbol too ("Dominant seventh (7)").
    static func toggles(_ qualities: [ChordQuality], in set: Binding<Set<ChordQuality>>) -> some View {
        ForEach(qualities, id: \.self) { quality in
            Toggle(quality.title.capitalizedFirst + (quality.group == .triads ? "" : " (\(quality.symbolSuffix))"),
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

/// The symbol in large type, or the chord on its staff. Green once it's found.
struct ChordPrompt: View {
    let item: ChordItem
    var color: Color = .primary

    var body: some View {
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
                      events: [StaffEvent(clef: clef, notes: item.pitches.map { StaffNote(pitch: $0, color: color) }, color: color)])
                .frame(maxWidth: 560, maxHeight: 240)
        }
    }
}

extension ChordItem {
    /// How to answer it.
    var instruction: String {
        switch (presentation, inversion) {
        case (.symbol, 0): "Play the chord in any voicing, then let go"
        case (.symbol, _): "Play the chord with \(bass) lowest, then let go"
        case (.staff, _): "Play the written notes, bottom note lowest, then let go"
        }
    }
}

/// Before the answer: how to play it, or what fits after a miss. After: the chord and its notes.
private struct ChordFeedbackRow: View {
    @Environment(ChordController.self) private var quiz

    var body: some View {
        VStack(spacing: 4) {
            if quiz.showsAnswer, let attempt = quiz.lastAttempt {
                let item = attempt.item
                Text("\(item.spokenName.capitalizedFirst): \(item.pitches.map(\.pitchClassName).joined(separator: " "))")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(quiz.tint)
                Text(quiz.hint ?? (attempt.isCorrect ? quiz.praise : "You found it"))
                    .font(.title3)
                    .foregroundStyle(.secondary)
            } else if let item = quiz.session.currentItem {
                Text(quiz.hint ?? item.instruction)
                    .font(.title3)
                    .foregroundStyle(quiz.hint == nil ? AnyShapeStyle(.tertiary) : AnyShapeStyle(.secondary))
            }
        }
    }
}

/// The keys played, green once they're right; after a second miss, the chord's own voicing.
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
            marks: quiz.marks,
            keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
            naming: settings.value.octaveNaming,
            noteNames: .cOnly,
            input: input.onScreen
        )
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
                    // The others once they're met.
                    if showsColourful(presentation) {
                        ChordHeatmap(presentation: presentation, settings: settings.value.chords, book: stats.book, qualities: ChordQuality.colourful)
                    }
                }
                MasteryLegend()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Chord Identification")
        .navigationSubtitle("Statistics")
    }

    private func showsColourful(_ presentation: ChordPresentation) -> Bool {
        let chords = settings.value.chords, endings = ChordQuality.colourful.map { "-\($0.rawValue)-\(presentation.rawValue)" }
        return chords.presentations.contains(presentation) && !chords.qualities.isDisjoint(with: ChordQuality.colourful)
            || stats.book.entries.keys.contains { key in key.hasPrefix(ChordItem.statsPrefix) && endings.contains { key.hasSuffix($0) } }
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
    var qualities = ChordQuality.triads + ChordQuality.sevenths

    private let cellSize: CGFloat = 42
    /// The longer names need more room.
    private var cellWidth: CGFloat { qualities.count > 9 ? 56 : 62 }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text((qualities == ChordQuality.colourful ? "More " : "") + (presentation == .symbol ? "Chord Symbols" : "Written Chords")).font(.headline)
                if !settings.presentations.contains(presentation) {
                    Text("Not in current practice").font(.caption).foregroundStyle(.tertiary)
                }
            }
            Grid(alignment: .leading, horizontalSpacing: 2, verticalSpacing: 2) {
                GridRow {
                    Color.clear.frame(width: 1, height: 1)
                    ForEach(qualities, id: \.self) { quality in
                        Text(quality.group == .triads ? quality.title.capitalizedFirst : quality.symbolSuffix)
                            .font(.caption)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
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
                        ForEach(qualities, id: \.self) { quality in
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
