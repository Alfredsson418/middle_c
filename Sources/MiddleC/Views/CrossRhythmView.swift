import MiddleCCore
import SwiftUI

/// Two Against Three: a rhythm in each hand, a count-in, and the click. One key for each hand, so only the timing is left to think of.
struct CrossRhythmPracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(SoundController.self) private var sound
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(CrossRhythmController.self) private var quiz
    @Environment(RhythmController.self) private var calibration
    @State private var showsTempo = false
    @State private var showsCalibration = false

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            if let item = quiz.item {
                VStack(spacing: 10) {
                    Text(item.rhythm.title).font(.system(size: 34, weight: .semibold, design: .rounded)).padding(.top, 12)
                    Text(item.rhythm.detail).font(.title3).foregroundStyle(.secondary)
                    CrossRhythmStaff(item: item, run: quiz.session.run)
                        .frame(maxWidth: 760, maxHeight: 250)
                    Text(item.rhythm.order).font(.title3.weight(.medium))
                        .help("What you hear when both hands are right. Say it while you play.")
                    status.frame(height: 76)
                }
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Spacer()
            }
            Divider()
            CrossRhythmKeyboard()
                .frame(height: 130)
                .padding(12)
        }
        .navigationTitle("Two Against Three")
        .navigationSubtitle(quiz.playedCount == 0 ? "A different rhythm in each hand" : "\(quiz.cleanCount) of \(quiz.playedCount) clean")
        .toolbar {
            ToolbarItem {
                Button(quiz.session.isRunning ? "Stop" : "Start", systemImage: quiz.session.isRunning ? "stop.fill" : "play.fill") { quiz.startOrStop() }
                    .keyboardShortcut(.space, modifiers: [])
                    .help(quiz.session.isRunning ? "Stop (Space)" : "Start the count-in (Space, or any key on the keyboard)")
            }
            ToolbarItem {
                Button("\(settings.value.crossRhythm.bpm) BPM") { showsTempo = true }
                    .monospacedDigit()
                    .help("Tempo and click volume")
                    .popover(isPresented: $showsTempo, arrowEdge: .bottom) {
                        Form {
                            TempoRow(bpm: $settings.value.crossRhythm.bpm)
                            LabeledContent("Click volume") { Slider(value: $settings.value.metronome.volume, in: 0...1).labelsHidden() }
                            LabeledContent("Sound delay") {
                                Button("Calibrate…") {
                                    showsTempo = false
                                    quiz.deactivate()
                                    calibration.startCalibration()
                                    showsCalibration = true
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
                    Menu("Rhythms", systemImage: "slider.horizontal.3") { CrossRhythmToggles() }
                        .help("Which rhythms come up")
                }
            }
            ToolbarItem {
                Button("Listen", systemImage: "speaker.wave.2") { quiz.listen() }
                    .disabled(sound.isSilent || quiz.session.isRunning)
                    .help(sound.isSilent ? "Sound is off (Settings → Sound)" : "Hear how it goes")
            }
            if let fake = input.fake {
                ToolbarItem {
                    Menu("Debug", systemImage: "ladybug") {
                        Button("Play It Clean") { play(fake, clean: true) }.keyboardShortcut("1", modifiers: .command)
                        Button("Play It With the Hands Together") { play(fake, clean: false) }.keyboardShortcut("2", modifiers: .command)
                    }
                    .help("Fake input (debug mode)")
                }
            }
            ToolbarItem {
                Button("Next", systemImage: "forward") { quiz.next() }
                    .keyboardShortcut(.return, modifiers: [])
                    .help("Go to another rhythm (Return)")
            }
            ToolbarItem {
                Button("New Session", systemImage: "arrow.counterclockwise") { quiz.resetSession() }
                    .help("Reset session score")
            }
        }
        .sheet(isPresented: $showsCalibration, onDismiss: { quiz.activate() }) { CalibrationSheet() }
        .onAppear { quiz.activate() }
        .onDisappear { quiz.deactivate() }
        .onChange(of: settings.value) { quiz.settingsChanged() }
    }

    @ViewBuilder private var status: some View {
        switch quiz.session.phase {
        case .waiting:
            if let problem = quiz.session.metronome.problem {
                Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            } else {
                Text("Listen first. Then play any key, or press Space, to start the count-in.").font(.title3).foregroundStyle(.secondary)
            }
        case .listening, .countIn, .playing: RhythmBeat(session: quiz.session, size: 40)
        case .finished(let run): CrossRhythmFeedback(run: run)
        }
    }

    /// Unclean: the hand with fewer notes goes along with the other.
    private func play(_ fake: FakeInputSource, clean: Bool) {
        guard let item = quiz.item else { return }
        quiz.start()
        Task {
            while quiz.session.phase == .countIn { try? await Task.sleep(for: .milliseconds(5)) }
            guard let grid = quiz.session.run?.grid else { return }
            for (index, moment) in item.moments.enumerated() {
                let isSingle = !clean && moment.keys.count == 1 && index % 4 == 2
                try? await Task.sleep(until: grid.time(ofBeat: moment.beat + (isSingle ? item.rhythm.gap : 0)), tolerance: .zero, clock: .continuous)
                guard quiz.session.isRunning else { return }
                moment.keys.forEach { fake.tap(UInt8($0)) }
            }
        }
    }
}

struct CrossRhythmFeedback: View {
    let run: CrossRun

    var body: some View {
        VStack(spacing: 6) {
            Text(LocalizedStringKey(run.text))
                .font(.title3.weight(.medium))
                .foregroundStyle(run.isClean ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
                .multilineTextAlignment(.center)
                .frame(maxWidth: 680)
            Text(run.isClean ? "Play any key for the next rhythm" : "Play any key to try again, or press Return for another rhythm")
                .font(.callout).foregroundStyle(.tertiary)
        }
    }
}

struct CrossRhythmStaff: View {
    let item: CrossRhythmItem
    var run: CrossRun?

    var body: some View {
        let score = item.score, marks = marks(score)
        ScoreView(score: score, colors: marks.mapValues { [$0.color] }, symbols: marks.compactMapValues(\.symbol))
    }

    private func marks(_ score: Score) -> [Int: TempoResult.Mark] {
        guard let run else { return [:] }
        var marks: [Int: TempoResult.Mark] = [:]
        for hand in CrossRhythm.Hand.allCases {
            let events = score.events.indices.filter { score.events[$0].staff == (hand == .right ? 0 : 1) }
            for (event, mark) in zip(events, run.marks(hand)) { marks[event] = mark }
        }
        return marks
    }
}

private struct CrossRhythmKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        let typing = input.musicalTyping
        PianoKeyboardView(range: PianoLayout.displayRange(covering: [48...72] + (typing.isEnabled ? [typing.keyboard.playableRange] : []), minimumOctaves: 3),
                          heldNotes: input.heldNotes,
                          marks: [UInt8(CrossRhythmItem.leftKey): Color.accentColor.opacity(0.6), UInt8(CrossRhythmItem.rightKey): Color.accentColor.opacity(0.6)],
                          keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
                          naming: settings.value.octaveNaming, input: input.onScreen)
            .help("The left hand plays below E, the right one from E up")
    }
}

struct CrossRhythmToggles: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        ForEach(CrossRhythm.allCases, id: \.self) { rhythm in
            Toggle(rhythm.detail, isOn: Binding { settings.value.crossRhythm.rhythms.contains(rhythm) } set: { isOn in
                // At least one stays.
                if isOn { settings.value.crossRhythm.rhythms.insert(rhythm) }
                else if settings.value.crossRhythm.rhythms.count > 1 { settings.value.crossRhythm.rhythms.remove(rhythm) }
            })
        }
    }
}

// MARK: Statistics

struct CrossRhythmStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(CrossRhythmController.self) private var quiz

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("This Session").font(.headline)
                    HStack(spacing: 12) {
                        StatTile(title: "Clean", value: "\(quiz.cleanCount)", detail: quiz.playedCount == 0 ? "Nothing played yet" : "of \(quiz.playedCount) times")
                        StatTile(title: "All Time", value: attempts.formatted(), detail: "times through")
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Right Hand : Left Hand").font(.headline)
                    PageGrid(columns: .adaptive(minimum: 190), spacing: 6) {
                        ForEach(CrossRhythm.allCases, id: \.self) { rhythm in
                            HeatmapCell(label: rhythm.label, stats: stats.book[CrossRhythmItem(rhythm)], name: rhythm.detail, measure: .beatDistance).frame(height: 34)
                        }
                    }
                }
                MasteryLegend(explanation: "Mastery combines how often both hands were clean with how close to the beat the notes were.")
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Two Against Three")
        .navigationSubtitle("Statistics")
    }

    private var attempts: Int { CrossRhythm.allCases.reduce(0) { $0 + (stats.book[CrossRhythmItem($1)]?.attempts ?? 0) } }
}

// MARK: Settings

/// In the Rhythm settings.
struct CrossRhythmSettingsSection: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Section {
            CrossRhythmToggles()
            TempoRow(bpm: $settings.value.crossRhythm.bpm)
        } header: {
            Text("Two Against Three")
        } footer: {
            Text("How close counts as on time is set below, and never wider than the gap between the hands allows.")
        }
    }
}
