import MiddleCCore
import SwiftUI

/// First Tunes: a short melody under one hand, a lit key at a time, and then with the band. Or three notes to answer the band with.
struct FirstTunesView: View {
    enum Exercise { case tunes, answer }

    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(TuneController.self) private var tunes
    @Environment(CallController.self) private var calls
    @Environment(Band.self) private var band
    /// Not a setting, so a daily session always opens on what it counts.
    @State private var exercise = Exercise.tunes

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            Group {
                switch exercise {
                case .tunes: TuneContent()
                case .answer: EasyCallContent(start: startAnswering)
                }
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            TuneKeyboard(exercise: exercise)
                .frame(height: 150)
                .padding(12)
        }
        .navigationTitle("First Tunes")
        .navigationSubtitle(subtitle)
        .toolbar {
            // On a path too: it changes nothing about what the path asks for.
            ToolbarItem(placement: .principal) {
                Picker("Exercise", selection: $exercise) {
                    Text("Tunes").tag(Exercise.tunes)
                    Text("Answer the Band").tag(Exercise.answer)
                }
                .pickerStyle(.segmented)
                .fixedSize()
                .help("Play a tune, or play the band’s phrases back to it")
            }
            if exercise == .tunes {
                ToolbarItem { TuneMenu(settings: $settings.value.firstTunes, isFixed: hasFixedSetup) }
            }
            ToolbarItem { TuneBandMenu(settings: $settings.value.firstTunes) }
            if let fake = input.fake {
                ToolbarItem {
                    Menu("Debug", systemImage: "ladybug") {
                        Button("Play Next Note") { playNext(fake, offset: 0) }.keyboardShortcut("1", modifiers: .command)
                        Button("Miss Next Note") { playNext(fake, offset: 2) }.keyboardShortcut("2", modifiers: .command)
                    }
                    .help("Fake input (debug mode)")
                }
            }
        }
        .goesOnWithMiddleC { tunes.goOn($0) }
        .onAppear { tunes.activate() }
        .onDisappear {
            tunes.deactivate()
            calls.deactivate()
            band.stop()
        }
        .onChange(of: exercise) {
            if exercise == .tunes {
                calls.deactivate()
                band.stop()
                tunes.activate()
            } else {
                tunes.deactivate()
                calls.activate(isEasy: true)
            }
        }
        .onChange(of: settings.value.firstTunes) { tunes.settingsChanged() }
        .onChange(of: settings.value.firstTunes.bandVolume) { band.volume = settings.value.firstTunes.bandVolume }
        .onChange(of: settings.value.firstTunes.bpm) {
            if exercise == .tunes { tunes.tempoChanged() } else { band.change(to: Self.threeNotes, bpm: settings.value.firstTunes.bpm) }
        }
        .onChange(of: settings.value.firstTunes.tempoFollows) { tunes.followTempo() }
        .onChange(of: input.isPracticePaused) {
            guard input.isPracticePaused else { return }
            if exercise == .tunes { tunes.stopBand() } else { band.stop() }
        }
    }

    private static let threeNotes = BandTune(scale: Scale(tonic: PitchName("C")!, type: .major), style: .pop)

    private func startAnswering() {
        band.volume = settings.value.firstTunes.bandVolume
        band.start(Self.threeNotes, bpm: settings.value.firstTunes.bpm)
    }

    private var subtitle: String {
        if exercise == .answer {
            return calls.game.flatMap { $0.answered == 0 ? nil : "\($0.answered) \($0.answered == 1 ? "phrase" : "phrases") played back" }
                ?? "Play back what you hear"
        }
        guard !tunes.session.attempts.isEmpty else { return "Follow the lit keys, at any speed" }
        return "\(tunes.session.correctCount) of \(tunes.session.attempts.count) without a slip"
    }

    private func playNext(_ fake: FakeInputSource, offset: Int) {
        guard let item = tunes.item, let next = tunes.next.first else { return }
        fake.tap(UInt8(clamping: item.pitches[next].midiNumber + offset))
    }
}

/// Which tunes, with which hand, and how much help.
private struct TuneMenu: View {
    @Binding var settings: FirstTunesSettings
    let isFixed: Bool
    @Environment(TuneController.self) private var tunes
    @Environment(StatsController.self) private var stats

    var body: some View {
        Menu("Tunes", systemImage: "slider.horizontal.3") {
            ForEach(TuneLevel.allCases.filter { level in settings.candidates().contains { $0.tune.level == level } }, id: \.self) { level in
                Section(level.title) {
                    ForEach(settings.candidates().filter { $0.tune.level == level }, id: \.self) { item in
                        Toggle(isOn: Binding { tunes.item == item } set: { _ in tunes.choose(item) }) {
                            Text(item.tune.title)
                            if (stats.book[item]?.correct ?? 0) > 0 { Text("Played through") }
                        }
                    }
                }
            }
            if !isFixed {
                Picker("Hands", selection: $settings.hand) {
                    ForEach(TuneHands.allCases, id: \.self) { Text($0.title) }
                }
                .pickerStyle(.inline)
            }
            Section("Help") {
                Toggle("Light the Next Key", isOn: $settings.lightsNextKey)
                Toggle("Finger Numbers", isOn: $settings.showsFingers)
            }
        }
        .help("Choose a tune, which hands play it and how much help you get")
    }
}

/// The band's tempo and volume.
private struct TuneBandMenu: View {
    @Binding var settings: FirstTunesSettings
    @Environment(Band.self) private var band
    @State private var isShown = false

    var body: some View {
        Button("\(band.isRunning && band.bpm > 0 ? band.bpm : settings.bpm) BPM") { isShown = true }
            .monospacedDigit()
            .help("The band’s tempo and volume")
            .popover(isPresented: $isShown, arrowEdge: .bottom) {
                Form {
                    TempoRow(bpm: $settings.bpm, range: FirstTunesSettings.tempoRange)
                    Toggle(isOn: $settings.tempoFollows) {
                        Text("Follow my playing")
                        Text("Starts at this tempo, then a little faster after each round with every note, and slower if it gets hard")
                    }
                    LabeledContent("Volume") { Slider(value: $settings.bandVolume, in: 0...1).labelsHidden() }
                }
                .formStyle(.grouped)
                .scrollDisabled(true)
                .frame(width: 400)
                .fixedSize(horizontal: false, vertical: true)
            }
    }
}

// MARK: Playing a tune

private struct TuneContent: View {
    @Environment(TuneController.self) private var tunes
    @Environment(SettingsStore.self) private var settings
    @Environment(Band.self) private var band

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 16) {
                Button("Previous Tune", systemImage: "chevron.left") { tunes.move(by: -1) }
                    .keyboardShortcut(.leftArrow, modifiers: .command)
                    .help("The tune before this one (⌘←)")
                Text(tunes.item?.tune.title ?? " ")
                    .font(.system(size: 34, weight: .semibold, design: .rounded))
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .frame(minWidth: 380)
                Button("Next Tune", systemImage: "chevron.right") { tunes.move(by: 1) }
                    .keyboardShortcut(.rightArrow, modifiers: .command)
                    .help("The next tune (⌘→)")
            }
            .labelStyle(.iconOnly)
            .controlSize(.large)
            .padding(.top, 16)

            if let item = tunes.item {
                TuneScore(item: item, colors: tunes.noteColors, next: tunes.next, showsFingers: settings.value.firstTunes.showsFingers)
                    .frame(maxWidth: 860, maxHeight: .infinity)
                TuneFeedback(item: item, next: tunes.next, attempt: tunes.lastAttempt, hint: tunes.hint, isWithBand: tunes.isWithBand,
                             isCountingIn: band.bar == nil, lastRound: tunes.lastRound, tempo: tunes.tempo)
                    .frame(height: 60)
                TuneActions().frame(height: 40).padding(.bottom, 12)
            }
        }
    }
}

struct TuneScore: View {
    let item: TuneItem
    let colors: [Color?]
    let next: [Int]
    let showsFingers: Bool

    var body: some View {
        let score = item.score, events = item.noteEvents
        let coloured = Dictionary(grouping: zip(events, colors), by: \.0).filter { $0.value.contains { $0.1 != nil } }.mapValues { $0.map { $0.1 ?? .primary } }
        // There's room for one under a note; a chord's are on the keys.
        let fingers = zip(events, item.pitches).filter { score.events[$0.0].notes.count == 1 }
            .compactMap { event, pitch in item.finger(on: pitch.midiNumber).map { (event, "\($0).circle.fill") } }
        ScoreView(score: score, colors: coloured, cursor: next.first.map { score.events[events[$0]].start },
                  symbols: showsFingers ? Dictionary(uniqueKeysWithValues: fingers) : [:])
    }
}

struct TuneFeedback: View {
    let item: TuneItem
    let next: [Int]
    let attempt: Quiz<TuneItem>.Attempt?
    var hint: String?
    var isWithBand = false
    var isCountingIn = false
    var lastRound: TempoResult?
    var tempo: FollowingTempo?

    var body: some View {
        VStack(spacing: 4) {
            if isWithBand {
                Text(isCountingIn ? "\(item.tune.beatsPerBar == 3 ? "Three" : "Four") clicks, and then you’re in" : "Keep going: the band doesn’t stop").font(.title2.weight(.semibold))
                Text(lastRound.map { [summary($0), tempo?.news].compactMap(\.self).joined(separator: ". ") } ?? "Missed a note? Let it go, and come back in where you can.").foregroundStyle(.secondary)
            } else if let attempt {
                Text(attempt.isCorrect ? "That’s the whole tune!" : "You found every note").font(.title2.weight(.semibold))
                    .foregroundStyle(attempt.isCorrect ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
                Text(attempt.isCorrect ? "Every note, without a slip" : "After \(attempt.slips)").foregroundStyle(.secondary)
            } else if !next.isEmpty {
                Text(asked).font(.title2.weight(.semibold))
                Text(hint ?? (next.contains(0) ? places : " "))
                    .foregroundStyle(.secondary)
            }
        }
        .font(.title3)
        .contentTransition(.opacity)
    }

    /// "E, finger 3", or for both hands "Right hand E, left hand C G".
    private var asked: String {
        let pitches = item.pitches, now = next.map { pitches[$0] }
        if item.hand.hands.count == 1 { return "\(now[0].letter.name), finger \(item.finger(on: now[0].midiNumber) ?? 1)" }
        return item.hand.hands.compactMap { hand in
            let names = now.filter { item.hand(on: $0.midiNumber) == hand }.map(\.letter.name)
            return names.isEmpty ? nil : "\(hand.title.lowercased()) \(names.joined(separator: " "))"
        }.joined(separator: ", ").capitalizedFirst
    }

    /// Where to put the hands: "Right hand: thumb on middle C".
    private var places: String {
        item.hand.hands.map { "\($0.title.lowercased().capitalizedFirst): \(item.tune.position.place($0))" }.joined(separator: ". ")
    }

    private func summary(_ result: TempoResult) -> String {
        let right = result.marks.count { $0?.isRightKey == true }
        if right == result.marks.count { return result.extras == 0 ? "Every note, last time round" : "Every note last time round, and a few more" }
        return "\(right) of \(result.marks.count) notes last time round"
    }
}

extension FollowingTempo {
    /// "A little faster now: 76 BPM"; nil when the tempo stayed.
    var news: String? { change.map { "A little \($0 == .faster ? "faster" : "slower") now: \(bpm) BPM" } }
}

private struct TuneActions: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(TuneController.self) private var tunes

    var body: some View {
        HStack(spacing: 12) {
            if tunes.isWithBand {
                Button("Stop the Band", systemImage: "stop.fill") { tunes.stopBand() }.keyboardShortcut("b", modifiers: .command)
            } else {
                let isDone = tunes.lastAttempt != nil
                if tunes.bandIsReady {
                    let button = Button("Play with the Band", systemImage: "music.quarternote.3") { tunes.startBand() }
                        .keyboardShortcut("b", modifiers: .command)
                    if isDone { button.buttonStyle(.borderedProminent) } else { button }
                    if isDone { MiddleCHint() }
                }
                if isDone {
                    if tunes.bandIsReady {
                        Button("Play Again") { tunes.playAgain() }
                    } else {
                        Button("Play Again") { tunes.playAgain() }.buttonStyle(.borderedProminent)
                        MiddleCHint()
                    }
                    Button("Next Tune") { tunes.move(by: 1) }
                    if !hasFixedSetup, let more = tunes.nextHands {
                        Button(more == .both ? "Try Both Hands" : "Try with Chords") { settings.value.firstTunes.hand = more }
                            .help(more == .both ? "The left hand holds one long note in every bar" : "The left hand holds a chord in every bar")
                    }
                }
            }
        }
        .controlSize(.large)
    }
}

// MARK: Answering the band

/// Call and response with C, D and E.
private struct EasyCallContent: View {
    let start: () -> Void
    @Environment(CallController.self) private var calls
    @Environment(Band.self) private var band

    var body: some View {
        VStack(spacing: 24) {
            if band.isRunning, let game = calls.game {
                CallReadout(game: game, phase: calls.phase, answered: calls.answered)
                Button("Stop the Band", systemImage: "stop.fill") { band.stop() }.controlSize(.large).keyboardShortcut("b", modifiers: .command)
            } else {
                Text("Answer the Band").font(.system(size: 40, weight: .semibold, design: .rounded))
                Text("The band plays two or three notes. Play them back in the next bar.\nIt only uses C, D and E, and the first key is lit.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Start the Band", systemImage: "play.fill", action: start)
                    .controlSize(.extraLarge)
                    .buttonStyle(.borderedProminent)
                    .disabled(band.isRunning)
            }
            if let problem = band.problem {
                Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            }
        }
    }
}

// MARK: Keyboard

/// The next key is lit, and turns green while it's held. Fingers are numbered on the keys they rest on.
private struct TuneKeyboard: View {
    let exercise: FirstTunesView.Exercise
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(TuneController.self) private var tunes
    @Environment(CallController.self) private var calls

    var body: some View {
        let own = settings.value.firstTunes, typing = input.musicalTyping
        let item = exercise == .tunes ? tunes.item : nil
        let keys = item?.keys ?? Hand.right.keys()
        let fingers = own.showsFingers ? Dictionary(uniqueKeysWithValues: keys.compactMap { key in item?.finger(on: key).map { (UInt8(key), $0) } }) : [:]
        let named: Set<UInt8> = exercise == .answer ? [60, 62, 64] : []
        PianoKeyboardView(
            range: PianoLayout.displayRange(covering: [keys[0]...keys[keys.count - 1]] + (typing.isEnabled ? [typing.keyboard.playableRange] : []),
                                            minimumOctaves: 2),
            heldNotes: input.heldNotes, marks: marks, keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
            fingers: fingers, named: named, naming: settings.value.octaveNaming, input: input.onScreen)
    }

    private var marks: [UInt8: Color] {
        if exercise == .answer { return calls.markedKey.map { [UInt8(clamping: $0): .accentColor] } ?? [:] }
        var marks: [UInt8: Color] = [:]
        for key in tunes.litKeys { marks[UInt8(clamping: key)] = .accentColor }
        for key in tunes.foundKeys.map({ UInt8(clamping: $0) }) where input.heldNotes.contains(key) { marks[key] = .green }
        return marks
    }
}

// MARK: Statistics

struct FirstTunesStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(TuneController.self) private var tunes

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                SessionSummary(session: tunes.session, lifetimeAttempts: lifetimeAttempts, timeTitle: "Time per Note")
                TuneHeatmap(book: stats.book)
                MasteryLegend()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("First Tunes")
        .navigationSubtitle("Statistics")
    }

    private var lifetimeAttempts: Int {
        stats.book.entries.filter { PracticeHistory.modeID(ofKey: $0.key) == TuneItem.mode }.values.reduce(0) { $0 + $1.attempts }
    }
}

/// A row per tune, a cell per way to play it.
struct TuneHeatmap: View {
    let book: StatsBook

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 4) {
            GridRow {
                Text("Tune").font(.headline)
                ForEach(TuneHands.allCases, id: \.self) { Text($0.shortTitle).font(.subheadline).foregroundStyle(.secondary).gridColumnAlignment(.center) }
            }
            ForEach(Tune.all) { tune in
                GridRow {
                    Text(tune.title)
                    ForEach(TuneHands.allCases, id: \.self) { hand in
                        HeatmapCell(label: "", stats: book[TuneItem(tune: tune, hand: hand)], name: "\(tune.title), \(hand.title.lowercased())")
                            .frame(width: 90, height: 30)
                    }
                }
            }
        }
    }
}

// MARK: Settings

struct FirstTunesSettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section {
                Picker("Hands", selection: $settings.value.firstTunes.hand) {
                    ForEach(TuneHands.allCases, id: \.self) { Text($0.title) }
                }
                Picker("Tunes", selection: $settings.value.firstTunes.level) {
                    ForEach(TuneLevel.allCases, id: \.self) { Text($0.title) }
                }
            } footer: {
                Text("Every tune stays on five white keys, so the hand doesn’t have to move while you play. With both hands, the left one holds a note or a chord in every bar.")
            }
            Section {
                Toggle("Light the next key", isOn: $settings.value.firstTunes.lightsNextKey)
                Toggle("Show finger numbers", isOn: $settings.value.firstTunes.showsFingers)
            } header: {
                Text("Help")
            } footer: {
                Text("Without the light, a key is marked once you’ve looked for it twice.")
            }
            Section {
                TempoRow(bpm: $settings.value.firstTunes.bpm, range: FirstTunesSettings.tempoRange)
                Toggle("Follow my playing", isOn: $settings.value.firstTunes.tempoFollows)
                LabeledContent("Volume") { Slider(value: $settings.value.firstTunes.bandVolume, in: 0...1).labelsHidden() }
            } header: {
                Text("Band")
            } footer: {
                Text("The band joins in on a tune once you’ve played it through. When it follows your playing, it gets a little faster after each round with every note, and slower after two hard rounds.")
            }
        }
        .formStyle(.grouped)
    }
}
