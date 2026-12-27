import MiddleCCore
import SwiftUI

/// Finger Drumming: find the pad of a named piece, or play a beat on the step grid with the click. The pads are below,
/// where other modes have the piano.
struct DrumPracticeView: View {
    let exercise: DrumController.Exercise
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(DrumController.self) private var drums
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @State private var showsSetup = false

    private var own: DrumSettings { settings.value.drums }

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            Group {
                if exercise == .pads { PadPrompt() } else { GroovePage() }
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if let note = drums.unknownNote {
                HStack {
                    Label("That pad sends note \(note), which plays nothing here.", systemImage: "questionmark.circle")
                    Button("Set Up Pads…") { openSetup() }.controlSize(.small)
                }
                .foregroundStyle(.secondary)
                .padding(.bottom, 8)
            }

            Divider()

            PracticePads()
                .frame(maxWidth: 460)
                .frame(height: 200)
                .padding(12)
        }
        .playsPads(own.layout)
        .navigationTitle(exercise == .pads ? "Pads" : "Grooves")
        .navigationSubtitle(sessionSummary)
        .toolbar {
            if exercise == .pads {
                ToolbarItem {
                    Toggle("Names", systemImage: "character.textbox", isOn: $settings.value.drums.showsNames)
                        .help("Show the names on the pads")
                }
            } else if !hasFixedSetup {
                ToolbarItem { GroovePicker() }
            }
            ToolbarItem {
                Button("Set Up Pads", systemImage: "square.grid.3x3.square") { openSetup() }
                    .help("Match the pads to your controller")
            }
            if let fake = input.fake {
                ToolbarItem {
                    Menu("Debug", systemImage: "ladybug") {
                        Button("Play It Right") { debugPlay(fake, clean: true) }.keyboardShortcut("1", modifiers: .command)
                        Button("Play It Wrong") { debugPlay(fake, clean: false) }.keyboardShortcut("2", modifiers: .command)
                    }
                    .help("Fake input (debug mode)")
                }
            }
            ToolbarItem {
                Button("Next", systemImage: "forward") { drums.next() }
                    .keyboardShortcut(.return, modifiers: [])
                    .help(exercise == .pads ? "Skip to the next drum (Return)" : "Go to the next groove (Return)")
            }
            ToolbarItem {
                Button("New Session", systemImage: "arrow.counterclockwise") { drums.resetSession() }
                    .help("Reset session score")
            }
        }
        .sheet(isPresented: $showsSetup, onDismiss: { drums.setupPad = nil }) { PadSetupSheet() }
        .onAppear { drums.activate(exercise) }
        .onChange(of: exercise) { drums.activate(exercise) }
        .onDisappear { drums.deactivate(exercise) }
        .onChange(of: settings.value) { drums.settingsChanged() }
    }

    private func openSetup() {
        drums.session.cancel()
        drums.setupPad = 0
        showsSetup = true
    }

    private var sessionSummary: String {
        if exercise == .grooves {
            return drums.playedCount == 0 ? "Play the beat with the click" : "\(drums.cleanCount) of \(drums.playedCount) clean"
        }
        guard let accuracy = drums.quiz.accuracy else { return "Find the pad" }
        return "\(drums.quiz.correctCount) of \(drums.quiz.attempts.count) correct (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"
    }

    /// In real time. Wrong: another pad, or in a groove the second hit late and the last one left out.
    private func debugPlay(_ fake: FakeInputSource, clean: Bool) {
        if exercise == .pads {
            guard let item = drums.quiz.currentItem,
                  let pad = own.layout.pads.first(where: { ($0.piece == item.piece) == clean && $0.piece != nil }) else { return }
            return fake.tap(UInt8(pad.note))
        }
        guard let take = drums.take else { return }
        if !drums.session.isRunning { drums.startOrStop() }
        Task {
            while drums.session.phase == .countIn { try? await Task.sleep(for: .milliseconds(5)) }
            guard let grid = drums.session.run?.grid else { return }
            for (index, moment) in take.moments.enumerated() where clean || index < take.moments.count - 1 {
                try? await Task.sleep(until: grid.time(ofBeat: moment.beat) + .milliseconds(!clean && index == 1 ? 80 : 0),
                                      tolerance: .zero, clock: .continuous)
                guard drums.session.isRunning else { return }
                for piece in take.pieces(atMoment: index) {
                    if let pad = own.layout.pad(for: piece) { fake.tap(UInt8(own.layout.pads[pad].note)) }
                }
            }
        }
    }
}

/// The pads to play. On its own, as is what else changes with every hit: redrawing the whole screen, toolbar and all, would
/// hold up the next one.
private struct PracticePads: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(DrumController.self) private var drums

    var body: some View {
        let own = settings.value.drums
        PadGridView(layout: own.layout, heldNotes: input.heldNotes, marks: drums.exercise == .pads ? marks : [:],
                    showsNames: drums.exercise == .grooves || own.showsNames,
                    showsKeys: input.musicalTyping.isEnabled, input: input.onScreen)
    }

    private var marks: [DrumPiece: Color] {
        guard let attempt = drums.lastAttempt else { return [:] }
        var marks: [DrumPiece: Color] = [attempt.item.piece: .green]
        if !attempt.isCorrect, let hit = DrumPiece(generalMIDI: Int(attempt.played)) { marks[hit] = .red }
        return marks
    }
}

/// Grooves by level.
private struct GroovePicker: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Picker("Groove", systemImage: "square.grid.4x3.fill", selection: $settings.value.drums.groove) {
            ForEach(Groove.Level.allCases, id: \.self) { level in
                Section(level.title) {
                    ForEach(Groove.all.filter { $0.level == level }) { Text($0.title).tag($0.id) }
                }
            }
        }
        .pickerStyle(.menu)
        .help("Choose a groove")
    }
}

/// The piece to find, and what was hit instead.
private struct PadPrompt: View {
    @Environment(DrumController.self) private var drums

    var body: some View {
        let attempt = drums.lastAttempt
        VStack(spacing: 8) {
            Text(drums.quiz.currentItem?.piece.title ?? " ")
                .font(.system(size: 84, weight: .semibold, design: .rounded))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .foregroundStyle(attempt.map { $0.isCorrect ? Color.green : .red } ?? .primary)
                .accessibilityLabel(drums.quiz.currentItem.map { "Hit the \($0.piece.title)" } ?? "")
            Group {
                if let attempt, !attempt.isCorrect, let hit = DrumPiece(generalMIDI: Int(attempt.played)) {
                    Text("You hit the \(hit.title.lowercased())").foregroundStyle(.secondary)
                } else if drums.quiz.currentItem == nil {
                    Text("None of these drums has a pad. Choose others in Settings, or set up your pads.").foregroundStyle(.secondary)
                } else {
                    Text(attempt == nil ? "Hit its pad" : " ").foregroundStyle(.tertiary)
                }
            }
            .font(.title3)
            .frame(height: 36)
        }
        .animation(.easeOut(duration: 0.15), value: attempt)
    }
}

/// The groove on its grid, how it went, and the controls.
private struct GroovePage: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        let own = settings.value.drums, groove = own.chosenGroove
        VStack(spacing: 14) {
            Text(groove.title).font(.title2.weight(.semibold))
            PracticeGrid(groove: groove, keyLabels: input.musicalTyping.isEnabled ? keyLabels(own.layout) : [:])
                .frame(maxWidth: 900)
            GrooveStatus(groove: groove, layout: own.layout).frame(height: 66)
            GrooveButtons()
        }
    }

    private func keyLabels(_ layout: PadLayout) -> [DrumPiece: String] {
        Dictionary(uniqueKeysWithValues: layout.pieces.compactMap { piece in layout.pad(for: piece).map { (piece, PadTypingKeyboard.labels[$0]) } })
    }
}

private struct PracticeGrid: View {
    let groove: Groove
    let keyLabels: [DrumPiece: String]
    @Environment(DrumController.self) private var drums

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !drums.session.isRunning)) { _ in
            StepGridView(groove: groove, marks: drums.marks, playhead: drums.playhead(at: .now), keyLabels: keyLabels,
                         rowHeight: groove.pieces.count > 4 ? 20 : 26)
        }
    }
}

private struct GrooveStatus: View {
    let groove: Groove
    let layout: PadLayout
    @Environment(SoundController.self) private var sound
    @Environment(DrumController.self) private var drums

    var body: some View {
        let missing = groove.pieces.filter { !layout.pieces.contains($0) }
        VStack(spacing: 4) {
            if drums.session.isRunning {
                RhythmBeat(session: drums.session, size: 36)
            } else if let result = drums.result {
                Text(result.summary)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(result.isClean ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
                if let tendency = result.tendency { Text(tendency).foregroundStyle(.secondary) }
                Text(result.nextBPM.map { "Hit any pad to go again, now at \($0) BPM" } ?? "Hit any pad to go again")
                    .font(.callout)
                    .foregroundStyle(.tertiary)
            } else if let problem = drums.session.metronome.problem ?? sound.drumProblem {
                Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            } else if let piece = missing.first {
                Label("No pad plays the \(piece.title.lowercased()). Add it under Set Up Pads.", systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
            } else {
                Text("Hit any pad, or press Space, to start the count-in").font(.title3).foregroundStyle(.secondary)
            }
        }
    }

}

private struct GrooveButtons: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(SoundController.self) private var sound
    @Environment(DrumController.self) private var drums

    var body: some View {
        HStack(spacing: 10) {
            TempoButtons(tempo: tempo, isRunning: drums.session.isRunning) { drums.startOrStop() }
            Button("Listen", systemImage: "speaker.wave.2") { drums.listenOrStop() }
                .keyboardShortcut("l", modifiers: .command)
                .disabled(sound.isSilent || drums.session.isRunning)
                .help(sound.isSilent ? "Sound is off. Turn it on in Settings, under Sound." : "Hear the groove (⌘L)")
        }
    }

    /// The groove's own tempo, for the shared tempo buttons.
    private var tempo: Binding<TempoSettings> {
        Binding {
            var tempo = TempoSettings()
            tempo.bpm = settings.value.drums.bpm
            return tempo
        } set: { settings.value.drums.bpm = $0.bpm }
    }
}

// MARK: Setting up a controller

/// Matches the on-screen pads to a controller: hit its pads one by one, and choose what each plays.
struct PadSetupSheet: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(DrumController.self) private var drums
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        @Bindable var settings = settings
        let layout = settings.value.drums.layout
        let selected = drums.setupPad ?? 0
        VStack(spacing: 18) {
            VStack(spacing: 6) {
                Text("Set Up Pads").font(.title2.bold())
                Text("Hit the pads on your controller one at a time, from the bottom left, a row at a time. The blue pad is the one to hit. Click a pad to change just that one.")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                ForEach((0..<PadLayout.columns).reversed(), id: \.self) { row in
                    GridRow {
                        ForEach(0..<PadLayout.columns, id: \.self) { column in
                            pad(row * PadLayout.columns + column, layout: layout, selected: selected)
                        }
                    }
                }
            }
            Picker("The blue pad plays", selection: Binding { layout.pads[selected].piece } set: {
                settings.value.drums.layout.setPiece($0, ofPad: selected)
            }) {
                Text("Nothing").tag(DrumPiece?.none)
                Divider()
                ForEach(DrumPiece.allCases.reversed(), id: \.self) { Text($0.title).tag(DrumPiece?.some($0)) }
            }
            .fixedSize()
            Divider()
            HStack {
                Button("Use the Standard Layout") {
                    settings.value.drums.layout = .generalMIDI
                    drums.setupPad = 0
                }
                .disabled(layout == .generalMIDI)
                .help("General MIDI: notes 36 to 51 from the bottom left")
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(24)
        .frame(width: 520)
    }

    private func pad(_ index: Int, layout: PadLayout, selected: Int) -> some View {
        let pad = layout.pads[index], isSelected = index == selected
        return Button { drums.setupPad = index } label: {
            VStack(spacing: 2) {
                Text(pad.piece?.shortTitle ?? "—").font(.callout.weight(.medium))
                Text("Note \(pad.note)").font(.caption).monospacedDigit().opacity(0.7)
            }
            .foregroundStyle(isSelected ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(isSelected ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.quaternary), in: .rect(cornerRadius: 7))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: Statistics

/// Finding each pad.
struct PadStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(DrumController.self) private var drums

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                SessionSummary(session: drums.quiz, lifetimeAttempts: DrumPiece.allCases.reduce(0) { $0 + (stats.book.entries[DrumPieceItem.statsKey($1)]?.attempts ?? 0) })
                PadHeatmap(book: stats.book)
                MasteryLegend()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Pads")
        .navigationSubtitle("Statistics")
    }
}

/// Each groove, and how each drum lands in them.
struct GrooveStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(DrumController.self) private var drums

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("This Session").font(.headline)
                    HStack(spacing: 12) {
                        StatTile(title: "Clean",
                                 value: drums.playedCount == 0 ? "—" : (Double(drums.cleanCount) / Double(drums.playedCount)).formatted(.percent.precision(.fractionLength(0))),
                                 detail: drums.playedCount == 0 ? "No grooves yet" : "\(drums.cleanCount) of \(drums.playedCount) runs")
                        StatTile(title: "Runs", value: "\(drums.playedCount)",
                                 detail: "\(Groove.all.reduce(0) { $0 + (stats.book.entries[$1.statsKey]?.attempts ?? 0) }.formatted()) all time")
                    }
                }
                GrooveHeatmaps(book: stats.book)
                MasteryLegend(explanation: "Mastery combines accuracy (70%) and closeness to the beat (30%). A groove or drum counts as right when every one of its hits was. Hover for details.")
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Grooves")
        .navigationSubtitle("Statistics")
    }
}

private let drumColumns = Array(repeating: GridItem(.fixed(104), spacing: 8), count: 6)

struct PadHeatmap: View {
    let book: StatsBook

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Finding the Pads").font(.headline)
            LazyVGrid(columns: drumColumns, alignment: .leading, spacing: 8) {
                ForEach(DrumPiece.allCases.reversed(), id: \.self) { piece in
                    HeatmapCell(label: piece.shortTitle, stats: book.entries[DrumPieceItem.statsKey(piece)], name: piece.title).frame(height: 42)
                }
            }
        }
    }
}

struct GrooveHeatmaps: View {
    let book: StatsBook

    var body: some View {
        section("Grooves") {
            ForEach(Groove.Level.allCases, id: \.self) { level in
                VStack(alignment: .leading, spacing: 6) {
                    Text(level.title).font(.callout).foregroundStyle(.secondary)
                    HStack(spacing: 8) {
                        ForEach(Groove.all.filter { $0.level == level }) { groove in
                            HeatmapCell(label: groove.title, stats: book.entries[groove.statsKey], name: groove.title, measure: .beatDistance)
                                .frame(width: 160, height: 42)
                        }
                    }
                }
            }
        }
        section("How Each Drum Lands") {
            LazyVGrid(columns: drumColumns, alignment: .leading, spacing: 10) {
                ForEach(DrumPiece.allCases.reversed().filter { piece in Groove.all.contains { $0.pieces.contains(piece) } }, id: \.self) { piece in
                    let stats = book.entries[Groove.hitKey(piece)]
                    VStack(spacing: 4) {
                        HeatmapCell(label: piece.shortTitle, stats: stats, name: "\(piece.title) in grooves", measure: .beatDistance).frame(height: 42)
                        Text(Self.lean(stats)).font(.caption).foregroundStyle(.secondary).monospacedDigit()
                    }
                }
            }
        }
    }

    private func section(_ title: String, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            content()
        }
    }

    static func lean(_ stats: NoteStats?) -> String {
        guard let offset = stats?.averageOffset else { return " " }
        let milliseconds = Int((offset * 1000).rounded())
        return abs(milliseconds) < 5 ? "On the beat" : "\(abs(milliseconds)) ms \(milliseconds < 0 ? "early" : "late")"
    }
}

// MARK: Settings

struct DrumSettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section("Pads") {
                Picker("Drums to find", selection: $settings.value.drums.kit) {
                    ForEach(DrumKitSize.allCases, id: \.self) { Text($0.title) }
                }
                Toggle("Show names on the pads", isOn: $settings.value.drums.showsNames)
            }
            Section {
                Picker("Play each groove", selection: $settings.value.drums.loops) {
                    ForEach(DrumSettings.loopChoices, id: \.self) { Text($0 == 1 ? "Once" : $0 == 2 ? "Twice" : "\($0) times").tag($0) }
                }
                Toggle("Speed up after a clean run", isOn: $settings.value.drums.speedsUp)
            } header: {
                Text("Grooves")
            } footer: {
                Text("A clean run raises that groove’s tempo by \(DrumSettings.speedStep) BPM. How close counts as on the beat, and the sound delay, are the ones set under Rhythm.")
            }
            Section {
                Toggle("Play the drum kit for a MIDI controller", isOn: $settings.value.drums.soundsMIDIPads)
                    .disabled(settings.value.soundOutput == .midiOutput)
                LabeledContent("Pads") {
                    Text(settings.value.drums.layout == .generalMIDI ? "Standard layout" : "Your own layout").foregroundStyle(.secondary)
                }
            } header: {
                Text("Your Controller")
            } footer: {
                Text(settings.value.soundOutput == .midiOutput
                     ? "With MIDI output, drums go out on channel 10. Hits on a MIDI controller are only passed on if Echo MIDI keyboard is on under Sound."
                     : "Turn the sound off if your controller, or the app it plays, already makes one. To match the pads to your controller, use Set Up Pads on the practice screen.")
            }
        }
        .formStyle(.grouped)
    }
}
