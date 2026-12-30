import MiddleCCore
import SwiftUI

/// Ornaments: a line with a sign or a small note in it. Bars show when each key went down, under how it could be.
struct OrnamentPracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(SoundController.self) private var sound
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(OrnamentController.self) private var quiz

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            OrnamentContent()
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            OrnamentKeyboard()
                .frame(height: 140)
                .padding(12)
        }
        .navigationTitle("Ornaments")
        .navigationSubtitle(subtitle)
        .toolbar {
            if !hasFixedSetup {
                ToolbarItem {
                    Menu("Ornaments", systemImage: "slider.horizontal.3") {
                        ForEach(OrnamentKind.allCases, id: \.self) { OrnamentToggle(kind: $0, picked: $settings.value.ornaments.kinds) }
                    }
                    .help("Which ornaments come up")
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
                        Button("Play It Well") { play(fake, speed: 1) }.keyboardShortcut("1", modifiers: .command)
                        Button("Play It Slowly") { play(fake, speed: 0.3) }.keyboardShortcut("2", modifiers: .command)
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
        .onChange(of: settings.value.ornaments) { quiz.settingsChanged() }
    }

    private var subtitle: String {
        guard let accuracy = quiz.session.accuracy else { return "Quick notes around a slow one" }
        return "\(quiz.session.correctCount) of \(quiz.session.attempts.count) on the first try (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"
    }

    private func play(_ fake: FakeInputSource, speed: Double) {
        guard let take = quiz.item?.example else { return }
        for note in take.notes {
            Task {
                try? await Task.sleep(for: .seconds(note.on / speed + 0.1))
                fake.send(NoteEvent(kind: .on, midiNote: UInt8(clamping: note.key), velocity: 80, source: .debug))
                try? await Task.sleep(for: .seconds(((note.off ?? note.on) - note.on) / speed))
                fake.send(NoteEvent(kind: .off, midiNote: UInt8(clamping: note.key), velocity: 0, source: .debug))
            }
        }
    }
}

private struct OrnamentToggle: View {
    let kind: OrnamentKind
    @Binding var picked: Set<OrnamentKind>

    var body: some View {
        Toggle(kind.title, isOn: Binding { picked.contains(kind) } set: { isOn in
            // At least one stays.
            if isOn { picked.insert(kind) } else if picked.count > 1 { picked.remove(kind) }
        })
    }
}

private struct OrnamentContent: View {
    @Environment(OrnamentController.self) private var quiz

    var body: some View {
        if let item = quiz.item {
            VStack(spacing: 10) {
                Text(item.kind.title).font(.system(size: 34, weight: .semibold, design: .rounded)).padding(.top, 12)
                Text(item.kind.instruction).font(.title3).foregroundStyle(.secondary)
                OrnamentStaff(item: item, position: quiz.position)
                    .frame(maxWidth: 620, maxHeight: 150)
                OrnamentChart(item: item, take: quiz.recorder?.take ?? quiz.last?.take, isRight: quiz.last?.reading.isRight)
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
        guard let reading = quiz.last?.reading else { return " " }
        return reading.isRight ? reading.text : "\(reading.text) Play it again when you like."
    }
}

struct OrnamentStaff: View {
    let item: OrnamentItem
    let position: Int

    var body: some View {
        ScoreView(score: item.score, colors: Dictionary(uniqueKeysWithValues: (0..<min(position, item.score.events.count)).map { ($0, [Color.green]) }),
                  cursor: position < item.score.events.count ? item.score.events[position].start : nil)
    }
}

struct OrnamentChart: View {
    let item: OrnamentItem
    let take: ConnectionTake?
    let isRight: Bool?

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
            GridRow {
                label("Like this")
                HoldBars(take: item.example, showsPedal: false, keys: AnyShapeStyle(.tertiary), pedal: AnyShapeStyle(.quaternary))
            }
            GridRow {
                label("You")
                HoldBars(take: take ?? ConnectionTake(), showsPedal: false, keys: isRight == true ? AnyShapeStyle(.green) : AnyShapeStyle(.tint),
                         pedal: AnyShapeStyle(.secondary), least: item.example.end)
            }
        }
        .help("Each bar is a key, from when it went down to when it came up. Your speed can be another one: only the ornament counts, next to your own beat.")
    }

    private func label(_ text: String) -> some View {
        Text(text).font(.callout).foregroundStyle(.secondary).frame(width: 62, alignment: .trailing).gridColumnAlignment(.trailing)
    }
}

private struct OrnamentKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(OrnamentController.self) private var quiz

    var body: some View {
        let typing = input.musicalTyping
        let keys = quiz.item?.steps.flatMap { $0 } ?? [60, 67]
        PianoKeyboardView(range: PianoLayout.displayRange(covering: [keys.min()!...keys.max()!] + (typing.isEnabled ? [typing.keyboard.playableRange] : []), minimumOctaves: 3),
                          heldNotes: input.heldNotes, marks: marks, keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
                          naming: settings.value.octaveNaming, input: input.onScreen)
    }

    /// Reading the notes isn't the point, so the next keys are always lit.
    private var marks: [UInt8: Color] {
        Dictionary(quiz.nextKeys.map { (UInt8(clamping: $0), Color.accentColor.opacity(0.6)) }) { first, _ in first }
    }
}

// MARK: Statistics

struct OrnamentStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(OrnamentController.self) private var quiz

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
                    Text("Ornaments").font(.headline)
                    PageGrid(columns: .adaptive(minimum: 170), spacing: 6) {
                        ForEach(OrnamentKind.allCases, id: \.self) { kind in
                            HeatmapCell(label: kind.title, stats: stats.book[OrnamentItem(kind)], name: kind.title, measure: .none).frame(height: 34)
                        }
                    }
                }
                MasteryLegend()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Ornaments")
        .navigationSubtitle("Statistics")
    }

    private var lifetimeAttempts: Int {
        stats.book.entries.filter { PracticeHistory.modeID(ofKey: $0.key) == OrnamentItem.mode }.values.reduce(0) { $0 + $1.attempts }
    }
}

// MARK: Settings

struct OrnamentSettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section("Ornaments to Practise") {
                ForEach(OrnamentKind.allCases, id: \.self) { OrnamentToggle(kind: $0, picked: $settings.value.ornaments.kinds) }
            }
        }
        .formStyle(.grouped)
    }
}
