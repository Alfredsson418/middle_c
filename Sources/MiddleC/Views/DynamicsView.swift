import MiddleCCore
import SwiftUI

/// Loud and Soft: a line under one hand, with a shape to give it. A bar for each note shows how strong it was.
struct DynamicsPracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(DynamicsController.self) private var quiz

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            // With a keyboard that has touch there's nothing to say.
            if input.midi.devices.isEmpty || quiz.needsTouch { NoTouchNote() }
            Group {
                if let setup = quiz.setup { TouchSetup(setup: setup) } else { DynamicsContent() }
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            DynamicsKeyboard()
                .frame(height: 140)
                .padding(12)
        }
        .navigationTitle("Loud and Soft")
        .navigationSubtitle(subtitle)
        .toolbar {
            if !hasFixedSetup {
                ToolbarItem {
                    Menu("Shapes", systemImage: "slider.horizontal.3") {
                        ForEach(Shaping.allCases, id: \.self) { ShapingToggle(shaping: $0, picked: $settings.value.dynamics.shapings) }
                    }
                    .help("Which ways of playing come up")
                }
            }
            ToolbarItem {
                Button("Set Up Touch…", systemImage: "hand.point.up.braille") { quiz.beginSetup() }
                    .disabled(quiz.setup != nil)
                    .help("Show how softly and how strongly you play, on this keyboard")
            }
            if let fake = input.fake {
                ToolbarItem {
                    Menu("Debug", systemImage: "ladybug") {
                        Button("Play It with Its Shape") { play(fake, withShape: true) }.keyboardShortcut("1", modifiers: .command)
                        Button("Play It Flat") { play(fake, withShape: false) }.keyboardShortcut("2", modifiers: .command)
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
        .onChange(of: settings.value.dynamics) { quiz.settingsChanged() }
    }

    private var subtitle: String {
        guard let accuracy = quiz.session.accuracy else { return "The same notes, played in different ways" }
        return "\(quiz.session.correctCount) of \(quiz.session.attempts.count) on the first try (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"
    }

    private func play(_ fake: FakeInputSource, withShape: Bool) {
        guard let item = quiz.item else { return }
        let range = quiz.range
        for (pitch, target) in zip(item.pitches, item.targets) {
            let velocity = range.soft + Int((withShape ? target : 0.5) * Double(range.strong - range.soft)) + Int.random(in: -3...3)
            fake.tap(UInt8(clamping: pitch.midiNumber), velocity: UInt8(clamping: velocity))
        }
    }
}

private struct ShapingToggle: View {
    let shaping: Shaping
    @Binding var picked: Set<Shaping>

    var body: some View {
        Toggle(shaping.title, isOn: Binding { picked.contains(shaping) } set: { isOn in
            // At least one stays.
            if isOn { picked.insert(shaping) } else if picked.count > 1 { picked.remove(shaping) }
        })
    }
}

/// The Mac's keys can't sense how hard they're pressed; the piano on screen has a way.
private struct NoTouchNote: View {
    var body: some View {
        VStack(spacing: 0) {
            Label("The Mac’s own keys are always equally strong, so this takes a MIDI keyboard. To try it out, click the piano below: near the edge of a key is strong, further up is soft.",
                  systemImage: "info.circle")
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            Divider()
        }
        .background(.bar)
    }
}

private struct DynamicsContent: View {
    @Environment(DynamicsController.self) private var quiz

    var body: some View {
        if let item = quiz.item {
            VStack(spacing: 10) {
                Text(item.shaping.title).font(.system(size: 34, weight: .semibold, design: .rounded)).padding(.top, 12)
                Text(item.shaping.instruction).font(.title3).foregroundStyle(.secondary)
                ShapeStaff(item: item, position: quiz.position).frame(maxWidth: 620, maxHeight: 130)
                ShapeChart(item: item, levels: quiz.levels, hasShape: quiz.reading?.hasShape)
                    .frame(maxWidth: 520, minHeight: 90, maxHeight: 170)
                Text(quiz.hint ?? quiz.reading.map { $0.hasShape ? $0.text : "\($0.text) Play it again when you like." } ?? " ")
                    .font(.title3)
                    .foregroundStyle(quiz.isDone ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.center)
            }
        }
    }
}

struct ShapeStaff: View {
    let item: DynamicsItem
    let position: Int

    var body: some View {
        StaffView(kind: .single(.treble), events: item.pitches.enumerated().map { index, pitch in
            let color: Color = index < position ? .green : .primary
            return StaffEvent(clef: .treble, notes: [StaffNote(pitch: pitch, color: color)], color: color)
        }, cursor: position < item.pitches.count ? position : nil)
    }
}

/// How strong each note was, over the shape it's meant to have, with the signs that music is written with.
struct ShapeChart: View {
    let item: DynamicsItem
    let levels: [Double]
    let hasShape: Bool?

    var body: some View {
        VStack(spacing: 6) {
            DynamicSigns(item: item).frame(height: 26)
            GeometryReader { proxy in
                let step = proxy.size.width / CGFloat(item.pitches.count), height = proxy.size.height
                ForEach(item.pitches.indices, id: \.self) { index in
                    let x = (CGFloat(index) + 0.5) * step
                    // Wide and pale: about here, not exactly there.
                    Capsule()
                        .fill(.quaternary)
                        .frame(width: step * 0.8, height: 14)
                        .position(x: x, y: y(item.targets[index], height))
                    if levels.indices.contains(index) {
                        let top = y(levels[index], height)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(hasShape == true ? AnyShapeStyle(.green) : AnyShapeStyle(.tint))
                            .opacity(0.8)
                            .frame(width: step * 0.3, height: height - top)
                            .position(x: x, y: (height + top) / 2)
                    }
                }
            }
            .animation(.easeOut(duration: 0.12), value: levels)
        }
        .help("The bars are how strong your notes were. The pale marks are roughly where they’re meant to be.")
        .accessibilityElement()
        .accessibilityLabel("How strong each note was")
        .accessibilityValue(levels.map { $0.formatted(.percent.precision(.fractionLength(0))) }.joined(separator: ", "))
    }

    private func y(_ level: Double, _ height: CGFloat) -> CGFloat { height - 8 - CGFloat(level) * (height - 16) }
}

/// p and f, the long wedges for louder and softer, and accents.
struct DynamicSigns: View {
    let item: DynamicsItem

    var body: some View {
        Canvas { context, size in
            let count = item.pitches.count, step = size.width / CGFloat(count)
            func x(_ index: Int) -> CGFloat { (CGFloat(index) + 0.5) * step }
            func letter(_ text: String, _ at: CGFloat) {
                context.draw(Text(text).font(.system(size: 24, weight: .bold, design: .serif)).italic(), at: CGPoint(x: at, y: size.height / 2))
            }
            func wedge(from start: CGFloat, to end: CGFloat, opens: Bool) {
                let point = opens ? start : end, wide = opens ? end : start
                var path = Path()
                path.move(to: CGPoint(x: wide, y: 5))
                path.addLine(to: CGPoint(x: point, y: size.height / 2))
                path.addLine(to: CGPoint(x: wide, y: size.height - 5))
                context.stroke(path, with: .foreground, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
            }
            let gap: CGFloat = 18, last = count - 1, middle = count / 2
            switch item.shaping {
            case .soft: letter("p", x(0))
            case .loud: letter("f", x(0))
            case .echo:
                letter("f", x(0))
                letter("p", x(3))
            case .louder:
                letter("p", x(0))
                wedge(from: x(0) + gap, to: x(last) - gap, opens: true)
                letter("f", x(last))
            case .softer:
                letter("f", x(0))
                wedge(from: x(0) + gap, to: x(last) - gap, opens: false)
                letter("p", x(last))
            case .swell:
                letter("p", x(0))
                wedge(from: x(0) + gap, to: x(middle) - gap, opens: true)
                letter("f", x(middle))
                wedge(from: x(middle) + gap, to: x(last) - gap, opens: false)
                letter("p", x(last))
            case .accents:
                for index in item.accents { wedge(from: x(index) - 9, to: x(index) + 9, opens: false) }
            }
        }
        .accessibilityHidden(true)
    }
}

/// Five notes softly, and five strongly.
private struct TouchSetup: View {
    let setup: DynamicsController.Setup
    @Environment(DynamicsController.self) private var quiz

    var body: some View {
        VStack(spacing: 16) {
            switch setup {
            case .softly(let notes):
                step("Play Five Notes Softly", "As softly as you can while they still sound. Any keys will do.", done: notes.count)
            case .strongly(_, let notes):
                step("Now Five Strongly", "As strongly as is comfortable, not as hard as you can.", done: notes.count)
            case .tooClose:
                Text("Soft and Strong Were Nearly the Same").font(.system(size: 30, weight: .semibold, design: .rounded))
                Text("Try again with more between them. If nothing changes, the keyboard may not sense touch, or have it turned off in its own settings.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 520)
                Button("Try Again") { quiz.beginSetup() }.buttonStyle(.borderedProminent)
            }
            HStack {
                Button("Use the Usual Range") { quiz.useUsualTouch() }
                Button("Cancel") { quiz.endSetup() }.keyboardShortcut(.cancelAction)
            }
        }
        .font(.title3)
        .controlSize(.large)
    }

    private func step(_ title: String, _ detail: String, done: Int) -> some View {
        VStack(spacing: 14) {
            Text(title).font(.system(size: 34, weight: .semibold, design: .rounded))
            Text(detail).foregroundStyle(.secondary)
            HStack(spacing: 10) {
                ForEach(0..<DynamicsController.setupNotes, id: \.self) { index in
                    Image(systemName: index < done ? "circle.fill" : "circle").foregroundStyle(.tint)
                }
            }
            .accessibilityElement()
            .accessibilityLabel("\(done) of \(DynamicsController.setupNotes) notes")
        }
    }
}

private struct DynamicsKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(DynamicsController.self) private var quiz

    var body: some View {
        PianoKeyboardView(range: PianoLayout.displayRange(covering: [60...67], minimumOctaves: 2), heldNotes: input.heldNotes, marks: marks,
                          keyLabels: [:], naming: settings.value.octaveNaming, input: input.onScreen)
    }

    /// Reading the notes isn't the point, so the next key is always lit.
    private var marks: [UInt8: Color] {
        guard quiz.setup == nil, let item = quiz.item, quiz.position < item.pitches.count else { return [:] }
        return [UInt8(clamping: item.pitches[quiz.position].midiNumber): .accentColor]
    }
}

// MARK: Statistics

struct DynamicsStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(DynamicsController.self) private var quiz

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
                    Text("Shapes").font(.headline)
                    DynamicsHeatmap(book: stats.book)
                }
                MasteryLegend()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Loud and Soft")
        .navigationSubtitle("Statistics")
    }

    private var lifetimeAttempts: Int {
        stats.book.entries.filter { PracticeHistory.modeID(ofKey: $0.key) == DynamicsItem.mode }.values.reduce(0) { $0 + $1.attempts }
    }
}

struct DynamicsHeatmap: View {
    let book: StatsBook

    var body: some View {
        PageGrid(columns: .adaptive(minimum: 170), spacing: 6) {
            ForEach(Shaping.allCases, id: \.self) { shaping in
                HeatmapCell(label: shaping.title, stats: book[DynamicsItem(shaping)], name: shaping.title, measure: .none).frame(height: 34)
            }
        }
    }
}

// MARK: Settings

struct DynamicsSettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section("Shapes") {
                ForEach(Shaping.allCases, id: \.self) { ShapingToggle(shaping: $0, picked: $settings.value.dynamics.shapings) }
            }
            Section {
                LabeledContent("Soft to strong") {
                    let range = settings.value.dynamics.touch ?? .usual
                    Text("\(range.soft) to \(range.strong)").monospacedDigit()
                }
                if settings.value.dynamics.touch != nil {
                    Button("Use the Usual Range") { settings.value.dynamics.touch = nil }
                }
            } header: {
                Text("Touch")
            } footer: {
                Text("MIDI velocities, from 1 to 127. Choose Set Up Touch in the toolbar of Loud and Soft to measure your own on your keyboard.")
            }
        }
        .formStyle(.grouped)
    }
}
