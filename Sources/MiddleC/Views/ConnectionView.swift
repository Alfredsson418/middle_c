import MiddleCCore
import SwiftUI

/// Legato and Pedal: a line to join with the fingers or the pedal. Bars show how long each key was held, over how it could be.
struct ConnectionPracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(SoundController.self) private var sound
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(ConnectionController.self) private var quiz

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            ConnectionContent()
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            ConnectionKeyboard()
                .frame(height: 140)
                .padding(12)
        }
        .navigationTitle("Legato and Pedal")
        .navigationSubtitle(subtitle)
        .toolbar {
            if !hasFixedSetup {
                ToolbarItem {
                    Menu("Ways to Join", systemImage: "slider.horizontal.3") {
                        Section("With the Fingers") {
                            ForEach(Joining.allCases.filter { !$0.usesPedal }, id: \.self) { JoiningToggle(joining: $0, picked: $settings.value.connection.joinings) }
                        }
                        Section("With the Pedal") {
                            ForEach(Joining.allCases.filter(\.usesPedal), id: \.self) { JoiningToggle(joining: $0, picked: $settings.value.connection.joinings) }
                        }
                    }
                    .help("Which ways of joining notes come up")
                }
            }
            ToolbarItem {
                Button(quiz.isListening ? "Stop" : "Listen", systemImage: quiz.isListening ? "stop.fill" : "speaker.wave.2") { quiz.listen() }
                    .keyboardShortcut(.space, modifiers: [])
                    .disabled(sound.isSilent)
                    .help(sound.isSilent ? "Sound is off (Settings → Sound)" : "Hear how it could sound (Space)")
            }
            if let fake = input.fake {
                ToolbarItem {
                    Menu("Debug", systemImage: "ladybug") {
                        Button("Play It as Asked") { play(fake, well: true) }.keyboardShortcut("1", modifiers: .command)
                        Button("Play It Unjoined") { play(fake, well: false) }.keyboardShortcut("2", modifiers: .command)
                    }
                    .help("Fake input (debug mode)")
                }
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
        .onChange(of: settings.value.connection) { quiz.settingsChanged() }
    }

    private var subtitle: String {
        guard let accuracy = quiz.session.accuracy else { return "From one note to the next" }
        return "\(quiz.session.correctCount) of \(quiz.session.attempts.count) on the first try (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"
    }

    private func play(_ fake: FakeInputSource, well: Bool) {
        guard let take = quiz.item?.example else { return }
        for note in take.notes {
            Task {
                try? await Task.sleep(for: .seconds(note.on + 0.1))
                fake.send(NoteEvent(kind: .on, midiNote: UInt8(clamping: note.key), velocity: 80, source: .debug))
                try? await Task.sleep(for: .seconds(well ? (note.off ?? note.on) - note.on : 0.42))
                fake.send(NoteEvent(kind: .off, midiNote: UInt8(clamping: note.key), velocity: 0, source: .debug))
            }
        }
        guard well else { return }
        for pedal in take.pedal {
            Task {
                try? await Task.sleep(for: .seconds(pedal.down + 0.1))
                fake.pedal(127)
                try? await Task.sleep(for: .seconds((pedal.up ?? pedal.down) - pedal.down))
                fake.pedal(0)
            }
        }
    }
}

private struct JoiningToggle: View {
    let joining: Joining
    @Binding var picked: Set<Joining>

    var body: some View {
        Toggle(joining.title, isOn: Binding { picked.contains(joining) } set: { isOn in
            // At least one stays.
            if isOn { picked.insert(joining) } else if picked.count > 1 { picked.remove(joining) }
        })
    }
}

private struct ConnectionContent: View {
    @Environment(ConnectionController.self) private var quiz

    var body: some View {
        if let item = quiz.item {
            VStack(spacing: 10) {
                Text(item.joining.title).font(.system(size: 34, weight: .semibold, design: .rounded)).padding(.top, 12)
                Text(item.joining.instruction).font(.title3).foregroundStyle(.secondary)
                ConnectionStaff(item: item, position: quiz.position)
                    .frame(maxWidth: 620, maxHeight: item.isOnTwoStaves ? 190 : 120)
                ConnectionChart(item: item, take: quiz.recorder?.take ?? quiz.last?.take, isRight: quiz.last?.reading.isRight)
                    .frame(maxWidth: 560, minHeight: 100, maxHeight: 170)
                Text(text)
                    .font(.title3)
                    .foregroundStyle(quiz.isDone ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 640)
            }
        }
    }

    private var text: String {
        if let hint = quiz.hint { return hint }
        if quiz.recorder?.waitsForPedal == true { return "Let the pedal up to end." }
        guard let reading = quiz.last?.reading else { return quiz.item?.joining.usesPedal == true ? "The pedal is the right one of the three, or ⇧ on the Mac’s keyboard." : " " }
        return reading.isRight ? reading.text : "\(reading.text) Play it again when you like."
    }
}

extension ConnectionItem {
    var isOnTwoStaves: Bool { steps.joined().contains { $0 < 57 } }
}

struct ConnectionStaff: View {
    let item: ConnectionItem
    let position: Int

    var body: some View {
        StaffView(kind: item.isOnTwoStaves ? .grand : .single(.treble), events: item.steps.enumerated().map { index, keys in
            let color: Color = index < position ? .green : .primary
            return StaffEvent(clef: item.isOnTwoStaves && keys[0] < 57 ? .bass : .treble,
                              notes: keys.map { StaffNote(pitch: SpelledPitch(midi: $0), color: color) }, color: color)
        }, cursor: position < item.steps.count ? position : nil)
    }
}

/// How long each key was held, and the pedal under them, beneath the same for how it could be played.
struct ConnectionChart: View {
    let item: ConnectionItem
    let take: ConnectionTake?
    let isRight: Bool?

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
            GridRow {
                label("Like this")
                HoldBars(take: item.example, showsPedal: item.joining.usesPedal, keys: AnyShapeStyle(.tertiary), pedal: AnyShapeStyle(.quaternary))
            }
            GridRow {
                label("You")
                HoldBars(take: take ?? ConnectionTake(), showsPedal: item.joining.usesPedal,
                         keys: isRight == true ? AnyShapeStyle(.green) : AnyShapeStyle(.tint), pedal: AnyShapeStyle(.secondary), least: item.example.end)
            }
        }
        .help("Each bar is how long a key was held\(item.joining.usesPedal ? ", and the line at the bottom is the pedal" : "").")
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.callout).foregroundStyle(.secondary).frame(width: 62, alignment: .trailing).gridColumnAlignment(.trailing)
    }
}

/// A small piano roll, higher keys further up.
struct HoldBars: View {
    let take: ConnectionTake
    let showsPedal: Bool
    let keys: AnyShapeStyle
    let pedal: AnyShapeStyle
    /// The time across, in seconds, unless more was needed.
    var least = 0.0

    var body: some View {
        Canvas { context, size in
            let begin = min(0, take.pedal.map(\.down).min() ?? 0), length = max(take.end, least, 0.1) - max(begin, -0.5)
            func x(_ time: Double) -> CGFloat { CGFloat((max(time, -0.5) - max(begin, -0.5)) / length) * size.width }
            let floor = size.height - (showsPedal ? 12 : 0)
            let rows = Array(Set(take.notes.map(\.key))).sorted()
            let row = floor / CGFloat(max(rows.count, 5))
            for note in take.notes {
                let index = rows.firstIndex(of: note.key) ?? 0
                let rect = CGRect(x: x(note.on), y: floor - CGFloat(index + 1) * row + 1, width: max(3, x(note.off ?? take.end) - x(note.on)), height: max(2, row - 2))
                context.fill(Path(roundedRect: rect, cornerRadius: min(3, rect.height / 2)), with: .style(keys))
            }
            guard showsPedal else { return }
            for press in take.pedal {
                let rect = CGRect(x: x(press.down), y: size.height - 7, width: max(3, x(press.up ?? take.end) - x(press.down)), height: 6)
                context.fill(Path(roundedRect: rect, cornerRadius: 3), with: .style(pedal))
            }
        }
        .accessibilityElement()
        .accessibilityLabel("How long each key was held")
        .accessibilityValue(take.notes.map { ($0.off ?? $0.on) - $0.on }.map { "\($0.formatted(.number.precision(.fractionLength(1)))) seconds" }.joined(separator: ", "))
    }
}

private struct ConnectionKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(ConnectionController.self) private var quiz

    var body: some View {
        let typing = input.musicalTyping
        let keys = quiz.item?.steps.flatMap { $0 } ?? [60, 67]
        PianoKeyboardView(range: PianoLayout.displayRange(covering: [keys.min()!...keys.max()!] + (typing.isEnabled ? [typing.keyboard.playableRange] : []), minimumOctaves: 3),
                          heldNotes: input.heldNotes, marks: marks, keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
                          naming: settings.value.octaveNaming, input: input.onScreen)
    }

    /// Reading the notes isn't the point, so the next keys are always lit.
    private var marks: [UInt8: Color] {
        guard let item = quiz.item, quiz.position < item.steps.count else { return [:] }
        return Dictionary(uniqueKeysWithValues: item.steps[quiz.position].map { (UInt8(clamping: $0), Color.accentColor.opacity(0.6)) })
    }
}

// MARK: Statistics

struct ConnectionStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(ConnectionController.self) private var quiz

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("This Session").font(.headline)
                    HStack(spacing: 12) {
                        StatTile(title: "On the First Try", value: quiz.session.accuracy.map { $0.formatted(.percent.precision(.fractionLength(0))) } ?? "—",
                                 detail: quiz.session.attempts.isEmpty ? "Nothing played yet" : "\(quiz.session.correctCount) of \(quiz.session.attempts.count) lines")
                        StatTile(title: "Lines", value: "\(quiz.session.attempts.count)", detail: "\(lifetimeAttempts.formatted()) all time")
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Ways to Join").font(.headline)
                    PageGrid(columns: .adaptive(minimum: 170), spacing: 6) {
                        ForEach(Joining.allCases, id: \.self) { joining in
                            HeatmapCell(label: joining.title, stats: stats.book[ConnectionItem(joining)], name: joining.title, measure: .none).frame(height: 34)
                        }
                    }
                }
                MasteryLegend()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Legato and Pedal")
        .navigationSubtitle("Statistics")
    }

    private var lifetimeAttempts: Int {
        stats.book.entries.filter { PracticeHistory.modeID(ofKey: $0.key) == ConnectionItem.mode }.values.reduce(0) { $0 + $1.attempts }
    }
}

// MARK: Settings

struct ConnectionSettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section("With the Fingers") {
                ForEach(Joining.allCases.filter { !$0.usesPedal }, id: \.self) { JoiningToggle(joining: $0, picked: $settings.value.connection.joinings) }
            }
            Section {
                ForEach(Joining.allCases.filter(\.usesPedal), id: \.self) { JoiningToggle(joining: $0, picked: $settings.value.connection.joinings) }
            } header: {
                Text("With the Pedal")
            } footer: {
                Text("Turn these off if you have no pedal. With Musical Typing, ⇧ is one.")
            }
            OrnamentSettingsSection()
        }
        .formStyle(.grouped)
    }
}
