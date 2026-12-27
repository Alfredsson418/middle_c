import MiddleCCore
import SwiftUI

/// Play It Back: a note sounds (after a reference C, by default) and you find it on the keyboard by ear.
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
                    Picker("Octave", selection: $settings.value.playBack.octaveMode) {
                        ForEach(OctaveMode.allCases, id: \.self) { Text($0.title) }
                    }
                    .pickerStyle(.segmented)
                    .fixedSize()
                    .help("Any Octave: the right note anywhere counts. Given Octave: only the exact key.")
                }
                ToolbarItem {
                    Toggle("Black Keys", systemImage: "pianokeys", isOn: $settings.value.playBack.includeBlackKeys)
                        .help("Include black keys")
                }
            }
            ToolbarItem {
                Toggle("Reference C", systemImage: "tuningfork", isOn: $settings.value.playBack.playReference)
                    .help("Play C before each note, to hear the note relative to it")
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
                    .help("Skip to the next note (Return)")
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
        guard let accuracy = session.accuracy else { return "Listen, then play the note" }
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

/// Before an answer: a speaker and "Listen". After: the note's name, green or red, and what was played.
private struct PlayBackPrompt: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(PlayBackController.self) private var quiz

    var body: some View {
        let naming = settings.value.octaveNaming
        VStack(spacing: 8) {
            if let attempt = quiz.lastAttempt {
                Text(attempt.item.name(naming))
                    .font(.system(size: 120, weight: .semibold, design: .rounded))
                    .foregroundStyle(attempt.isCorrect ? Color.green : .red)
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
                Text(settings.value.playBack.playReference
                     ? "C, then the note. Play the note. Space to hear it again."
                     : "Play the note you hear. Space to hear it again.")
                    .font(.title3)
                    .foregroundStyle(.tertiary)
                    .frame(height: 36)
            }
        }
        .animation(.easeOut(duration: 0.15), value: quiz.lastAttempt)
    }

    private func playedName(_ attempt: PlayBackController.Attempt, _ naming: OctaveNaming) -> String {
        let played = SpelledPitch(midi: Int(attempt.played))
        return attempt.item.octaveMatters ? played.name(naming) : played.pitchClassName
    }
}

/// No note names on the keys (the ear finds the note, not the eye). The reference C isn't marked either.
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
        guard let attempt = quiz.lastAttempt,
              let target = attempt.targetKey(octaveMatters: attempt.item.octaveMatters) else { return [:] }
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
                            isPractised: playBack.octaveMode == .any) { cell($0, octaveMatters: false, naming) }
                NameHeatmap(title: "Given Octave", octaves: playBack.octaves, rows: rows, naming: naming,
                            isPractised: playBack.octaveMode == .given) { cell($0, octaveMatters: true, naming) }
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
