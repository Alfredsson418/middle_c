import MiddleCCore
import SwiftUI

/// Interval Reading: two notes on the staff, stacked or one after the other, and you play both. The name of
/// the interval is shown only after the answer: reading the shape is the exercise, naming comes with it.
struct IntervalPracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(IntervalController.self) private var quiz

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            VStack(spacing: 4) {
                IntervalStaff()
                    .frame(maxWidth: 640, maxHeight: settings.value.intervals.clef == .grand ? 340 : 240)
                IntervalFeedbackRow()
                    .frame(height: 64)
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeOut(duration: 0.15), value: quiz.lastAttempt)

            Divider()

            IntervalKeyboard()
                .frame(height: 130)
                .padding(12)
        }
        .navigationTitle("Interval Reading")
        .navigationSubtitle(sessionSummary)
        .toolbar {
            if !hasFixedSetup {
                ToolbarItem(placement: .principal) {
                    Picker("Clef", selection: $settings.value.intervals.clef) {
                        ForEach(ClefSetting.allCases, id: \.self) { Text($0.title) }
                    }
                    .pickerStyle(.segmented)
                    .fixedSize()
                    .help("Which staff the intervals are written on")
                }
                ToolbarItem {
                    IntervalChoiceMenu(settings: $settings.value.intervals)
                }
                ToolbarItem {
                    Toggle("Accidentals", systemImage: "number", isOn: $settings.value.intervals.includeAccidentals)
                        .help("Include sharps and flats")
                }
            }
            if let fake = input.fake {
                ToolbarItem {
                    Menu("Debug", systemImage: "ladybug") {
                        Button("Answer Correctly") { debugAnswer(fake, correct: true) }
                            .keyboardShortcut("1", modifiers: .command)
                        Button("Answer Wrong") { debugAnswer(fake, correct: false) }
                            .keyboardShortcut("2", modifiers: .command)
                    }
                    .help("Fake input (debug mode)")
                }
            }
            ToolbarItem {
                Button("Skip", systemImage: "forward") { quiz.skip() }
                    .keyboardShortcut(.return, modifiers: [])
                    .help("Skip to the next interval (Return)")
            }
            ToolbarItem {
                Button("New Session", systemImage: "arrow.counterclockwise") { quiz.resetSession() }
                    .help("Reset session score")
            }
        }
        .onAppear { quiz.activate() }
        .onDisappear { quiz.deactivate() }
        .onChange(of: settings.value.intervals) { quiz.settingsChanged() }
    }

    private var sessionSummary: String {
        let session = quiz.session
        guard let accuracy = session.accuracy else { return "Play both notes" }
        var parts = ["\(session.correctCount) of \(session.attempts.count) correct (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"]
        if let time = session.averageCorrectResponseTime {
            parts.append("avg \(time.formatted(.units(allowed: [.seconds], fractionalPart: .show(length: 1))))")
        }
        return parts.joined(separator: " · ")
    }

    private func debugAnswer(_ fake: FakeInputSource, correct: Bool) {
        guard let item = quiz.session.currentItem else { return }
        var notes = item.notes.compactMap(\.midiNote)
        if !correct, let last = notes.last { notes[notes.count - 1] = last &+ 1 }
        if item.presentation == .harmonic {
            fake.chord(notes)
        } else {
            notes.forEach { fake.tap($0) }
        }
    }
}

/// Which interval numbers and presentations to ask. At least one of each stays on.
private struct IntervalChoiceMenu: View {
    @Binding var settings: IntervalSettings

    var body: some View {
        Menu("Intervals", systemImage: "slider.horizontal.3") {
            Section("Intervals") {
                ForEach(Array(IntervalSettings.numberChoices), id: \.self) { number in
                    Toggle(SpelledInterval.numberName(number).capitalizedFirst, isOn: binding(number))
                }
            }
            Section("Written") {
                ForEach(IntervalPresentation.allCases, id: \.self) { presentation in
                    Toggle(presentation.title, isOn: binding(presentation))
                }
            }
        }
        .help("Choose intervals and how they're written")
    }

    private func binding(_ number: Int) -> Binding<Bool> {
        Binding {
            settings.numbers.contains(number)
        } set: { on in
            if on { settings.numbers.insert(number) } else if settings.numbers.count > 1 { settings.numbers.remove(number) }
        }
    }

    private func binding(_ presentation: IntervalPresentation) -> Binding<Bool> {
        Binding {
            settings.presentations.contains(presentation)
        } set: { on in
            if on {
                settings.presentations.insert(presentation)
            } else if settings.presentations.count > 1 {
                settings.presentations.remove(presentation)
            }
        }
    }
}

extension String {
    /// "2nd" stays, "octave" becomes "Octave".
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

/// The staff: one chord for a stacked interval, two notes for a melodic one with a cursor on the next note to
/// play. Notes turn green as they're played right; after the answer the whole interval is green or red.
private struct IntervalStaff: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(IntervalController.self) private var quiz

    var body: some View {
        let kind: StaffKind = switch settings.value.intervals.clef {
        case .treble: .single(.treble)
        case .bass: .single(.bass)
        case .grand: .grand
        }
        StaffView(kind: kind, events: events, cursor: cursor)
    }

    private var item: IntervalItem? { quiz.session.currentItem }

    private var events: [StaffEvent] {
        guard let item else { return [] }
        let colors = noteColors(item)
        let notes = zip(item.notes, colors).map { StaffNote(pitch: $0, color: $1) }
        if item.presentation == .harmonic {
            let stem: Color = quiz.lastAttempt.map { $0.isCorrect ? .green : .red } ?? .primary
            return [StaffEvent(clef: item.clef, notes: notes, color: stem)]
        }
        return notes.map { StaffEvent(clef: item.clef, notes: [$0], color: $0.color) }
    }

    private func noteColors(_ item: IntervalItem) -> [Color] {
        if let attempt = quiz.lastAttempt { return item.notes.map { _ in attempt.isCorrect ? .green : .red } }
        guard item.presentation != .harmonic else { return item.notes.map { _ in .primary } }
        let progress = quiz.session.judge?.progress ?? 0
        return item.notes.indices.map { $0 < progress ? .green : .primary }
    }

    private var cursor: Int? {
        guard let item, item.presentation != .harmonic, quiz.lastAttempt == nil else { return nil }
        let progress = quiz.session.judge?.progress ?? 0
        return progress < item.notes.count ? progress : nil
    }
}

/// Before the answer: how to play it. After: the interval's name, and what was played if it was wrong.
private struct IntervalFeedbackRow: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(IntervalController.self) private var quiz

    var body: some View {
        VStack(spacing: 4) {
            if let attempt = quiz.lastAttempt {
                Text(attempt.item.interval.name.capitalizedFirst + direction(attempt.item))
                    .font(.title.weight(.semibold))
                    .foregroundStyle(attempt.isCorrect ? Color.green : .red)
                Text(detail(attempt))
                    .font(.title3)
                    .foregroundStyle(.secondary)
            } else if let item = quiz.session.currentItem {
                Text(item.presentation == .harmonic ? "Play both notes together" : "Play the notes from left to right")
                    .font(.title3)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private func direction(_ item: IntervalItem) -> String {
        switch item.presentation {
        case .harmonic: ""
        case .ascending: " up"
        case .descending: " down"
        }
    }

    private func detail(_ attempt: IntervalController.Attempt) -> String {
        let naming = settings.value.octaveNaming
        let written = attempt.item.notes.map { $0.name(naming) }.joined(separator: " – ")
        guard !attempt.isCorrect else { return written }
        let played = attempt.playedNotes.map { SpelledPitch(midi: Int($0)).name(naming) }.joined(separator: ", ")
        return "\(written) · you played \(played)"
    }
}

/// Marks the written keys green after the answer and wrong keys red; while a melodic interval is being
/// played, a wrong note flashes red.
private struct IntervalKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(IntervalController.self) private var quiz

    var body: some View {
        let typing = input.musicalTyping
        PianoKeyboardView(
            range: PianoLayout.displayRange(covering: [practiceRange] + (typing.isEnabled ? [typing.keyboard.playableRange] : []),
                                            minimumOctaves: 3),
            heldNotes: input.heldNotes,
            marks: marks,
            keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
            naming: settings.value.octaveNaming,
            noteNames: .cOnly,
            input: input.onScreen
        )
    }

    /// The keys the chosen staff can ask for.
    private var practiceRange: ClosedRange<Int> {
        let clefs = settings.value.intervals.clef.clefs
        let positions = IntervalSettings.positions
        let low = clefs.map { $0.pitch(atStaffPosition: positions.lowerBound).midiNumber - 1 }.min() ?? 48
        let high = clefs.map { $0.pitch(atStaffPosition: positions.upperBound).midiNumber + 1 }.max() ?? 84
        return low...high
    }

    private var marks: [UInt8: Color] {
        var marks: [UInt8: Color] = [:]
        if let attempt = quiz.lastAttempt {
            for note in attempt.playedNotes { marks[note] = .red }
            for pitch in attempt.item.notes { if let key = pitch.midiNote { marks[key] = .green } }
        } else if let step = quiz.session.lastStep, !step.correct, let key = UInt8(exactly: step.note) {
            marks[key] = .red
        }
        return marks
    }
}

// MARK: Statistics

/// Session tiles, and a grid of intervals (rows) by how they're written (columns).
struct IntervalStatisticsView: View {
    @Environment(StatsController.self) private var stats
    @Environment(SettingsStore.self) private var settings
    @Environment(IntervalController.self) private var quiz

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                SessionSummary(session: quiz.session, lifetimeAttempts: lifetimeAttempts)
                IntervalHeatmap(settings: settings.value.intervals, book: stats.book)
                MasteryLegend()
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Interval Reading")
        .navigationSubtitle("Statistics")
    }

    private var lifetimeAttempts: Int {
        stats.book.entries.filter { $0.key.hasPrefix(IntervalItem.statsPrefix) }.values.reduce(0) { $0 + $1.attempts }
    }
}

struct IntervalHeatmap: View {
    let settings: IntervalSettings
    let book: StatsBook

    private let cellSize: CGFloat = 42

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Intervals").font(.headline)
            Grid(alignment: .leading, horizontalSpacing: 2, verticalSpacing: 2) {
                GridRow {
                    Color.clear.frame(width: 1, height: 1)
                    ForEach(IntervalPresentation.allCases, id: \.self) { presentation in
                        Text(presentation.title)
                            .font(.caption)
                            .foregroundStyle(settings.presentations.contains(presentation) ? .secondary : .tertiary)
                            .frame(width: 72)
                    }
                }
                ForEach(IntervalSettings.allIntervals, id: \.self) { interval in
                    GridRow {
                        Text(interval.name.capitalizedFirst)
                            .font(.callout)
                            .foregroundStyle(settings.numbers.contains(interval.number) ? .primary : .tertiary)
                            .frame(minWidth: 130, alignment: .leading)
                        ForEach(IntervalPresentation.allCases, id: \.self) { presentation in
                            HeatmapCell(label: interval.shortName,
                                        stats: book.entries[IntervalItem.statsKey(interval, presentation)],
                                        name: "\(interval.name), \(presentation.title.lowercased())")
                                .frame(width: 72, height: cellSize)
                        }
                    }
                }
            }
            Text("Columns: stacked (played together), upward and downward (one note after the other).")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
