import MiddleCCore
import SwiftUI

/// Rhythm Reading: a written rhythm, a count-in, and the click. Play it on any key; only when you play counts.
struct RhythmPracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(RhythmController.self) private var rhythm
    @State private var showsTempo = false

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                if let pattern = rhythm.pattern {
                    RhythmStaffView(pattern: pattern, results: rhythm.run?.judge.results ?? [])
                        .frame(maxWidth: 860, maxHeight: 280)
                }
                RhythmStatusRow()
                    .frame(height: 84)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            RhythmKeyboard()
                .frame(height: 130)
                .padding(12)
        }
        .navigationTitle("Rhythm Reading")
        .navigationSubtitle(sessionSummary)
        .toolbar {
            ToolbarItem {
                Button(rhythm.isRunning ? "Stop" : "Start", systemImage: rhythm.isRunning ? "stop.fill" : "play.fill") {
                    rhythm.startOrStop()
                }
                .keyboardShortcut(.space, modifiers: [])
                .help(rhythm.isRunning ? "Stop (Space)" : "Start the count-in (Space, or any key on the keyboard)")
            }
            ToolbarItem {
                Button("\(settings.value.rhythm.bpm) BPM") { showsTempo = true }
                    .monospacedDigit()
                    .help("Tempo, meter and length")
                    .popover(isPresented: $showsTempo, arrowEdge: .bottom) {
                        Form { RhythmTimeRows() }
                            .formStyle(.grouped)
                            .scrollDisabled(true)
                            .frame(width: 400)
                            .fixedSize(horizontal: false, vertical: true)
                    }
            }
            ToolbarItem {
                Picker("Level", systemImage: "music.note.list", selection: $settings.value.rhythm.level) {
                    ForEach(RhythmLevel.allCases, id: \.self) { Text($0.title) }
                }
                .pickerStyle(.menu)
                .help("Which note values come up. Each level includes the ones before.")
            }
            if let fake = input.fake {
                ToolbarItem {
                    Menu("Debug", systemImage: "ladybug") {
                        Button("Play It Clean") { debugPlay(fake, clean: true) }
                            .keyboardShortcut("1", modifiers: .command)
                        Button("Play It With Mistakes") { debugPlay(fake, clean: false) }
                            .keyboardShortcut("2", modifiers: .command)
                    }
                    .help("Fake input (debug mode)")
                }
            }
            ToolbarItem {
                Button("Next", systemImage: "forward") { rhythm.next() }
                    .keyboardShortcut(.return, modifiers: [])
                    .help("Go to another rhythm (Return)")
            }
            ToolbarItem {
                Button("New Session", systemImage: "arrow.counterclockwise") { rhythm.resetSession() }
                    .help("Reset session score")
            }
        }
        .onAppear { rhythm.activate() }
        .onDisappear { rhythm.deactivate() }
        .onChange(of: settings.value) { rhythm.settingsChanged() }
    }

    /// Plays the rhythm in real time. With mistakes: the second note late, the last one missing.
    private func debugPlay(_ fake: FakeInputSource, clean: Bool) {
        guard let pattern = rhythm.pattern else { return }
        rhythm.start()
        Task {
            while rhythm.phase == .countIn { try? await Task.sleep(for: .milliseconds(5)) }
            guard let grid = rhythm.run?.grid else { return }
            for (index, beat) in pattern.onsets.enumerated() where clean || index < pattern.onsets.count - 1 {
                try? await Task.sleep(until: grid.time(ofBeat: beat) + .milliseconds(!clean && index == 1 ? 75 : 0),
                                      tolerance: .zero, clock: .continuous)
                guard rhythm.isRunning else { return }
                fake.tap(60)
            }
        }
    }

    private var sessionSummary: String {
        guard rhythm.playedCount > 0 else { return "Play the rhythm with the click, on any key" }
        return "\(rhythm.cleanCount) of \(rhythm.playedCount) clean"
    }
}

/// Tempo, meter, length and click volume, for the toolbar popover.
struct RhythmTimeRows: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        TempoRow(bpm: $settings.value.rhythm.bpm)
        Picker("Meter", selection: $settings.value.rhythm.beatsPerBar) {
            ForEach(RhythmSettings.beatsPerBarChoices, id: \.self) { Text(verbatim: "\($0)/4").tag($0) }
        }
        Picker("Length", selection: $settings.value.rhythm.bars) {
            ForEach(RhythmSettings.barChoices, id: \.self) { Text("\($0) bars").tag($0) }
        }
        LabeledContent("Click volume") { Slider(value: $settings.value.metronome.volume, in: 0...1).labelsHidden() }
    }
}

/// What to do next, the count-in, the beat while playing, and how it went.
private struct RhythmStatusRow: View {
    @Environment(RhythmController.self) private var rhythm

    var body: some View {
        VStack(spacing: 6) {
            switch rhythm.phase {
            case .waiting:
                if let problem = rhythm.metronome.problem {
                    Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                } else {
                    Text("Play any key, or press Space, to start the count-in")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            case .countIn: CountIn(metronome: rhythm.metronome)
            case .playing(let run):
                // The last beat of the count-in belongs to the run already.
                if run.judge.results.allSatisfy({ $0 == .pending }), ContinuousClock.now < run.grid.start {
                    CountIn(metronome: rhythm.metronome)
                } else {
                    BeatLights(metronome: rhythm.metronome)
                }
            case .finished(let run): RhythmFeedback(run: run)
            }
        }
    }
}

/// The count: 1, 2, 3, 4.
private struct CountIn: View {
    let metronome: Metronome

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30)) { _ in
            let beat = metronome.grid.map { Int($0.beat(at: .now).rounded(.down)) } ?? -1
            Text(verbatim: beat < 0 ? " " : "\(beat % metronome.settings.beatsPerBar + 1)")
                .font(.system(size: 44, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.tint)
        }
        .accessibilityHidden(true)
    }
}

/// After a run: the score, the tendency, and what the next key does.
struct RhythmFeedback: View {
    let run: RhythmRun

    var body: some View {
        VStack(spacing: 6) {
            Text(Self.text(for: run))
                .font(.title2.weight(.semibold))
                .foregroundStyle(run.isClean ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
            if let tendency = Self.tendency(run) {
                Text(tendency).foregroundStyle(.secondary)
            }
            Text(run.isClean ? "Play any key for the next rhythm"
                             : "Play any key to try again, or press Return for another rhythm")
                .font(.callout)
                .foregroundStyle(.tertiary)
        }
    }

    /// "5 on time, 1 late, 1 missed".
    static func text(for run: RhythmRun) -> String {
        if run.isClean { return "Every note on time" }
        let summary = run.summary
        let parts = [(summary.onTime, "on time"), (summary.early, "early"), (summary.late, "late"),
                     (summary.missed, "missed"), (summary.extra, "extra")]
        return parts.filter { $0.0 > 0 }.map { "\($0.0) \($0.1)" }.joined(separator: ", ")
    }

    /// Which way the playing leans, once it's more than a hair.
    static func tendency(_ run: RhythmRun) -> String? {
        guard let average = run.judge.averageOffset else { return nil }
        let milliseconds = Int((average.seconds * 1000).rounded())
        guard abs(milliseconds) >= 15 else { return "Right on the beat on average" }
        return "On average \(abs(milliseconds)) ms \(milliseconds < 0 ? "early" : "late")"
    }
}

/// Any key taps the rhythm, so nothing is marked: it's here to be clicked, and to show the Mac keys that play.
private struct RhythmKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        let typing = input.musicalTyping
        PianoKeyboardView(
            range: PianoLayout.displayRange(covering: [48...72] + (typing.isEnabled ? [typing.keyboard.playableRange] : []),
                                            minimumOctaves: 3),
            heldNotes: input.heldNotes,
            keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
            naming: settings.value.octaveNaming,
            noteNames: .cOnly,
            input: input.onScreen
        )
    }
}
