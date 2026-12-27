import MiddleCCore
import SwiftUI

/// Play It Back: a note, interval, chord or short melody sounds, and you find it on the keyboard by ear.
struct PlayBackPracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(SoundController.self) private var sound
    @Environment(PlayBackController.self) private var quiz

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            Group {
                if sound.isSilent {
                    ContentUnavailableView {
                        Label("Sound Is Off", systemImage: "speaker.slash")
                    } description: {
                        Text("Play It Back needs sound. Choose an output in Settings → Sound.")
                    } actions: {
                        SettingsLink { Text("Open Settings…") }
                    }
                } else {
                    PlayBackPrompt()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            PlayBackKeyboard()
                .frame(height: 160)
                .padding(12)
        }
        .navigationTitle("Play It Back")
        .navigationSubtitle(sessionSummary)
        .toolbar {
            if !hasFixedSetup {
                ToolbarItem(placement: .principal) {
                    Picker("Exercise", selection: $settings.value.playBack.exercise) {
                        ForEach(PlayBackExercise.allCases, id: \.self) { Text($0.title) }
                    }
                    .pickerStyle(.segmented)
                    .fixedSize()
                    .help("What to play back: single notes, intervals, chords or short melodies")
                }
                ToolbarItem {
                    PlayBackChoiceMenu(settings: $settings.value.playBack)
                }
            }
            if [.note, .melody].contains(settings.value.playBack.exercise) {
                ToolbarItem {
                    Toggle("Reference C", systemImage: "tuningfork", isOn: $settings.value.playBack.playReference)
                        .help("Play C first, to hear the notes relative to it")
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
                Button("Replay", systemImage: "speaker.wave.2") { quiz.repeatCurrent() }
                    .keyboardShortcut(.space, modifiers: [])
                    .disabled(quiz.lastAttempt != nil || sound.isSilent)
                    .help("Hear it again (Space)")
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
        .onChange(of: settings.value.playBack) { quiz.settingsChanged() }
    }

    private var sessionSummary: String {
        let session = quiz.session
        guard let accuracy = session.accuracy else { return "Listen, then play it back" }
        var parts = ["\(session.correctCount) of \(session.attempts.count) correct (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"]
        if let time = session.averageCorrectResponseTime {
            parts.append("avg \(time.formatted(.units(allowed: [.seconds], fractionalPart: .show(length: 1))))")
        }
        return parts.joined(separator: " · ")
    }

    private func debugAnswer(_ fake: FakeInputSource, correct: Bool) {
        guard let item = quiz.session.currentItem else { return }
        var notes = item.notes
        if !correct { notes[notes.count - 1] += 1 }
        if item.isTogether {
            fake.chord(notes.map { UInt8(clamping: $0) })
        } else {
            // A wrong note in a row doesn't end it; the right one after it does.
            for note in notes + (correct || notes.count == 1 ? [] : [item.notes.last!]) { fake.tap(UInt8(clamping: note)) }
        }
    }
}

/// What each exercise asks: which intervals, chords or lengths, and which keys.
private struct PlayBackChoiceMenu: View {
    @Binding var settings: PlayBackSettings

    var body: some View {
        Menu("Options", systemImage: "slider.horizontal.3") {
            switch settings.exercise {
            case .note:
                octave
                blackKeys("Include Black Keys")
            case .interval:
                Section("Intervals") {
                    ForEach(Array(PlayBackSettings.intervalChoices), id: \.self) { semitones in
                        Toggle(PlayBackItem.intervalName(semitones).capitalizedFirst, isOn: $settings.intervals.including(semitones))
                    }
                }
                Section("Direction") {
                    ForEach(PlayBackDirection.allCases, id: \.self) { Toggle($0.rawValue.capitalizedFirst, isOn: $settings.directions.including($0)) }
                }
                blackKeys("Start on Black Keys Too")
            case .chord:
                Section("Chords") {
                    ForEach(ChordQuality.allCases, id: \.self) { Toggle($0.title.capitalizedFirst, isOn: $settings.chordQualities.including($0)) }
                }
                blackKeys("Roots on Black Keys Too")
            case .melody:
                Section("Length") {
                    ForEach(Array(PlayBackSettings.melodyLengthChoices), id: \.self) {
                        Toggle("\($0) notes", isOn: $settings.melodyLengths.including($0))
                    }
                }
                octave
            }
        }
        .help("Choose what comes up")
    }

    private var octave: some View {
        Picker("Answer In", selection: $settings.octaveMode) {
            ForEach(OctaveMode.allCases, id: \.self) { Text($0.title) }
        }
        .pickerStyle(.inline)
    }

    private func blackKeys(_ title: String) -> some View {
        Section { Toggle(title, isOn: $settings.includeBlackKeys) }
    }
}

extension Binding {
    /// Whether an element is chosen. The last one can't be taken away, so there's always something to ask.
    @MainActor func including<Element: Hashable & Sendable>(_ element: Element) -> Binding<Bool> where Value == Set<Element> {
        Binding<Bool> {
            wrappedValue.contains(element)
        } set: { isOn in
            if isOn { wrappedValue.insert(element) } else if wrappedValue.count > 1 { wrappedValue.remove(element) }
        }
    }
}

/// Before an answer: an ear and what to do. After: the name of what was heard, green or red.
private struct PlayBackPrompt: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(PlayBackController.self) private var quiz

    var body: some View {
        let naming = settings.value.octaveNaming
        VStack(spacing: 8) {
            if let attempt = quiz.lastAttempt {
                Text(attempt.item.name(naming).capitalizedFirst)
                    .font(.system(size: attempt.item.sound == .note ? 120 : 64, weight: .semibold, design: .rounded))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .foregroundStyle(attempt.isCorrect ? Color.green : .red)
                    .frame(height: 144)
                Text(attempt.isCorrect ? " " : "You played \(playedName(attempt, naming))")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .frame(height: 36)
            } else {
                Image(systemName: "ear")
                    .font(.system(size: 96, weight: .light))
                    .foregroundStyle(.secondary)
                    .frame(height: 144)
                    .accessibilityHidden(true)
                Text(instruction)
                    .font(.title3)
                    .foregroundStyle(.tertiary)
                    .frame(height: 36)
            }
        }
        .animation(.easeOut(duration: 0.15), value: quiz.lastAttempt)
    }

    /// Where you are in an answer of several notes, once it's begun.
    private var instruction: String {
        let playBack = settings.value.playBack
        if let judge = quiz.session.judge, let item = quiz.session.currentItem, !item.isTogether, item.notes.count > 1 {
            return judge.mistakes > 0 ? "Not that one. \(judge.progress) of \(item.notes.count) found." : "\(judge.progress) of \(item.notes.count) found"
        }
        return switch playBack.exercise {
        case .note: playBack.playReference ? "C, then the note. Play the note. Space to hear it again." : "Play the note you hear. Space to hear it again."
        case .interval: "Play both notes. The first one is marked. Space to hear it again."
        case .chord: "Play the whole chord, then let go. Its root is marked. Space to hear it again."
        case .melody: playBack.playReference ? "C, then the melody. Play the melody. Space to hear it again." : "Play the melody you hear. Space to hear it again."
        }
    }

    private func playedName(_ attempt: PlayBackController.Attempt, _ naming: OctaveNaming) -> String {
        attempt.playedNotes.map { note in
            let played = SpelledPitch(midi: Int(note))
            return attempt.item.octaveMatters ? played.name(naming) : played.pitchClassName
        }.joined(separator: " ")
    }
}

/// No note names on the keys (the ear finds the note, not the eye). The reference C isn't marked either; an interval's first
/// note and a chord's root are, as what's heard is the distance from them.
private struct PlayBackKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(PlayBackController.self) private var quiz

    var body: some View {
        let typing = input.musicalTyping
        let octaves = settings.value.playBack.octaves
        let practice = (octaves.lowerBound + 1) * 12...(octaves.upperBound + 1) * 12 + 11
        PianoKeyboardView(
            range: PianoLayout.displayRange(covering: [practice] + (typing.isEnabled ? [typing.keyboard.playableRange] : []),
                                            minimumOctaves: 4),
            heldNotes: input.heldNotes,
            marks: marks,
            keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
            naming: settings.value.octaveNaming,
            noteNames: .none,
            input: input.onScreen
        )
    }

    private var marks: [UInt8: Color] {
        guard let attempt = quiz.lastAttempt else {
            guard let given = quiz.session.currentItem?.givenNote.flatMap(UInt8.init(exactly:)) else { return [:] }
            return [given: .accentColor]
        }
        if attempt.item.sound != .note {
            // A right answer may be in another octave or voicing: show the keys that were played.
            if attempt.isCorrect { return Dictionary(attempt.playedNotes.map { ($0, .green) }) { first, _ in first } }
            let target = attempt.item.notes.compactMap(UInt8.init(exactly:))
            return Dictionary(attempt.playedNotes.map { ($0, Color.red) } + target.map { ($0, .green) }) { _, last in last }
        }
        guard let target = attempt.targetKey(octaveMatters: attempt.item.octaveMatters) else { return [:] }
        var marks: [UInt8: Color] = [target: .green]
        marks[attempt.played] = attempt.isCorrect ? .green : .red
        return marks
    }
}

struct PlayBackStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(SettingsStore.self) private var settings
    @Environment(PlayBackController.self) private var quiz

    var body: some View {
        let playBack = settings.value.playBack
        let naming = settings.value.octaveNaming
        let rows: [Accidental] = playBack.includeBlackKeys ? [.sharp, .natural] : [.natural]
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                SessionSummary(session: quiz.session, lifetimeAttempts: lifetimeAttempts)
                NameHeatmap(title: "Any Octave", octaves: nil, rows: rows, naming: naming,
                            isPractised: playBack.exercise == .note && playBack.octaveMode == .any) { cell($0, octaveMatters: false, naming) }
                NameHeatmap(title: "Given Octave", octaves: playBack.octaves, rows: rows, naming: naming,
                            isPractised: playBack.exercise == .note && playBack.octaveMode == .given) { cell($0, octaveMatters: true, naming) }
                PlayBackHeatmaps(settings: playBack, book: stats.book)
                MasteryLegend()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Play It Back")
        .navigationSubtitle("Statistics")
    }

    /// Sharps only: what's heard is a key, so each black key has one cell (E♯ and B♯ are white keys).
    private func cell(_ pitch: SpelledPitch, octaveMatters: Bool, _ naming: OctaveNaming) -> HeatmapCell? {
        guard pitch.accidental != .flat, !pitch.isRareSpelling else { return nil }
        let item = PlayBackItem(midi: pitch.midiNumber, octaveMatters: octaveMatters)
        let label = item.name(naming)
        return HeatmapCell(label: label, stats: stats.book[item], name: label)
    }

    private var lifetimeAttempts: Int {
        stats.book.entries.filter { $0.key.hasPrefix(PlayBackItem.statsPrefix) }.values.reduce(0) { $0 + $1.attempts }
    }
}

/// Intervals, chords and melodies by ear. What isn't practised with the current settings is dimmed.
struct PlayBackHeatmaps: View {
    let settings: PlayBackSettings
    let book: StatsBook

    var body: some View {
        let asked = settings.statsKeys
        VStack(alignment: .leading, spacing: 10) {
            Text("Intervals").font(.headline)
            Grid(alignment: .leading, horizontalSpacing: 2, verticalSpacing: 2) {
                GridRow {
                    Text("Semitones").font(.caption).foregroundStyle(.secondary).frame(width: 72, alignment: .leading)
                    ForEach(Array(PlayBackSettings.intervalChoices), id: \.self) {
                        Text("\($0)").font(.caption).foregroundStyle(.secondary).frame(width: 42)
                    }
                }
                ForEach(PlayBackDirection.allCases, id: \.self) { direction in
                    GridRow {
                        Text(direction.rawValue.capitalizedFirst).font(.callout)
                        ForEach(Array(PlayBackSettings.intervalChoices), id: \.self) { semitones in
                            cell(PlayBackItem.intervalKey(semitones, direction), "\(semitones)",
                                 "\(PlayBackItem.intervalName(semitones)) \(direction.rawValue)", asked)
                                .frame(width: 42, height: 42)
                        }
                    }
                }
            }
        }
        VStack(alignment: .leading, spacing: 10) {
            Text("Chords").font(.headline)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 72, maximum: 72), spacing: 2)], alignment: .leading, spacing: 2) {
                ForEach(ChordQuality.allCases, id: \.self) { quality in
                    cell(PlayBackItem.chordKey(quality), "C\(quality.symbolSuffix)", quality.title, asked).frame(width: 72, height: 42)
                }
            }
            Text("Shown on C; any root counts.").font(.caption).foregroundStyle(.secondary)
        }
        VStack(alignment: .leading, spacing: 10) {
            Text("Melodies").font(.headline)
            HStack(spacing: 2) {
                ForEach(Array(PlayBackSettings.melodyLengthChoices), id: \.self) { length in
                    cell(PlayBackItem.melodyKey(length), "\(length) notes", "Melodies of \(length) notes", asked).frame(width: 72, height: 42)
                }
            }
        }
    }

    private func cell(_ key: String, _ label: String, _ name: String, _ asked: Set<String>) -> some View {
        HeatmapCell(label: label, stats: book.entries[key], name: name)
            .opacity(asked.contains(key) || book.entries[key] != nil ? 1 : 0.5)
    }
}
