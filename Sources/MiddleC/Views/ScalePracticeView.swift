import Charts
import MiddleCCore
import SwiftUI

/// Scale Practice: a scale is named and written out; play it up and down over its tonic, as evenly as you can.
struct ScaleRunView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(\.openPage) private var openPage
    @Environment(ScaleRunController.self) private var quiz
    @Environment(Drone.self) private var drone

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            ScaleRunContent()
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            ScaleRunKeyboard()
                .frame(height: 130)
                .padding(12)
        }
        .navigationTitle("Scale Practice")
        .navigationSubtitle(sessionSummary)
        .toolbar {
            if !hasFixedSetup {
                ToolbarItem { ScaleRunMenu(settings: $settings.value.scalePractice) }
            }
            ToolbarItem {
                Toggle("Drone", systemImage: "waveform", isOn: $settings.value.scalePractice.droneIsOn)
                    .help("Hold the tonic to play over")
            }
            if let openPage, let scale = quiz.session.currentItem?.scale {
                ToolbarItem {
                    Button("Jam", systemImage: "guitars") {
                        settings.value.jam.choose(scale)
                        openPage(.jam)
                    }
                    .help("Improvise in this scale with a band")
                }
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
                Button("Next Scale", systemImage: "forward") { quiz.skip() }
                    .keyboardShortcut(.return, modifiers: [])
                    .help("Another scale (Return)")
            }
            ToolbarItem {
                Button("New Session", systemImage: "arrow.counterclockwise") { quiz.resetSession() }
                    .help("Reset session score")
            }
        }
        .onAppear { quiz.activate() }
        .onDisappear {
            quiz.deactivate()
            drone.stop()
        }
        .onChange(of: settings.value.scalePractice) { quiz.settingsChanged() }
        .onChange(of: settings.value.scalePractice.droneVolume, initial: true) { drone.volume = settings.value.scalePractice.droneVolume }
        .onChange(of: droneNotes, initial: true) { drone.play(droneNotes) }
    }

    private var droneNotes: [Int] {
        let own = settings.value.scalePractice
        guard own.droneIsOn, !input.isPracticePaused, let scale = quiz.session.currentItem?.scale else { return [] }
        return own.drone.notes(on: scale.tonic)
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
            Section("Play") {
                ForEach(RunFigure.allCases, id: \.self) { figure in
                    Toggle(figure.title, isOn: $settings.figures.including(figure))
                }
            }
            Section("Hands") {
                ForEach(RunHands.allCases, id: \.self) { hands in
                    Toggle(hands.title, isOn: $settings.hands.including(hands))
                }
            }
            Toggle("Finger Numbers", isOn: $settings.showsFingers)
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
        .help("Which scales and hands, how many octaves, and the drone")
    }
}

// MARK: Playing the scale

private struct ScaleRunContent: View {
    @Environment(ScaleRunController.self) private var quiz
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        VStack(spacing: 8) {
            Text(quiz.session.currentItem?.name ?? " ")
                .font(.system(size: 48, weight: .semibold, design: .rounded))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .accessibilityLabel(quiz.session.currentItem.map { "Play \($0.name), \($0.hands.title.lowercased())" } ?? "")
            if let item = quiz.session.currentItem {
                ScaleRunStaff(item: item, played: quiz.session.judge?.played ?? [], progress: quiz.session.judge?.progress ?? 0,
                              attempt: quiz.lastAttempt, showsFingers: settings.value.scalePractice.showsFingers)
                    .frame(maxWidth: 760, maxHeight: item.hands == .both ? 280 : 200)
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
    var showsFingers = true

    var body: some View {
        let missed = missed
        let indices = item.writtenIndices
        let next = attempt == nil && progress < indices.count ? indices[progress] : nil
        let written = item.written, below = item.writtenBelow, above = item.writtenAbove
        let fingers = showsFingers ? item.fingers : nil, fingersBelow = showsFingers ? item.fingersBelow : nil
        let fingersAbove = showsFingers ? item.fingersAbove : nil
        let events = written.indices.flatMap { index in
            let color: Color = missed.contains(index) ? .orange : isPlayed(index) ? .green : .primary
            var event = StaffEvent(clef: item.clef, notes: ([written[index]] + (above.map { [$0[index]] } ?? [])).map { StaffNote(pitch: $0, color: color) }, color: color)
            if let fingersAbove {
                event.finger = fingersAbove[index]
                event.lowerFinger = fingers?[index]
            } else {
                event.finger = fingers?[index]
            }
            guard let below else { return [event] }
            var other = StaffEvent(clef: .bass, notes: [StaffNote(pitch: below[index], color: color)], color: color)
            other.finger = fingersBelow?[index]
            other.isWithPrevious = true
            return [event, other]
        }
        StaffView(kind: below == nil ? .single(item.clef) : .grand, events: events, cursor: next.map { below == nil ? $0 : 2 * $0 })
    }

    private func isPlayed(_ index: Int) -> Bool { attempt != nil || progress >= (index + 1) * item.figure.times }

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
                if attempt.isCorrect, let evenness = item.evenness(attempt.onsets) {
                    Text(evenness.rating.title)
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(evenness.rating >= .even ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
                    Text(detail(evenness, handGap: item.handGap(attempt.onsets))).foregroundStyle(.secondary)
                    GapChart(evenness: evenness).frame(maxWidth: 520, maxHeight: 60).padding(.top, 4)
                } else {
                    Text("You found every note, after \(attempt.slips)").font(.title2.weight(.semibold))
                    Text("How even it was is measured when every note is right the first time.").foregroundStyle(.secondary)
                }
            } else if let hint {
                Text(hint).foregroundStyle(.secondary)
            } else {
                Text(item.figure == .repeated ? "\(item.hands.title): each key three times, with fingers 3 2 1" : "\(item.hands.title), up to the top\(item.goesDown ? " and back down" : ""), \(item.isPaired ? "where it’s written" : "starting in any octave")")
                    .foregroundStyle(.tertiary)
            }
        }
        .font(.title3)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func detail(_ evenness: Evenness, handGap: Duration?) -> String {
        let speed = "\(evenness.notesPerSecond.formatted(.number.precision(.fractionLength(1)))) notes a second"
            + (handGap.map { " · \(item.hands == .both ? "hands" : "notes") \(Int(($0.seconds * 1000).rounded())) ms apart" } ?? "")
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

/// The next key is green after two misses.
private struct ScaleRunKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(ScaleRunController.self) private var quiz

    var body: some View {
        let typing = input.musicalTyping
        let item = quiz.session.currentItem
        let written = item.map { ($0.written + ($0.writtenBelow ?? []) + ($0.writtenAbove ?? [])).map(\.midiNumber) } ?? [60, 72]
        let range = PianoLayout.displayRange(covering: [written.min()!...written.max()!] + (typing.isEnabled ? [typing.keyboard.playableRange] : []),
                                             minimumOctaves: 3)
        PianoKeyboardView(range: range, heldNotes: input.heldNotes, marks: quiz.lastAttempt == nil ? quiz.marks : [:],
                          keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
                          naming: settings.value.octaveNaming, noteNames: .cOnly, input: input.onScreen)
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

    private struct Group: Hashable {
        let type: MiddleCCore.ScaleType, figure: RunFigure, hands: RunHands

        /// "Major", "Minor arpeggios, left hand".
        var title: String {
            let what = switch figure {
            case .scale: type.title
            case .thirds, .octaves: "\(type.title) in \(figure.title.lowercased())"
            case .repeated: "\(type.title), repeated notes"
            case .arpeggio, .brokenChords: "\(type == .major ? "major" : "minor") \(figure.title.lowercased())"
            }
            return (hands == .right ? what : "\(what), \(hands.title.lowercased())").capitalizedFirst
        }
    }

    private var shown: [Group] {
        let practised = Set(settings.candidates().map { Group(type: $0.scale.type, figure: $0.figure, hands: $0.hands) })
        let all = RunFigure.allCases.flatMap { figure in
            MiddleCCore.ScaleType.allCases.filter { figure == .scale || (figure.isScale ? [.major, .naturalMinor, .harmonicMinor, .melodicMinor] : [.major, .naturalMinor]).contains($0) }.flatMap { type in
                figure.allowedHands.map { Group(type: type, figure: figure, hands: $0) }
            }
        }
        return all.filter { group in
            practised.contains(group) || Scale.tonics(for: group.type).contains { book.entries[key($0, group)] != nil }
        }
    }

    private func key(_ tonic: PitchName, _ group: Group) -> String {
        ScaleRunItem.statsKey(Scale(tonic: tonic, type: group.type), figure: group.figure, hands: group.hands)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            ForEach(shown, id: \.self) { group in
                let type = group.type
                VStack(alignment: .leading, spacing: 8) {
                    Text(group.title).font(.headline)
                    PageGrid(columns: .fitting(width: 52), spacing: 2) {
                        ForEach(Scale.tonics(for: type), id: \.self) { tonic in
                            let item = ScaleRunItem(scale: Scale(tonic: tonic, type: type), figure: group.figure, hands: group.hands)
                            HeatmapCell(label: tonic.description, stats: book.entries[item.statsKey], name: item.name,
                                        measure: .unevenness)
                                .frame(height: 42)
                        }
                    }
                }
            }
            Text("The percentage is how often it was played with every note right. The colour also counts how even those runs were.")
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
                ForEach(RunFigure.allCases, id: \.self) { figure in
                    Toggle(figure.title, isOn: $settings.value.scalePractice.figures.including(figure))
                }
            } header: {
                Text("Play")
            } footer: {
                Text("Arpeggios and broken chords use the chord of each major or minor key. Thirds, octaves and repeated notes are for one hand at a time, over one octave of a major or minor scale.")
            }

            Section {
                ForEach(RunHands.allCases, id: \.self) { hands in
                    Toggle(hands.title, isOn: $settings.value.scalePractice.hands.including(hands))
                }
                Toggle("Show finger numbers", isOn: $settings.value.scalePractice.showsFingers)
            } header: {
                Text("Hands")
            } footer: {
                Text("The fingers are the usual ones for major and minor keys. The app can’t see which finger you use.")
            }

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
