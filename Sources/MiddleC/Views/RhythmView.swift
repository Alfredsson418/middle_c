import MiddleCCore
import SwiftUI

/// Rhythm Reading: a written rhythm, a count-in, and the click. Play it on any key; only when you play counts.
struct RhythmPracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(RhythmController.self) private var rhythm
    @Environment(SoundController.self) private var sound
    @State private var showsTempo = false
    @State private var showsCalibration = false

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                if let pattern = rhythm.pattern {
                    RhythmStaffView(pattern: pattern, results: rhythm.session.run?.judge.results ?? [],
                                    labels: settings.value.rhythm.showsCounting ? .counting : .none)
                        .frame(maxWidth: 860, maxHeight: 280)
                }
                RhythmStatusRow { calibrate() }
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
        .focusedSceneValue(\.exportableScore, rhythm.pattern.map { ExportableScore($0, bpm: settings.value.rhythm.bpm) })
        .navigationSubtitle(sessionSummary)
        .toolbar {
            ToolbarItem {
                Button(rhythm.session.isRunning ? "Stop" : "Start", systemImage: rhythm.session.isRunning ? "stop.fill" : "play.fill") {
                    rhythm.startOrStop()
                }
                .keyboardShortcut(.space, modifiers: [])
                .help(rhythm.session.isRunning ? "Stop (Space)" : "Start the count-in (Space, or any key on the keyboard)")
            }
            ToolbarItem {
                Button("\(settings.value.rhythm.bpm) BPM") { showsTempo = true }
                    .monospacedDigit()
                    .help("Tempo, meter and length")
                    .popover(isPresented: $showsTempo, arrowEdge: .bottom) {
                        Form {
                            RhythmTimeRows()
                            LabeledContent("Sound delay") {
                                Button("Calibrate…") {
                                    showsTempo = false
                                    calibrate()
                                }
                            }
                            .help("If notes you play on time are marked late, as with Bluetooth headphones")
                        }
                            .formStyle(.grouped)
                            .scrollDisabled(true)
                            .frame(width: 400)
                            .fixedSize(horizontal: false, vertical: true)
                    }
            }
            if !hasFixedSetup {
                ToolbarItem {
                    Menu("Level and Feel", systemImage: "music.note.list") {
                        Picker("Level", selection: $settings.value.rhythm.level) {
                            ForEach(RhythmLevel.allCases, id: \.self) { Text($0.title) }
                        }
                        .pickerStyle(.inline)
                        RhythmFeelPicker().pickerStyle(.inline)
                    }
                    .help("Which note values come up, and whether eighths swing")
                }
            }
            ToolbarItem {
                Button("Listen", systemImage: "speaker.wave.2") {
                    rhythm.listen { [sound] in sound.play(60, length: $0) }
                }
                .disabled(sound.isSilent || rhythm.session.isRunning)
                .help("Hear how the rhythm goes")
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
        .sheet(isPresented: $showsCalibration) { CalibrationSheet() }
        .onAppear { rhythm.activate() }
        .onDisappear { rhythm.deactivate() }
        .onChange(of: settings.value) { rhythm.settingsChanged() }
    }

    /// Plays the rhythm in real time. With mistakes: the second note late, the last one missing.
    private func debugPlay(_ fake: FakeInputSource, clean: Bool) {
        guard let pattern = rhythm.pattern else { return }
        rhythm.start()
        Task {
            while rhythm.session.phase == .countIn { try? await Task.sleep(for: .milliseconds(5)) }
            guard let grid = rhythm.session.run?.grid else { return }
            for (index, beat) in pattern.heardOnsets.enumerated() where clean || index < pattern.onsets.count - 1 {
                try? await Task.sleep(until: grid.time(ofBeat: beat) + .milliseconds(!clean && index == 1 ? 75 : 0),
                                      tolerance: .zero, clock: .continuous)
                guard rhythm.session.isRunning else { return }
                fake.tap(60)
            }
        }
    }

    private func calibrate() {
        rhythm.startCalibration()
        showsCalibration = true
    }

    private var sessionSummary: String {
        guard rhythm.playedCount > 0 else { return "Play the rhythm with the click, on any key" }
        return "\(rhythm.cleanCount) of \(rhythm.playedCount) clean"
    }
}

/// Straight or swung. Only levels with eighths and nothing shorter can swing.
struct RhythmFeelPicker: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Picker("Feel", selection: $settings.value.rhythm.feel) {
            ForEach(RhythmFeel.allCases, id: \.self) { Text($0.title) }
        }
        .disabled(!settings.value.rhythm.level.canSwing)
    }
}

/// Tempo, meter, length and click volume, for the toolbar popover.
struct RhythmTimeRows: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup

    var body: some View {
        @Bindable var settings = settings
        TempoRow(bpm: $settings.value.rhythm.bpm)
        if !hasFixedSetup {
            Picker("Meter", selection: $settings.value.rhythm.beatsPerBar) {
                ForEach(RhythmSettings.beatsPerBarChoices, id: \.self) { Text(verbatim: settings.value.rhythm.level.meter(beats: $0)).tag($0) }
            }
            Picker("Length", selection: $settings.value.rhythm.bars) {
                ForEach(RhythmSettings.barChoices, id: \.self) { Text("\($0) bars").tag($0) }
            }
        }
        LabeledContent("Click volume") { Slider(value: $settings.value.metronome.volume, in: 0...1).labelsHidden() }
    }
}

/// What to do next, the count-in, the beat while playing, and how it went.
private struct RhythmStatusRow: View {
    let calibrate: () -> Void
    @Environment(RhythmController.self) private var rhythm

    var body: some View {
        VStack(spacing: 6) {
            switch rhythm.session.phase {
            case .waiting:
                if let problem = rhythm.session.metronome.problem {
                    Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                } else {
                    Text("Play any key, or press Space, to start the count-in")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            case .listening, .countIn, .playing: RhythmBeat(session: rhythm.session, size: 44)
            case .finished(let run): RhythmFeedback(run: run, calibrate: calibrate)
            }
        }
    }
}

/// While a rhythm runs: the count-in as numbers, then a light per beat.
struct RhythmBeat<Run: TimedRun>: View {
    let session: BeatSession<Run>
    var size: CGFloat = 28

    var body: some View {
        switch session.phase {
        case .countIn: CountIn(metronome: session.metronome, size: size)
        case .playing(let run):
            // The last beat of the count-in belongs to the run already.
            if !run.hasBegun, ContinuousClock.now < run.grid.start {
                CountIn(metronome: session.metronome, size: size)
            } else {
                BeatLights(metronome: session.metronome)
            }
        case .listening: BeatLights(metronome: session.metronome)
        case .waiting, .finished: EmptyView()
        }
    }
}

/// The count: 1, 2, 3, 4.
private struct CountIn: View {
    let metronome: Metronome
    let size: CGFloat

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30)) { _ in
            let beat = metronome.grid.map { Int($0.beat(at: .now).rounded(.down)) } ?? -1
            Text(verbatim: beat < 0 ? " " : "\(beat % metronome.settings.beatsPerBar + 1)")
                .font(.system(size: size, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.tint)
        }
        .accessibilityHidden(true)
    }
}

/// After a run: the score, the tendency, and what the next key does.
struct RhythmFeedback: View {
    let run: RhythmRun
    var calibrate: (() -> Void)?
    /// What the next key does, if it isn't Rhythm Reading that says it.
    var whatsNext: String?

    var body: some View {
        VStack(spacing: 6) {
            Text(Self.text(for: run))
                .font(.title2.weight(.semibold))
                .foregroundStyle(run.isClean ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
            if let tendency = Self.swingHint(run) ?? Self.tendency(run) {
                HStack {
                    Text(tendency).foregroundStyle(.secondary)
                    if run.suggestsCalibration, let calibrate {
                        Button("Calibrate…", action: calibrate)
                            .controlSize(.small)
                            .help("Every note is about equally far off, which may be a delay in your headphones or keyboard")
                    }
                }
            }
            Text(whatsNext ?? (run.isClean ? "Play any key for the next rhythm"
                             : "Play any key to try again, or press Return for another rhythm"))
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

    /// Where swung notes went, when it wasn't where the swing puts them.
    static func swingHint(_ run: RhythmRun) -> String? {
        guard !run.isClean else { return nil }
        return switch run.swingLean {
        case .tooEven: "The short notes came almost evenly. Let them wait a little longer"
        case .tooLate: "The short notes came very late. Let them come a little sooner"
        case nil: nil
        }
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
struct RhythmKeyboard: View {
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

// MARK: Calibration

/// Tap along to a click; the typical distance is kept for the current sound output.
struct CalibrationSheet: View {
    @Environment(RhythmController.self) private var rhythm
    @Environment(SettingsStore.self) private var settings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 20) {
            VStack(spacing: 6) {
                Text("Calibrate").font(.title2.bold())
                Text("Sound output: \(AudioOutputDevice.current?.name ?? "None")").foregroundStyle(.secondary)
            }
            VStack(spacing: 12) { content }
                .multilineTextAlignment(.center)
                .frame(height: 110)
            LabeledContent("Click volume") { Slider(value: $settings.value.metronome.volume, in: 0...1).labelsHidden() }
                .frame(width: 280)
            Divider()
            HStack {
                Button("Cancel", role: .cancel) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Start Over") { rhythm.startCalibration() }
                if case .done(.offset) = rhythm.calibration {
                    Button("Save") {
                        rhythm.saveCalibration()
                        dismiss()
                    }
                    .keyboardShortcut(.defaultAction)
                }
            }
        }
        .padding(24)
        .frame(width: 460)
        .onDisappear { rhythm.endCalibration() }
    }

    @ViewBuilder private var content: some View {
        switch rhythm.calibration {
        case .tapping(let taps):
            if let problem = rhythm.calibrationProblem {
                Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            } else {
                Text("Listen to the click and play any key along with it, on the keyboard you practise with.")
                ProgressView(value: Double(taps.tapCount), total: Double(TapCalibration.totalTaps))
                    .frame(width: 280)
                Text("\(taps.tapCount) of \(TapCalibration.totalTaps)").monospacedDigit().foregroundStyle(.secondary)
            }
        case .done(.offset(let milliseconds)):
            Text(Self.describe(milliseconds)).font(.title3.weight(.semibold))
            Text("Everything with a click will correct for this whenever you use this sound output.").foregroundStyle(.secondary)
        case .done(.uneven):
            Text("Your taps were too uneven to measure").font(.title3.weight(.semibold))
            Text("Start over, and let the click settle in before you tap along.").foregroundStyle(.secondary)
        case .interrupted:
            Text("The sound output changed").font(.title3.weight(.semibold))
            Text("Start over to measure the new one.").foregroundStyle(.secondary)
        case nil: EmptyView()
        }
    }

    static func describe(_ milliseconds: Int) -> String {
        switch milliseconds {
        case 0: "You tap right on the click"
        case ..<0: "You tap \(-milliseconds) ms before the click"
        default: "You tap \(milliseconds) ms after the click"
        }
    }
}

// MARK: Statistics

struct RhythmStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(SettingsStore.self) private var settings
    @Environment(RhythmController.self) private var rhythm

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("This Session").font(.headline)
                    HStack(spacing: 12) {
                        StatTile(title: "Clean",
                                 value: rhythm.playedCount == 0 ? "—" : (Double(rhythm.cleanCount) / Double(rhythm.playedCount))
                                     .formatted(.percent.precision(.fractionLength(0))),
                                 detail: rhythm.playedCount == 0 ? "No rhythms yet" : "\(rhythm.cleanCount) of \(rhythm.playedCount) rhythms")
                        StatTile(title: "Off the Beat",
                                 value: rhythm.averageDistance.map { "\(Int(($0.seconds * 1000).rounded())) ms" } ?? "—",
                                 detail: "Average, early or late")
                        StatTile(title: "Rhythms", value: "\(rhythm.playedCount)",
                                 detail: "\(lifetimeFigures.formatted()) figures all time")
                    }
                }
                RhythmHeatmap(settings: settings.value.rhythm, book: stats.book)
                MasteryLegend(explanation: "Mastery combines accuracy (70%) and closeness to the beat (30%). A figure counts as right when every note in it is on time and nothing extra is played. Hover for details.")
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Rhythm Reading")
        .navigationSubtitle("Statistics")
    }

    private var lifetimeFigures: Int {
        stats.book.entries.filter { $0.key.hasPrefix(RhythmFigure.statsPrefix) }.values.reduce(0) { $0 + $1.attempts }
    }
}

/// Every figure, level by level: how it's written, and how well it goes.
struct RhythmHeatmap: View {
    let settings: RhythmSettings
    let book: StatsBook

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Figures Played on Time").font(.headline)
            ForEach(RhythmLevel.allCases, id: \.self) { row in
                line(row.title, row.newFigures, feel: .straight, isPractised: settings.level.figures.contains(row.newFigures[0]))
            }
            line("With Swing", RhythmFigure.swung, feel: .swing, isPractised: settings.heardFeel.isSwung)
        }
    }

    private func line(_ title: String, _ figures: [RhythmFigure], feel: RhythmFeel, isPractised: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.callout).foregroundStyle(isPractised ? .secondary : .tertiary)
            HStack(spacing: 8) {
                ForEach(figures, id: \.self) { figure in
                    VStack(spacing: 4) {
                        RhythmFigureView(figure: figure)
                            .frame(height: 52)
                            .opacity(isPractised ? 1 : 0.5)
                        HeatmapCell(label: "", stats: book.entries[figure.statsKey(feel)], name: figure.title + (feel.isSwung ? ", with swing" : ""),
                                    measure: .beatDistance)
                            .frame(height: 30)
                    }
                    .frame(width: 104)
                }
            }
        }
    }
}

// MARK: Settings

struct RhythmSettingsForm: View {
    @Environment(SettingsStore.self) private var settings
    @State private var output = AudioOutputDevice.current

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section {
                Picker("Level", selection: $settings.value.rhythm.level) {
                    ForEach(RhythmLevel.allCases, id: \.self) { Text($0.title) }
                }
                RhythmFeelPicker()
                RhythmTimeRows()
                Toggle("Show the count under the notes", isOn: $settings.value.rhythm.showsCounting)
            } header: {
                Text("Rhythms")
            } footer: {
                Text("The first four levels each include the ones before; Triplets mixes them with quarters and eighths. In 6/8 the click is a dotted quarter, three eighths long, and 9/8 and 12/8 are there too. Note values you often miss come up more. With swing, pairs of eighths go long-short; it’s for Eighths and Dotted and Off-Beat. The click volume is shared with the metronome in Play Freely.")
            }

            CrossRhythmSettingsSection()

            Section {
                Picker("On time", selection: $settings.value.rhythm.strictness) {
                    ForEach(RhythmStrictness.allCases, id: \.self) { Text($0.title) }
                }
                LabeledContent("Correction") {
                    HStack {
                        Text(correction).foregroundStyle(.secondary)
                        if let output, settings.value.rhythm.calibrations[output.uid] != nil {
                            Button("Reset") { settings.value.rhythm.calibrations[output.uid] = nil }
                        }
                    }
                }
            } header: {
                Text("Timing")
            } footer: {
                Text("If notes you play on time are marked late, your headphones or keyboard add a delay. To correct for it, click the tempo on the Rhythm Reading practice screen, then Calibrate. Each sound output has its own correction; this one is for \(output?.name ?? "the current output").")
            }
        }
        .formStyle(.grouped)
        .onAppear { output = .current }
    }

    private var correction: String {
        guard let output, let milliseconds = settings.value.rhythm.calibrations[output.uid] else { return "Not calibrated" }
        return "\(abs(milliseconds)) ms \(milliseconds < 0 ? "early" : "late")"
    }
}
