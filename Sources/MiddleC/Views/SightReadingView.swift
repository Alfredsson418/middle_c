import MiddleCCore
import SwiftUI

/// Sight-Reading Phrases: a short melody in a key, played in order at your own pace. A cursor shows the next note;
/// a wrong key marks that note red and the cursor waits for the right one.
struct SightReadingPracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(SightReadingController.self) private var quiz

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                if let item = quiz.session.currentItem {
                    Group {
                        if quiz.pace != nil {
                            PhraseStaff(item: item, tempo: quiz.tempoResult, isFinished: quiz.lastAttempt != nil)
                        } else {
                            PhraseStaff(item: item, played: played, isFinished: quiz.lastAttempt != nil)
                        }
                    }
                    .frame(maxWidth: 760, maxHeight: item.hands == .one ? 260 : 360)
                }
                PhraseFeedbackRow()
                    .frame(height: quiz.pace == nil ? 64 : 90)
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
        .focusedSceneValue(\.exportableScore, quiz.session.currentItem.map(ExportableScore.init))
        .navigationSubtitle(sessionSummary)
        .toolbar {
            if !hasFixedSetup {
                ToolbarItem(placement: .principal) {
                    PhraseStaffPicker(settings: $settings.value.sightReading)
                        .pickerStyle(.segmented)
                        .fixedSize()
                        .help("Which clef to read, or both with both hands")
                }
                ToolbarItem {
                    Menu("Phrases", systemImage: "slider.horizontal.3") {
                        if settings.value.sightReading.hands != .one {
                            PhraseHandsPicker(hands: $settings.value.sightReading.hands).pickerStyle(.inline)
                        }
                        Picker("Length", selection: $settings.value.sightReading.length) {
                            ForEach(PhraseLength.allCases, id: \.self) { Text($0.title) }
                        }
                        .pickerStyle(.inline)
                        PhraseRhythmPicker(settings: $settings.value.sightReading).pickerStyle(.inline)
                    }
                    .help("How many notes a phrase has, and their rhythm")
                }
            }
            TempoToolbar(tempo: $settings.value.sightReading.tempo)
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
        guard let accuracy = session.accuracy else {
            return settings.value.sightReading.tempo.isOn ? "Play the phrase with the beat" : "Play the phrase, at your own pace"
        }
        return "\(session.correctCount) of \(session.attempts.count) without a mistake (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"
    }

    /// With a mistake: a half step too high before the third note.
    private func debugAnswer(_ fake: FakeInputSource, correct: Bool) {
        guard let item = quiz.session.currentItem else { return }
        var notes = item.pitches.compactMap(\.midiNote)
        if !correct { notes.insert(notes[2] &+ (item.hands == .one ? 1 : 2), at: 2) }
        notes.forEach { fake.tap($0) }
    }
}

/// Notes without values, or a level of Rhythm Reading.
struct PhraseRhythmPicker: View {
    @Binding var settings: SightReadingSettings

    var body: some View {
        // On two staves the notes always have values, so the simplest ones stand in for none.
        Picker("Rhythm", selection: Binding { settings.writtenRhythm } set: { settings.rhythm = $0 }) {
            if settings.hands == .one { Text("None").tag(RhythmLevel?.none) }
            ForEach(SightReadingSettings.rhythmChoices, id: \.self) { Text($0.title).tag(Optional($0)) }
        }
    }
}

/// Treble, bass or both staves.
struct PhraseStaffPicker: View {
    @Binding var settings: SightReadingSettings

    private enum Choice: Hashable { case one(Clef), both }

    var body: some View {
        Picker("Staff", selection: Binding<Choice> {
            settings.hands == .one ? .one(settings.clef) : .both
        } set: { choice in
            switch choice {
            case .one(let clef):
                settings.clef = clef
                settings.hands = .one
            case .both: if settings.hands == .one { settings.hands = .turns }
            }
        }) {
            ForEach(Clef.allCases, id: \.self) { Text($0.title).tag(Choice.one($0)) }
            Text("Both").tag(Choice.both)
        }
    }
}

struct PhraseHandsPicker: View {
    @Binding var hands: PhraseHands

    var body: some View {
        Picker("Hands", selection: $hands) {
            ForEach([PhraseHands.turns, .together], id: \.self) { Text($0.title) }
        }
    }
}

/// The phrase on its staff: played notes green, missed ones red, and the cursor on the next.
struct PhraseStaff: View {
    let item: PhraseItem
    private let colors: [Color]
    private let cursor: Int?
    /// Off the beat or wrong, for music with a rhythm.
    private let symbols: [String?]

    /// At the player's own pace.
    init(item: PhraseItem, played: [Int], isFinished: Bool) {
        self.item = item
        colors = item.marks(played: played).map(Self.color)
        cursor = isFinished ? nil : item.nextIndex(played: played)
        symbols = []
    }

    /// With the beat: the cursor moves on by itself.
    init(item: PhraseItem, tempo: TempoResult?, isFinished: Bool) {
        self.item = item
        colors = item.pitches.indices.map { tempo?.marks[$0]?.color ?? .primary }
        cursor = isFinished ? nil : tempo.map(\.next) ?? 0
        symbols = tempo?.marks.map { $0?.symbol } ?? []
    }

    var body: some View {
        if let score = item.score { written(score) } else { plain }
    }

    private func written(_ score: Score) -> some View {
        // The event of each note.
        let events = score.events.indices.flatMap { index in score.events[index].notes.map { _ in index } }
        return ScoreView(score: score,
                         colors: Dictionary(grouping: zip(events, colors), by: \.0).mapValues { $0.map(\.1) },
                         cursor: cursor.map { score.events[events[$0]].start },
                         symbols: Dictionary(zip(events, symbols).compactMap { event, symbol in symbol.map { (event, $0) } },
                                             uniquingKeysWith: { first, _ in first }))
    }

    private var plain: some View {
        StaffView(kind: .single(item.clef),
                  events: zip(item.pitches, colors).map { pitch, color in
                      StaffEvent(clef: item.clef, notes: [StaffNote(pitch: pitch, color: color)], color: color)
                  },
                  cursor: cursor,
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
            if quiz.pace != nil, let session = quiz.tempo {
                @Bindable var store = settings
                TempoStatus(tempo: $store.value.sightReading.tempo, session: session, result: quiz.lastAttempt?.tempo,
                            detail: quiz.lastAttempt.flatMap { attempt in
                                attempt.item.hand(ofNotes: (attempt.tempo?.marks ?? []).enumerated().filter { $0.element != .right }.map(\.offset))
                            },
                            instruction: quiz.session.currentItem?.score == nil ? "One note per beat." : "Play the written rhythm.",
                            startOrStop: quiz.startOrStop)
            } else if let attempt = quiz.lastAttempt {
                let marks = attempt.item.marks(played: attempt.playedNotes.map(Int.init))
                if attempt.item.hands != .one {
                    let missed = marks.indices.filter { marks[$0] == .missed }
                    Text(attempt.isCorrect ? "Every note right"
                         : "\(attempt.mistakes) wrong \(attempt.mistakes == 1 ? "note" : "notes") \(attempt.item.hand(ofNotes: missed) ?? "in both hands")")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(attempt.isCorrect ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
                } else {
                    HStack(spacing: 14) {
                        ForEach(Array(zip(attempt.item.pitches, marks).enumerated()), id: \.offset) { _, note in
                            Text(note.0.name(settings.value.octaveNaming)).foregroundStyle(PhraseStaff.color(note.1))
                        }
                    }
                    .font(.title2.weight(.semibold))
                    Text(attempt.isCorrect ? " " : "\(attempt.mistakes) wrong \(attempt.mistakes == 1 ? "note" : "notes") along the way")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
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
        let ranges = settings.value.sightReading.clefs.map { settings.value.phraseRange(for: $0) }
        PianoKeyboardView(
            range: PianoLayout.displayRange(covering: ranges.map { $0.low.midiNumber...$0.high.midiNumber }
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
        if quiz.pace != nil { return [:] }
        if let attempt = quiz.lastAttempt {
            let results = attempt.item.marks(played: attempt.playedNotes.map(Int.init))
            let missed = zip(attempt.item.pitches, results).filter { $0.1 == .missed }.compactMap(\.0.midiNote)
            return Dictionary(missed.map { ($0, Color.green) }, uniquingKeysWith: { first, _ in first })
        }
        if let step = quiz.session.lastStep, !step.correct, let key = UInt8(exactly: step.note) { return [key: .red] }
        return [:]
    }
}

// MARK: Statistics

struct SightReadingStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(SettingsStore.self) private var settings
    @Environment(SightReadingController.self) private var quiz

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                SessionSummary(session: quiz.session, lifetimeAttempts: lifetimeAttempts, timeTitle: "Time per Note")
                PhraseHeatmap(settings: settings.value, book: stats.book)
                MasteryLegend()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Sight-Reading Phrases")
        .navigationSubtitle("Statistics")
    }

    private var lifetimeAttempts: Int {
        stats.book.entries.filter { $0.key.hasPrefix(PhraseItem.statsPrefix) }.values.reduce(0) { $0 + $1.attempts }
    }
}

/// Keys (rows, 7 sharps down to 7 flats) by clef, then both hands: phrases played without a mistake.
struct PhraseHeatmap: View {
    let settings: PracticeSettings
    let book: StatsBook

    var body: some View {
        let practised = Set(settings.keySignatures.signatures)
        VStack(alignment: .leading, spacing: 10) {
            Text("Phrases Without a Mistake").font(.headline)
            Grid(alignment: .leading, horizontalSpacing: 2, verticalSpacing: 2) {
                GridRow {
                    Color.clear.frame(width: 1, height: 1)
                    ForEach(Clef.allCases, id: \.self) { clef in
                        Text(clef.title)
                            .font(.caption)
                            .foregroundStyle(settings.sightReading.hands == .one && clef == settings.sightReading.clef ? .secondary : .tertiary)
                            .frame(width: 96)
                    }
                    ForEach([PhraseHands.turns, .together], id: \.self) { hands in
                        Text(hands.title)
                            .font(.caption)
                            .foregroundStyle(hands == settings.sightReading.hands ? .secondary : .tertiary)
                            .frame(width: 96)
                    }
                }
                ForEach(Array((-7...7).reversed()), id: \.self) { fifths in
                    let key = KeySignature(fifths: fifths)!
                    GridRow {
                        Text(key.name)
                            .font(.callout)
                            .foregroundStyle(practised.contains(key) ? .secondary : .tertiary)
                            .frame(minWidth: 130, alignment: .leading)
                        ForEach(Clef.allCases, id: \.self) { clef in
                            HeatmapCell(label: key.majorTonic.description,
                                        stats: book.entries[PhraseItem.statsKey(clef: clef, key: key)],
                                        name: "\(key.majorTonic) major, \(clef.title.lowercased()) clef")
                                .frame(width: 96, height: 36)
                        }
                        ForEach([PhraseHands.turns, .together], id: \.self) { hands in
                            HeatmapCell(label: key.majorTonic.description,
                                        stats: book.entries[PhraseItem.statsKey(hands: hands, key: key)],
                                        name: "\(key.majorTonic) major, both hands, \(hands.title.lowercased())")
                                .frame(width: 96, height: 36)
                        }
                    }
                }
            }
        }
    }
}

// MARK: Settings

struct SightReadingSettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        let value = settings.value
        Form {
            Section {
                PhraseStaffPicker(settings: $settings.value.sightReading)
                if value.sightReading.hands != .one { PhraseHandsPicker(hands: $settings.value.sightReading.hands) }
                Picker("Length", selection: $settings.value.sightReading.length) {
                    ForEach(PhraseLength.allCases, id: \.self) { Text($0.title) }
                }
                PhraseRhythmPicker(settings: $settings.value.sightReading)
            } header: {
                Text("Phrases")
            } footer: {
                Text("Play the notes in order, in the written octave. At your own pace, the app waits for the right note; the rhythm is there to read, and is only judged when you play with the beat. With both staves, the hands take turns bar by bar, or one plays long notes under the other’s melody.")
            }

            TempoSettingsSection(tempo: $settings.value.sightReading.tempo)

            Section {
                ForEach(value.sightReading.clefs, id: \.self) { clef in
                    let range = value.phraseRange(for: clef)
                    LabeledContent("\(clef.title) range", value: "\(range.low.name(value.octaveNaming)) to \(range.high.name(value.octaveNaming))")
                }
                LabeledContent("Keys", value: value.keySignatures.signatures.map { "\($0.majorTonic)" }.joined(separator: ", "))
            } header: {
                Text("From Other Modes")
            } footer: {
                Text(value.phraseRangeIsTooNarrow
                     ? "Your custom range in Note Identification has fewer than \(PhraseGenerator.minimumRangeSize) notes, too few for a melody, so phrases use the default range."
                     : "The range is the one set for this clef in Note Identification, and the major keys follow the number of sharps or flats set under Keys. Notes you often miss in Note Identification come up more.")
            }
        }
        .formStyle(.grouped)
    }
}
