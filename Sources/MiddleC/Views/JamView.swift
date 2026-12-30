import MiddleCCore
import SwiftUI

/// Making music with a band: improvise in a scale, play the chords, or answer its phrases. Nothing is scored.
struct JamView: View {
    enum Part: String, CaseIterable {
        case improvise, answer
        var title: String { self == .improvise ? "Improvise" : "Call & Response" }
    }

    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(ImprovisationController.self) private var improvisation
    @Environment(Drone.self) private var drone
    @Environment(CallController.self) private var calls
    @Environment(Band.self) private var band
    @Environment(Metronome.self) private var metronome
    @AppStorage("jam.part") private var part = Part.improvise
    /// Another one each time the band starts.
    @State private var variation: BandVariation?
    @State private var choosesHints = false

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            ChoiceBar(title: "Jam", choices: Part.allCases, selection: $part) { $0.title }
            JamControls(jam: $settings.value.jam, part: part) { if band.isRunning { band.stop() } else { startBand() } }
            Divider()

            Group {
                switch part {
                case .improvise: ImproviseContent(hints: jam.hints, vary: { variation = nextVariation() })
                case .answer: CallContent(showsHints: jam.hints.contains(.phraseKeys))
                }
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            JamKeyboard(part: part, hints: jam.hints)
                .frame(height: 130)
                .padding(12)
        }
        .navigationTitle("Jam")
        .navigationSubtitle(subtitle)
        .toolbar {
            ToolbarItem {
                Button("Hints", systemImage: jam.hints.isEmpty ? "lightbulb.slash" : "lightbulb") { choosesHints = true }
                    .help("Choose what helps you while you play")
                    .popover(isPresented: $choosesHints, arrowEdge: .bottom) { HintList(hints: $settings.value.jam.hints) }
            }
            // Call and response always has the band instead.
            if part == .improvise {
                ToolbarItem {
                    Toggle("Drone", systemImage: "waveform", isOn: $settings.value.jam.droneIsOn)
                        .disabled(band.isRunning)
                        .help(band.isRunning ? "The drone rests while the band plays" : "Hold the tonic to play over")
                }
                ToolbarItem { MetronomeControl().disabled(band.isRunning) }
            }
        }
        .onAppear {
            improvisation.activate(with: jam.scale)
            if part == .answer { calls.activate() }
        }
        .onDisappear {
            improvisation.deactivate()
            calls.deactivate()
            metronome.stop()
            band.stop()
            drone.stop()
        }
        .onChange(of: part) {
            metronome.stop()
            band.stop()
            if part == .answer { calls.activate() } else { calls.deactivate() }
        }
        .onChange(of: jam.scale) { improvisation.choose(jam.scale) }
        .onChange(of: settings.value.scalePractice.droneVolume, initial: true) { drone.volume = settings.value.scalePractice.droneVolume }
        .onChange(of: droneNotes, initial: true) { drone.play(droneNotes) }
        .onChange(of: jam.band.volume, initial: true) { band.volume = jam.band.volume }
        .onChange(of: tune(variation)) { changeBand() }
        .onChange(of: jam.band.bpm) { changeBand() }
        .onChange(of: input.isPracticePaused) { if input.isPracticePaused { band.stop() } }
    }

    private var jam: JamSettings { settings.value.jam }

    private func tune(_ variation: BandVariation?) -> BandTune {
        let own = jam.band
        // In call and response, fills would play over the player's turn.
        var tune = BandTune(scale: jam.scale, style: own.style, form: part == .improvise ? own.form : .loop, variation: variation ?? BandVariation(),
                            ownChords: own.ownChords)
        tune.hasChords = part != .improvise || own.playsChords
        return tune
    }

    private func nextVariation() -> BandVariation {
        var rng = SystemRandomNumberGenerator()
        return .next(after: variation, using: &rng)
    }

    private func startBand() {
        let new = nextVariation()
        variation = new
        metronome.stop()
        band.start(tune(new), bpm: jam.band.bpm)
    }

    private func changeBand() { band.change(to: tune(variation), bpm: jam.band.bpm) }

    private var droneNotes: [Int] {
        guard jam.droneIsOn, part == .improvise, !band.isRunning, !input.isPracticePaused else { return [] }
        return settings.value.scalePractice.drone.notes(on: jam.scale.tonic)
    }

    private var subtitle: String {
        guard part == .answer else { return "Play anything: nothing is scored" }
        return calls.game.flatMap { $0.answered == 0 ? nil : "\($0.answered) \($0.answered == 1 ? "phrase" : "phrases") played back" } ?? "Play back what you hear"
    }
}

/// The scale and the band, always in view: they're what a jam is made of.
private struct JamControls: View {
    @Binding var jam: JamSettings
    let part: JamView.Part
    let startOrStop: () -> Void
    @Environment(Band.self) private var band
    @State private var showsChords = false

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Picker("Scale", selection: Binding { jam.scale.tonic } set: { jam.choose(MiddleCCore.Scale(tonic: $0, type: jam.scale.type)) }) {
                    ForEach(jam.tonics, id: \.self) { Text($0.description) }
                }
                .fixedSize()
                Picker("Kind of scale", selection: Binding { jam.scale.type } set: { jam.choose($0) }) {
                    ForEach(MiddleCCore.ScaleType.Family.allCases, id: \.self) { family in
                        Section(family.title) {
                            ForEach(family.types, id: \.self) { Text($0.title.capitalizedFirst) }
                        }
                    }
                }
                .labelsHidden()
                .fixedSize()
                Button("Another Key", systemImage: "dice") {
                    var rng = SystemRandomNumberGenerator()
                    jam.chooseAnotherKey(using: &rng)
                }
                .labelStyle(.iconOnly)
                .keyboardShortcut(.return, modifiers: .command)
                .help("The same kind of scale from another key (⌘Return)")
                Spacer()
                // Without its label where the button is in this row too.
                if part == .improvise { stylePicker } else { stylePicker.labelsHidden() }
                BandTempoMenu(bpm: $jam.band.bpm, range: BandSettings.tempoRange, follows: nil, volume: $jam.band.volume)
                if part == .answer { startButton }
            }
            if part == .improvise {
                HStack(spacing: 8) {
                    Picker("Form", selection: $jam.band.form) {
                        ForEach(BandForm.choices(for: jam.band.style), id: \.self) { Text($0.title) }
                    }
                    .fixedSize()
                    .help(jam.band.form.explanation)
                    if jam.band.form == .own {
                        Button("Choose Chords…") { showsChords = true }
                            .popover(isPresented: $showsChords, arrowEdge: .bottom) { OwnChordsEditor(band: $jam.band, scale: jam.scale).padding(16) }
                    }
                    if jam.band.form != .follow {
                        Toggle("Band plays the chords", isOn: $jam.band.playsChords)
                            .padding(.leading, 8)
                            .help("Turn this off to play them yourself, over drums and bass")
                    }
                    Spacer()
                    startButton
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private var stylePicker: some View {
        Picker("Style", selection: Binding { jam.band.style } set: { jam.band.choose($0) }) {
            ForEach(BandStyle.allCases, id: \.self) { Text($0.title) }
        }
        .fixedSize()
        .help("The band’s style")
    }

    private var startButton: some View {
        Button(band.isRunning ? "Stop Band" : "Start Band", systemImage: band.isRunning ? "stop.fill" : "play.fill", action: startOrStop)
            .buttonStyle(.borderedProminent)
            .fixedSize()
            .keyboardShortcut("b", modifiers: .command)
            .help(band.isRunning ? "Stop the band (⌘B)" : "Play with the band (⌘B)")
    }
}

/// Every kind of help, to switch on and off by itself.
private struct HintList: View {
    @Binding var hints: Set<JamHint>

    var body: some View {
        Form {
            Section {
                ForEach(JamHint.allCases, id: \.self) { hint in
                    Toggle(isOn: Binding { hints.contains(hint) } set: { if $0 { hints.insert(hint) } else { hints.remove(hint) } }) {
                        Text(hint.title)
                        Text(hint.explanation)
                    }
                }
            } footer: {
                HStack {
                    Button("Show All") { hints = Set(JamHint.allCases) }.disabled(hints.count == JamHint.allCases.count)
                    Button("Hide All") { hints = [] }.disabled(hints.isEmpty)
                }
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 400)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct ImproviseContent: View {
    let hints: Set<JamHint>
    let vary: () -> Void
    @Environment(ImprovisationController.self) private var improvisation
    @Environment(Band.self) private var band

    var body: some View {
        VStack(spacing: band.tune == nil ? 20 : 14) {
            if let play = improvisation.play {
                if hints.contains(.scaleNotes) {
                    ImproviseReadout(play: play, chord: band.chord, isCompact: band.tune != nil, flagsOutside: hints.contains(.outsideNotes))
                } else {
                    Text(play.scale.name).font(.system(size: 40, weight: .semibold, design: .rounded)).minimumScaleFactor(0.5).lineLimit(1)
                    if band.tune == nil { Text("Play anything.").font(.title3).foregroundStyle(.secondary) }
                }
            }
            if let tune = band.tune {
                if tune.followsPlayer { FollowedChord(chord: band.playersChord, showsNotes: hints.contains(.chordNotes)) } else if hints.contains(.chart) { BandChart(tune: tune, bar: band.bar) }
                // On one line: with a long chart there's no room for two.
                HStack(spacing: 24) {
                    if !tune.hasChords, !tune.followsPlayer {
                        // From the count-in on, so the first chord can be found in time.
                        let chord = band.chord ?? tune.chords[0]
                        Text("Your chord: \(chord.symbol)" + (hints.contains(.chordNotes) ? ", \(chord.noteNames)" : "")).font(.title3)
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
    /// Leaves room for the band's chart.
    var isCompact = false
    /// Says so when a note is outside the scale.
    var flagsOutside = true

    var body: some View {
        let names = play.scale.notes ?? []
        let degrees = play.scale.degreeNames
        let current = play.last.flatMap(play.scale.degree)
        VStack(spacing: isCompact ? 10 : 20) {
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(names.indices, id: \.self) { index in
                    VStack(spacing: 6) {
                        Text(names[index].description)
                            .font(.title.weight(.semibold))
                            .frame(width: 64, height: isCompact ? 40 : 56)
                            .foregroundStyle(index == current ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                            .background(index == current ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary.opacity(0.5)),
                                        in: .rect(cornerRadius: 8))
                        Text(degrees[index]).foregroundStyle(.secondary)
                        if !isCompact { Text("\(play.counts[index])").font(.callout).monospacedDigit().foregroundStyle(.tertiary) }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(names[index].description), played \(play.counts[index]) times")
                }
            }
            Text(summary)
                .font(.title3)
                .foregroundStyle(flagsOutside && play.last != nil && current == nil && !isInChord ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
                .contentTransition(.numericText())
        }
    }

    private var isInChord: Bool { play.last.map { chord?.contains($0) == true } ?? false }

    private var summary: String {
        guard let share = play.shareInScale, let last = play.last else { return "Play anything. These are the notes that fit." }
        let isOutside = flagsOutside && play.scale.degree(of: last) == nil
        if isOutside, isInChord, let chord { return "\(SpelledPitch(midi: last).pitchClassName) is outside the scale, but part of \(chord.symbol)" }
        if isOutside { return "\(SpelledPitch(midi: last).pitchClassName) is outside the scale: step to a note beside it" }
        return "\(play.noteCount) \(play.noteCount == 1 ? "note" : "notes"), \(share.formatted(.percent.precision(.fractionLength(0)))) in the scale"
    }
}

/// Improvising: the scale's keys have a dot, filled for its tonic, or for the notes of the chord while the band plays. In call and
/// response: the phrase's first key, and all of them when it's been hard.
private struct JamKeyboard: View {
    let part: JamView.Part
    let hints: Set<JamHint>
    @Environment(CallController.self) private var calls
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(ImprovisationController.self) private var improvisation
    @Environment(Band.self) private var band

    var body: some View {
        let typing = input.musicalTyping
        let range = PianoLayout.displayRange(covering: [48...83] + (typing.isEnabled ? [typing.keyboard.playableRange] : []), minimumOctaves: 3)
        PianoKeyboardView(range: range, heldNotes: input.heldNotes, marks: marks,
                          keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:], dots: part == .improvise && hints.contains(.keyMarks) ? scaleKeys(in: range) : [:],
                          naming: settings.value.octaveNaming, noteNames: .none, input: input.onScreen)
    }

    private var marks: [UInt8: Color] {
        switch part {
        case .improvise: hints.contains(.outsideNotes) ? outsideKeys : [:]
        case .answer: hints.contains(.phraseKeys) ? phraseKeys : [:]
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
