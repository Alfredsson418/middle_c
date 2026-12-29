import MiddleCCore
import SwiftUI

/// Chord Backing: a chart of chords to play, first at any speed, and then under the band's melody.
struct BackingPracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(BackingController.self) private var backings
    @Environment(Band.self) private var band

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            BackingContent()
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            BackingKeyboard()
                .frame(height: 150)
                .padding(12)
        }
        .navigationTitle("Chord Backing")
        .navigationSubtitle(subtitle)
        .toolbar {
            ToolbarItem { BackingMenu(settings: $settings.value.backing, isFixed: hasFixedSetup) }
            ToolbarItem {
                BandTempoMenu(bpm: $settings.value.backing.bpm, range: BackingSettings.tempoRange, follows: $settings.value.backing.tempoFollows,
                              volume: $settings.value.backing.bandVolume)
            }
            if let fake = input.fake {
                ToolbarItem {
                    Menu("Debug", systemImage: "ladybug") {
                        Button("Play Next Chord") { playNext(fake, offset: 0) }.keyboardShortcut("1", modifiers: .command)
                        Button("Miss Next Chord") { playNext(fake, offset: 1) }.keyboardShortcut("2", modifiers: .command)
                    }
                    .help("Fake input (debug mode)")
                }
            }
        }
        .goesOnWithMiddleC { backings.goOn($0) }
        .onAppear { backings.activate() }
        .onDisappear { backings.deactivate() }
        .onChange(of: settings.value.backing) { backings.settingsChanged() }
        .onChange(of: settings.value.backing.bandVolume) { band.volume = settings.value.backing.bandVolume }
        .onChange(of: settings.value.backing.bpm) { backings.tempoChanged() }
        .onChange(of: settings.value.backing.tempoFollows) { backings.followTempo() }
        .onChange(of: input.isPracticePaused) { if input.isPracticePaused { backings.stopBand() } }
    }

    private var subtitle: String {
        guard !backings.session.attempts.isEmpty else { return "Play each chord, at any speed" }
        return "\(backings.session.correctCount) of \(backings.session.attempts.count) without a slip"
    }

    private func playNext(_ fake: FakeInputSource, offset: Int) {
        guard let item = backings.item, let current = backings.current else { return }
        fake.chord(item.backing.chords[current].keys(settings.value.backing.shape).map { UInt8($0 + offset) })
    }
}

/// Which backing, and how much help.
private struct BackingMenu: View {
    @Binding var settings: BackingSettings
    let isFixed: Bool
    @Environment(BackingController.self) private var backings
    @Environment(StatsController.self) private var stats

    var body: some View {
        Menu("Backings", systemImage: "slider.horizontal.3") {
            ForEach(BackingLevel.allCases.filter { level in settings.candidates().contains { $0.backing.level == level } }, id: \.self) { level in
                Section(level.title) {
                    ForEach(settings.candidates().filter { $0.backing.level == level }, id: \.self) { item in
                        Toggle(isOn: Binding { backings.item == item } set: { _ in backings.choose(item) }) {
                            Text(item.backing.title)
                            if (stats.book[item]?.correct ?? 0) > 0 { Text("Played through") }
                        }
                    }
                }
            }
            Section("Help") {
                Toggle("Light the Chord’s Keys", isOn: $settings.lightsKeys)
                Picker("Shape", selection: $settings.shape) {
                    ForEach(BackingShape.allCases, id: \.self) { Text($0.title) }
                }
            }
        }
        .help("Choose a backing, and which keys are shown for its chords")
    }
}

private struct BackingContent: View {
    @Environment(BackingController.self) private var backings
    @Environment(Band.self) private var band

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 16) {
                Button("Previous Backing", systemImage: "chevron.left") { backings.move(by: -1) }
                    .keyboardShortcut(.leftArrow, modifiers: .command)
                    .help("The backing before this one (⌘←)")
                VStack(spacing: 2) {
                    Text(backings.item?.backing.title ?? " ")
                        .font(.system(size: 30, weight: .semibold, design: .rounded))
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                    Text(backings.item?.backing.bandTune.style.title ?? " ").foregroundStyle(.secondary)
                }
                .frame(minWidth: 380)
                Button("Next Backing", systemImage: "chevron.right") { backings.move(by: 1) }
                    .keyboardShortcut(.rightArrow, modifiers: .command)
                    .help("The next backing (⌘→)")
            }
            .labelStyle(.iconOnly)
            .controlSize(.large)
            .padding(.top, 16)

            if let item = backings.item {
                Spacer(minLength: 0)
                BackingChart(chords: item.backing.chords, colors: backings.colors, current: backings.current)
                Spacer(minLength: 0)
                BackingFeedback(item: item, current: backings.current, attempt: backings.lastAttempt, hint: backings.hint,
                                isWithBand: backings.isWithBand, isCountingIn: band.bar == nil, lastRound: backings.lastRound, tempo: backings.tempo)
                    .frame(height: 100)
                if let problem = band.problem { Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange) }
                BackingActions().frame(height: 40).padding(.bottom, 12)
            }
        }
    }
}

/// The chords, four bars to a line. The one to play is framed, and those played are coloured.
struct BackingChart: View {
    let chords: [SpelledChord]
    let colors: [Color?]
    let current: Int?

    var body: some View {
        PageGrid(columns: .fixed(count: min(4, chords.count), width: 130), spacing: 8) {
            ForEach(chords.indices, id: \.self) { index in
                let color = colors.indices.contains(index) ? colors[index] : nil
                Text(chords[index].symbol)
                    .font(.title2.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .foregroundStyle(color.map { AnyShapeStyle($0) } ?? AnyShapeStyle(.primary))
                    .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 8))
                    .overlay { if index == current { RoundedRectangle(cornerRadius: 8).strokeBorder(.tint, lineWidth: 2.5) } }
                    .id(index)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Chords: \(chords.map(\.name).joined(separator: ", "))")
        .accessibilityValue(current.map { "Now \(chords[$0].name), bar \($0 + 1) of \(chords.count)" } ?? "")
    }
}

struct BackingFeedback: View {
    let item: BackingItem
    let current: Int?
    let attempt: Quiz<BackingItem>.Attempt?
    var hint: String?
    var isWithBand = false
    var isCountingIn = false
    var lastRound: BackingRun?
    var tempo: FollowingTempo?

    var body: some View {
        VStack(spacing: 4) {
            if let current {
                let chord = item.backing.chords[current]
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text(chord.symbol).font(.system(size: 40, weight: .semibold, design: .rounded))
                    Text(chord.noteNames).font(.title2).foregroundStyle(.secondary)
                    if isWithBand {
                        Text("then \(item.backing.chords[(current + 1) % item.backing.chords.count].symbol)").font(.title2).foregroundStyle(.tertiary)
                    }
                }
                Text(isWithBand ? news : hint ?? (current == 0 ? "Anywhere on the keyboard, together or one note at a time" : " ")).foregroundStyle(.secondary)
            } else if let attempt {
                Text(attempt.isCorrect ? "That’s every chord!" : "You found every chord").font(.title2.weight(.semibold))
                    .foregroundStyle(attempt.isCorrect ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
                Text(attempt.isCorrect ? "Without a slip" : "After \(attempt.slips)").foregroundStyle(.secondary)
            }
        }
        .font(.title3)
        .lineLimit(1)
        .contentTransition(.opacity)
    }

    private var news: String {
        if isCountingIn, lastRound == nil {
            return "\(item.backing.bandTune.beatsPerBar == 3 ? "Three" : "Four") clicks, and then you’re in. One chord for each bar, in any rhythm you like."
        }
        guard let lastRound else { return "The melody is the band’s. Yours is to be there under it." }
        return [lastRound.summary, tempo?.news].compactMap(\.self).joined(separator: ". ")
    }
}

private struct BackingActions: View {
    @Environment(BackingController.self) private var backings

    var body: some View {
        HStack(spacing: 12) {
            if backings.isWithBand {
                Button("Stop the Band", systemImage: "stop.fill") { backings.stopBand() }.keyboardShortcut("b", modifiers: .command)
            } else {
                let isDone = backings.lastAttempt != nil
                if backings.bandIsReady {
                    let button = Button("Play with the Band", systemImage: "music.quarternote.3") { backings.startBand() }
                        .keyboardShortcut("b", modifiers: .command)
                    if isDone { button.buttonStyle(.borderedProminent) } else { button }
                    if isDone { MiddleCHint() }
                }
                if isDone {
                    if backings.bandIsReady {
                        Button("Play Again") { backings.playAgain() }
                    } else {
                        Button("Play Again") { backings.playAgain() }.buttonStyle(.borderedProminent)
                        MiddleCHint()
                    }
                    Button("Next Backing") { backings.move(by: 1) }
                }
            }
        }
        .controlSize(.large)
    }
}

/// The chord's keys are lit, and turn green while they're held.
private struct BackingKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(BackingController.self) private var backings

    var body: some View {
        let typing = input.musicalTyping
        PianoKeyboardView(
            range: PianoLayout.displayRange(covering: [48...78] + (typing.isEnabled ? [typing.keyboard.playableRange] : []), minimumOctaves: 3),
            heldNotes: input.heldNotes, marks: marks, keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
            naming: settings.value.octaveNaming, input: input.onScreen)
    }

    private var marks: [UInt8: Color] {
        var marks: [UInt8: Color] = [:]
        for key in backings.litKeys { marks[UInt8(clamping: key)] = .accentColor }
        // In any octave, as that's what counts.
        if let current = backings.current, let chord = backings.item?.backing.chords[current] {
            for key in input.heldNotes where chord.contains(Int(key)) { marks[key] = .green }
        }
        return marks
    }
}

// MARK: Statistics

struct BackingStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(BackingController.self) private var backings

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                SessionSummary(session: backings.session, lifetimeAttempts: lifetimeAttempts, timeTitle: "Time per Chord")
                BackingHeatmap(book: stats.book)
                MasteryLegend()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Chord Backing")
        .navigationSubtitle("Statistics")
    }

    private var lifetimeAttempts: Int {
        stats.book.entries.filter { PracticeHistory.modeID(ofKey: $0.key) == BackingItem.mode }.values.reduce(0) { $0 + $1.attempts }
    }
}

struct BackingHeatmap: View {
    let book: StatsBook

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            ForEach(BackingLevel.allCases.filter { $0 != .all }, id: \.self) { level in
                VStack(alignment: .leading, spacing: 8) {
                    Text(level.title).font(.headline)
                    PageGrid(columns: .adaptive(minimum: 170), spacing: 6) {
                        ForEach(Backing.all.filter { $0.level == level }) { backing in
                            HeatmapCell(label: backing.title, stats: book[BackingItem(backing)], name: backing.title).frame(height: 34)
                        }
                    }
                }
            }
        }
    }
}

// MARK: Settings

struct BackingSettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section {
                Picker("Backings", selection: $settings.value.backing.level) {
                    ForEach(BackingLevel.allCases, id: \.self) { Text($0.title) }
                }
            }
            Section {
                Toggle("Light the chord’s keys", isOn: $settings.value.backing.lightsKeys)
                Picker("Shape", selection: $settings.value.backing.shape) {
                    ForEach(BackingShape.allCases, id: \.self) { Text($0.title) }
                }
            } header: {
                Text("Help")
            } footer: {
                Text("With the root lowest, every chord has the same shape. Close together, the hand hardly moves. Your own way of playing a chord always counts, in any octave.")
            }
            Section {
                TempoRow(bpm: $settings.value.backing.bpm, range: BackingSettings.tempoRange)
                Toggle("Follow my playing", isOn: $settings.value.backing.tempoFollows)
                LabeledContent("Volume") { Slider(value: $settings.value.backing.bandVolume, in: 0...1).labelsHidden() }
            } header: {
                Text("Band")
            } footer: {
                Text("The band joins in once you’ve played the chords through. When it follows your playing, it gets a little faster after each round with every chord, and slower after two hard rounds.")
            }
        }
        .formStyle(.grouped)
    }
}
