import Charts
import MiddleCCore
import SwiftUI

/// Scale Practice: a scale is named and written out; play it up and down over its tonic, as evenly as you can.
/// Or improvise in it: play anything, and see how it fits. Or answer the band's phrases.
struct ScaleRunView: View {
    enum Exercise { case run, improvise, answer }

    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(ScaleRunController.self) private var quiz
    @Environment(ImprovisationController.self) private var improvisation
    @Environment(Drone.self) private var drone
    @Environment(CallController.self) private var calls
    @Environment(Band.self) private var band
    @Environment(Metronome.self) private var metronome
    /// Not a setting, so a daily session always opens on what it counts.
    @State private var exercise = Exercise.run
    /// Another one each time the band starts.
    @State private var variation: BandVariation?

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            Group {
                switch exercise {
                case .run: ScaleRunContent()
                case .improvise: ImproviseContent(vary: { variation = nextVariation() })
                case .answer: CallContent(scale: scale, start: startBand)
                }
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            ScaleRunKeyboard(exercise: exercise)
                .frame(height: 130)
                .padding(12)
        }
        .navigationTitle("Scale Practice")
        .navigationSubtitle(subtitle)
        .toolbar {
            if !hasFixedSetup {
                ToolbarItem(placement: .principal) {
                    Picker("Exercise", selection: $exercise) {
                        Text("Scale").tag(Exercise.run)
                        Text("Improvise").tag(Exercise.improvise)
                        Text("Call & Response").tag(Exercise.answer)
                    }
                    .pickerStyle(.segmented)
                    .fixedSize()
                    .help("Play the scale up and down, anything you like in it, or the band’s phrases back to it")
                }
                ToolbarItem { ScaleRunMenu(settings: $settings.value.scalePractice) }
            }
            // Call and response always has the band instead.
            if exercise != .answer {
                ToolbarItem {
                    Toggle("Drone", systemImage: "waveform", isOn: $settings.value.scalePractice.droneIsOn)
                        .disabled(band.isRunning)
                        .help(band.isRunning ? "The drone rests while the band plays" : "Hold the tonic to play over")
                }
            }
            // In call and response the page has it: next to three exercises there's no room here.
            if exercise == .improvise {
                ToolbarItem { BandControl(scale: scale, start: startBand) }
                ToolbarItem { MetronomeControl().disabled(band.isRunning) }
            }
            if let fake = input.fake {
                ToolbarItem {
                    Menu("Debug", systemImage: "ladybug") {
                        Button("Answer Correctly") { debugAnswer(fake, correct: true) }.keyboardShortcut("1", modifiers: .command)
                        Button("Answer With a Mistake") { debugAnswer(fake, correct: false) }.keyboardShortcut("2", modifiers: .command)
                    }
                    .help("Fake input (debug mode)")
                }
            }
            ToolbarItem {
                Button("Next Scale", systemImage: "forward") {
                    if exercise != .run { improvisation.next(among: settings.value.scalePractice.scales) } else { quiz.skip() }
                }
                .keyboardShortcut(.return, modifiers: [])
                .help("Another scale (Return)")
            }
            if exercise == .run {
                ToolbarItem {
                    Button("New Session", systemImage: "arrow.counterclockwise") { quiz.resetSession() }
                        .help("Reset session score")
                }
            }
        }
        .onAppear { quiz.activate() }
        .onDisappear {
            quiz.deactivate()
            improvisation.deactivate()
            calls.deactivate()
            metronome.stop()
            band.stop()
            drone.stop()
        }
        .onChange(of: exercise) { before, now in
            metronome.stop()
            band.stop()
            calls.deactivate()
            if now == .run {
                improvisation.deactivate()
                quiz.activate()
            } else {
                quiz.deactivate()
                improvisation.activate(with: before == .run ? quiz.session.currentItem?.scale : nil, among: settings.value.scalePractice.scales)
                if now == .answer { calls.activate() }
            }
        }
        .onChange(of: settings.value.scalePractice) { if exercise == .run { quiz.settingsChanged() } }
        .onChange(of: settings.value.scalePractice.droneVolume, initial: true) { drone.volume = settings.value.scalePractice.droneVolume }
        .onChange(of: droneNotes, initial: true) { drone.play(droneNotes) }
        .onChange(of: settings.value.scalePractice.band.volume, initial: true) { band.volume = settings.value.scalePractice.band.volume }
        .onChange(of: bandTune) { changeBand() }
        .onChange(of: settings.value.scalePractice.band.bpm) { changeBand() }
        .onChange(of: input.isPracticePaused) { if input.isPracticePaused { band.stop() } }
    }

    private var scale: Scale? { exercise == .run ? quiz.session.currentItem?.scale : improvisation.play?.scale }

    private var bandTune: BandTune? { tune(variation ?? BandVariation()) }

    private func tune(_ variation: BandVariation) -> BandTune? {
        guard exercise != .run, let scale else { return nil }
        let own = settings.value.scalePractice.band
        // In call and response, fills would play over the player's turn.
        var tune = BandTune(scale: scale, style: own.style, form: exercise == .improvise ? own.form : .loop, variation: variation,
                            ownChords: own.ownChords)
        tune.hasChords = exercise != .improvise || own.playsChords
        return tune
    }

    private func nextVariation() -> BandVariation {
        var rng = SystemRandomNumberGenerator()
        return .next(after: variation, using: &rng)
    }

    private func startBand() {
        let new = nextVariation()
        guard let bandTune = tune(new) else { return }
        variation = new
        metronome.stop()
        band.start(bandTune, bpm: settings.value.scalePractice.band.bpm)
    }

    private func changeBand() {
        if let bandTune { band.change(to: bandTune, bpm: settings.value.scalePractice.band.bpm) }
    }

    private var droneNotes: [Int] {
        let own = settings.value.scalePractice
        guard own.droneIsOn, exercise != .answer, !band.isRunning, !input.isPracticePaused, let scale else { return [] }
        return own.drone.notes(on: scale.tonic)
    }

    private var subtitle: String {
        switch exercise {
        case .run: sessionSummary
        case .improvise: "Improvise in the scale"
        case .answer: calls.game.map { $0.answered == 0 ? "Play back what you hear" : "\($0.answered) \($0.answered == 1 ? "phrase" : "phrases") played back" }
            ?? "Play back what you hear"
        }
    }

    private var sessionSummary: String {
        guard let accuracy = quiz.session.accuracy else { return "Play the scale, as evenly as you can" }
        return "\(quiz.session.correctCount) of \(quiz.session.attempts.count) without slips (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"
    }

    /// Four notes a second, with a wait before the fourth.
    private func debugAnswer(_ fake: FakeInputSource, correct: Bool) {
        guard let item = quiz.session.currentItem else { return }
        var notes = item.pitches.compactMap(\.midiNote)
        if !correct { notes.insert(notes[3] &+ 1, at: 3) }
        Task {
            for (index, note) in notes.enumerated() {
                fake.tap(note)
                try? await Task.sleep(for: .milliseconds(index == 2 ? 450 : 250))
            }
        }
    }
}

/// Which scales, how far, and over what.
private struct ScaleRunMenu: View {
    @Binding var settings: ScalePracticeSettings

    var body: some View {
        Menu("Scales", systemImage: "slider.horizontal.3") {
            Menu("Scales") {
                ForEach(MiddleCCore.ScaleType.Family.allCases, id: \.self) { family in
                    Section(family.title) {
                        ForEach(family.types, id: \.self) { type in
                            Toggle(type.title.capitalizedFirst, isOn: ScaleTypeMenu.binding(type, in: $settings.types))
                        }
                    }
                }
            }
            Picker("Keys", selection: $settings.maxAccidentals) {
                ForEach(Array(ScaleSettings.accidentalChoices), id: \.self) { Text(ScaleKeysLabel.text($0)).tag($0) }
            }
            Picker("Length", selection: $settings.octaves) {
                ForEach(Array(ScalePracticeSettings.octaveChoices), id: \.self) { Text($0 == 1 ? "One Octave" : "\($0) Octaves").tag($0) }
            }
            .pickerStyle(.inline)
            Toggle("Back Down Again", isOn: $settings.goesDown)
            Picker("Drone", selection: $settings.drone) {
                ForEach(DroneKind.allCases, id: \.self) { Text($0.title) }
            }
        }
        .help("Which scales, how many octaves, and the drone")
    }
}

// MARK: Playing the scale

private struct ScaleRunContent: View {
    @Environment(ScaleRunController.self) private var quiz

    var body: some View {
        VStack(spacing: 8) {
            Text(quiz.session.currentItem?.scale.name ?? " ")
                .font(.system(size: 48, weight: .semibold, design: .rounded))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .accessibilityLabel(quiz.session.currentItem.map { "Play \($0.scale.name)" } ?? "")
            if let item = quiz.session.currentItem {
                ScaleRunStaff(item: item, played: quiz.session.judge?.played ?? [], progress: quiz.session.judge?.progress ?? 0,
                              attempt: quiz.lastAttempt)
                    .frame(maxWidth: 760, maxHeight: 200)
                ScaleRunFeedback(item: item, attempt: quiz.lastAttempt, hint: quiz.hint)
                    .frame(height: 130)
            }
        }
        .animation(.easeOut(duration: 0.15), value: quiz.lastAttempt)
    }
}

/// The way up. The cursor goes along it and back; a note that took another try is orange.
struct ScaleRunStaff: View {
    let item: ScaleRunItem
    let played: [Int]
    let progress: Int
    let attempt: ScaleRunController.Attempt?

    var body: some View {
        let missed = missed
        let indices = item.writtenIndices
        let next = attempt == nil && progress < indices.count ? indices[progress] : nil
        let events = item.written.enumerated().map { index, pitch in
            let color: Color = missed.contains(index) ? .orange : isPlayed(index) ? .green : .primary
            return StaffEvent(clef: .treble, notes: [StaffNote(pitch: pitch, color: color)], color: color)
        }
        StaffView(kind: .single(.treble), events: events, cursor: next)
    }

    private func isPlayed(_ index: Int) -> Bool { attempt != nil || progress > index }

    private var missed: Set<Int> {
        let keys = attempt?.playedNotes.map(Int.init) ?? played
        var judge = AnswerJudge(item.expectation(acceptAnyOctave: false))
        let indices = item.writtenIndices
        var missed: Set<Int> = []
        for key in keys {
            let at = judge.progress
            if judge.handle(noteOn: key) == .step(note: key, correct: false), at < indices.count { missed.insert(indices[at]) }
        }
        return missed
    }
}

struct ScaleRunFeedback: View {
    let item: ScaleRunItem
    let attempt: ScaleRunController.Attempt?
    var hint: String?

    var body: some View {
        VStack(spacing: 4) {
            if let attempt {
                if attempt.isCorrect, let evenness = Evenness(onsets: attempt.onsets) {
                    Text(evenness.rating.title)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(evenness.rating >= .even ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
                    Text(detail(evenness)).foregroundStyle(.secondary)
                    GapChart(evenness: evenness).frame(maxWidth: 520, maxHeight: 60).padding(.top, 4)
                } else {
                    Text("You found every note, after \(attempt.slips)").font(.title2.weight(.semibold))
                    Text("How even it was is measured when every note is right the first time.").foregroundStyle(.secondary)
                }
            } else if let hint {
                Text(hint).foregroundStyle(.secondary)
            } else {
                Text(item.goesDown ? "Up to the top and back down, starting in any octave" : "Up to the top, starting in any octave")
                    .foregroundStyle(.tertiary)
            }
        }
        .font(.title3)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func detail(_ evenness: Evenness) -> String {
        let speed = "\(evenness.notesPerSecond.formatted(.number.precision(.fractionLength(1)))) notes a second"
        guard let index = evenness.longestWait else { return speed }
        let isDown = item.goesDown && index > item.pitches.count / 2
        return "\(speed) · longest wait before \(item.pitches[index].pitchClassName)\(item.goesDown ? isDown ? " on the way down" : " on the way up" : "")"
    }
}

/// The time before each note: bars of the same height are an even scale.
private struct GapChart: View {
    let evenness: Evenness

    var body: some View {
        Chart {
            ForEach(Array(evenness.gaps.enumerated()), id: \.offset) { index, gap in
                BarMark(x: .value("Note", "\(index)"), y: .value("Time before it", min(gap, 2.5)), width: .ratio(0.7))
                    .foregroundStyle(index + 1 == evenness.longestWait ? Color.orange : Color.accentColor.opacity(0.6))
                    .cornerRadius(2)
            }
            RuleMark(y: .value("Average", 1)).foregroundStyle(Color.secondary).lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: 0...max(1.5, min(2.5, evenness.gaps.max() ?? 1)))
        .help("The time before each note. The dashed line is the average.")
        .accessibilityElement()
        .accessibilityLabel("Time before each note")
        .accessibilityValue(evenness.rating.title)
    }
}

// MARK: Improvising

private struct ImproviseContent: View {
    let vary: () -> Void
    @Environment(ImprovisationController.self) private var improvisation
    @Environment(Band.self) private var band

    var body: some View {
        VStack(spacing: 20) {
            if let play = improvisation.play { ImproviseReadout(play: play, chord: band.chord) }
            if let tune = band.tune {
                if tune.followsPlayer { FollowedChord(chord: band.playersChord) } else { BandChart(tune: tune, bar: band.bar) }
                // On one line: with a long chart there's no room for two.
                HStack(spacing: 24) {
                    if !tune.hasChords, !tune.followsPlayer {
                        // From the count-in on, so the first chord can be found in time.
                        let chord = band.chord ?? tune.chords[0]
                        Text("Your chord: \(chord.symbol), \(chord.noteNames)").font(.title3)
                    }
                    Button("Another Variation", systemImage: "shuffle", action: vary)
                        .keyboardShortcut("b", modifiers: [.command, .shift])
                        .help("Other rhythms and instruments in the same style, and other chords unless you chose them (⇧⌘B)")
                }
            }
            if let problem = band.problem {
                Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            }
        }
        .animation(.easeOut(duration: 0.15), value: band.tune)
    }
}

struct ImproviseReadout: View {
    let play: ScaleImprovisation
    /// What the band is playing.
    var chord: SpelledChord?

    var body: some View {
        let names = play.scale.notes ?? []
        let degrees = play.scale.degreeNames
        let current = play.last.flatMap(play.scale.degree)
        VStack(spacing: 20) {
            Text(play.scale.name)
                .font(.system(size: 48, weight: .semibold, design: .rounded))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(names.indices, id: \.self) { index in
                    VStack(spacing: 6) {
                        Text(names[index].description)
                            .font(.title.weight(.semibold))
                            .frame(width: 64, height: 56)
                            .foregroundStyle(index == current ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                            .background(index == current ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary.opacity(0.5)),
                                        in: .rect(cornerRadius: 8))
                        Text(degrees[index]).foregroundStyle(.secondary)
                        Text("\(play.counts[index])").font(.callout).monospacedDigit().foregroundStyle(.tertiary)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(names[index].description), played \(play.counts[index]) times")
                }
            }
            Text(summary)
                .font(.title3)
                .foregroundStyle(play.last != nil && current == nil && !isInChord ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
                .contentTransition(.numericText())
        }
    }

    private var isInChord: Bool { play.last.map { chord?.contains($0) == true } ?? false }

    private var summary: String {
        guard let share = play.shareInScale, let last = play.last else { return "Play anything. These are the notes that fit." }
        if play.scale.degree(of: last) == nil, isInChord, let chord { return "\(SpelledPitch(midi: last).pitchClassName) is outside the scale, but part of \(chord.symbol)" }
        if play.scale.degree(of: last) == nil { return "\(SpelledPitch(midi: last).pitchClassName) is outside the scale: step to a note beside it" }
        return "\(play.noteCount) \(play.noteCount == 1 ? "note" : "notes"), \(share.formatted(.percent.precision(.fractionLength(0)))) in the scale"
    }
}

/// While playing the scale: the next key is green after two misses. While improvising: the scale's keys have a dot, filled for its tonic, or for
/// the notes of the chord while the band plays. In call and response: the phrase's first key, and all of them when it's been hard.
private struct ScaleRunKeyboard: View {
    let exercise: ScaleRunView.Exercise
    @Environment(CallController.self) private var calls
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(ScaleRunController.self) private var quiz
    @Environment(ImprovisationController.self) private var improvisation
    @Environment(Band.self) private var band

    var body: some View {
        let improvises = exercise != .run
        let typing = input.musicalTyping
        let written = quiz.session.currentItem?.written.map(\.midiNumber) ?? [60, 72]
        let range = PianoLayout.displayRange(covering: [improvises ? 48...83 : written[0]...written.last!]
                                                 + (typing.isEnabled ? [typing.keyboard.playableRange] : []), minimumOctaves: 3)
        PianoKeyboardView(range: range, heldNotes: input.heldNotes, marks: marks,
                          keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:], dots: exercise == .improvise ? scaleKeys(in: range) : [:],
                          naming: settings.value.octaveNaming, noteNames: improvises ? .none : .cOnly, input: input.onScreen)
    }

    private var nextKey: [UInt8: Color] { quiz.lastAttempt == nil ? quiz.marks : [:] }

    private var marks: [UInt8: Color] {
        switch exercise {
        case .run: nextKey
        case .improvise: outsideKeys
        case .answer: phraseKeys
        }
    }

    private var phraseKeys: [UInt8: Color] {
        calls.markedKey.map { [UInt8(clamping: $0): .accentColor] } ?? [:]
    }

    private func scaleKeys(in range: ClosedRange<Int>) -> [UInt8: Bool] {
        guard let scale = improvisation.play?.scale else { return [:] }
        let chord = band.chord
        return Dictionary(uniqueKeysWithValues: range.compactMap { note in
            let degree = scale.degree(of: note), isInChord = chord?.contains(note)
            guard degree != nil || isInChord == true else { return nil }
            return (UInt8(clamping: note), isInChord ?? (degree == 0))
        })
    }

    private var outsideKeys: [UInt8: Color] {
        guard let scale = improvisation.play?.scale else { return [:] }
        return Dictionary(uniqueKeysWithValues: input.heldNotes.filter { scale.degree(of: Int($0)) == nil && band.chord?.contains(Int($0)) != true }.map { ($0, Color.orange) })
    }
}

// MARK: Statistics

struct ScaleRunStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(SettingsStore.self) private var settings
    @Environment(ScaleRunController.self) private var quiz

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                SessionSummary(session: quiz.session, lifetimeAttempts: lifetimeAttempts, timeTitle: "Time per Scale")
                ScaleRunHeatmap(settings: settings.value.scalePractice, book: stats.book)
                MasteryLegend()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Scale Practice")
        .navigationSubtitle("Statistics")
    }

    private var lifetimeAttempts: Int {
        stats.book.entries.filter { $0.key.hasPrefix(ScaleRunItem.statsPrefix) }.values.reduce(0) { $0 + $1.attempts }
    }
}

/// A row per kind of scale (those being practised, and any with results), a cell per tonic in practice order.
struct ScaleRunHeatmap: View {
    let settings: ScalePracticeSettings
    let book: StatsBook

    private var shownTypes: [MiddleCCore.ScaleType] {
        MiddleCCore.ScaleType.allCases.filter { type in
            settings.types.contains(type)
                || Scale.tonics(for: type).contains { book.entries[ScaleRunItem.statsKey(Scale(tonic: $0, type: type))] != nil }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            ForEach(shownTypes, id: \.self) { type in
                VStack(alignment: .leading, spacing: 8) {
                    Text(type.title.capitalizedFirst).font(.headline)
                    PageGrid(columns: .fitting(width: 52), spacing: 2) {
                        ForEach(Scale.tonics(for: type), id: \.self) { tonic in
                            let scale = Scale(tonic: tonic, type: type)
                            HeatmapCell(label: tonic.description, stats: book.entries[ScaleRunItem.statsKey(scale)], name: scale.name,
                                        measure: .unevenness)
                                .frame(height: 42)
                        }
                    }
                }
            }
            Text("The percentage is how often the scale was played with every note right. The colour also counts how even those runs were.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: Settings

struct ScaleRunSettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section {
                Picker("Length", selection: $settings.value.scalePractice.octaves) {
                    ForEach(Array(ScalePracticeSettings.octaveChoices), id: \.self) { Text($0 == 1 ? "One octave" : "\($0) octaves").tag($0) }
                }
                Toggle("Back down again", isOn: $settings.value.scalePractice.goesDown)
                Toggle("Repeat a scale after a mistake", isOn: $settings.value.scalePractice.repeatsAfterMistakes)
                Picker("Keys", selection: $settings.value.scalePractice.maxAccidentals) {
                    ForEach(Array(ScaleSettings.accidentalChoices), id: \.self) { Text(ScaleKeysLabel.text($0)).tag($0) }
                }
            } header: {
                Text("Scale")
            } footer: {
                Text("Play at any speed you like: the app measures how even it is, not how fast.")
            }

            Section {
                Toggle("Drone", isOn: $settings.value.scalePractice.droneIsOn)
                Picker("Notes", selection: $settings.value.scalePractice.drone) {
                    ForEach(DroneKind.allCases, id: \.self) { Text($0.title) }
                }
                LabeledContent("Volume") { Slider(value: $settings.value.scalePractice.droneVolume, in: 0...1).labelsHidden() }
            } header: {
                Text("Drone")
            } footer: {
                Text("A held note to hear the scale against. It plays through this Mac’s sound output, also when sound is off or goes to MIDI.")
            }

            ForEach(MiddleCCore.ScaleType.Family.allCases, id: \.self) { family in
                Section(family.title) {
                    ForEach(family.types, id: \.self) { type in
                        Toggle(type.title.capitalizedFirst, isOn: ScaleTypeMenu.binding(type, in: $settings.value.scalePractice.types))
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}
