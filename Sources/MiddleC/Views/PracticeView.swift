import MiddleCCore
import SwiftUI

/// The quiz: a note on the staff, answered on the piano or with Musical Typing.
struct PracticeView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(\.hasFixedSetup) private var hasFixedSetup
    @Environment(QuizController.self) private var quiz
    @Environment(StatsController.self) private var stats

    private var staffKind: StaffKind {
        switch settings.value.clefSetting {
        case .treble: .single(.treble)
        case .bass: .single(.bass)
        case .grand: .grand
        }
    }

    private var noteColor: Color {
        if let search = quiz.search { return search.isFound ? .green : .primary }
        guard let attempt = quiz.lastAttempt else { return .primary }
        return attempt.isCorrect ? .green : .red
    }

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            if let sprint = quiz.sprint {
                SprintBar(sprint: sprint, best: quiz.sprintBest)
                    .padding(.horizontal, 24)
                    .padding(.top, 16)
            }
            StaffView(kind: staffKind, note: quiz.session.currentItem, noteColor: noteColor,
                      aside: quiz.search.flatMap { $0.missedEvent(on: staffKind) }, name: noteName)
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(.easeOut(duration: 0.15), value: quiz.lastAttempt != nil)
                .overlay {
                    if let sprint = quiz.sprint { SprintCountdown(sprint: sprint) }
                }

            FeedbackRow(attempt: quiz.lastAttempt, search: quiz.search, naming: settings.value.octaveNaming,
                        acceptAnyOctave: settings.value.acceptAnyOctave,
                        emptyPick: settings.value.noteSetIsEmpty, isNew: isNew, isBack: quiz.isBack)
                .frame(height: 44)
                .padding(.bottom, 8)

            Divider()

            PracticeKeyboard()
                .frame(height: 120)
                .padding(12)
        }
        .navigationTitle("Note Identification")
        .navigationSubtitle(sessionSummary)
        .toolbar {
            if !hasFixedSetup {
                ToolbarItem(placement: .principal) {
                    Picker("Staff", selection: $settings.value.clefSetting) {
                        ForEach(ClefSetting.allCases, id: \.self) { Text($0.title) }
                    }
                    .pickerStyle(.segmented)
                    .fixedSize()
                }
                ToolbarItem {
                    Menu("Notes", systemImage: "scope") {
                        Picker("Notes", selection: $settings.value.noteSet) {
                            ForEach(NoteSet.allCases, id: \.self) { Text($0.title) }
                        }
                        .pickerStyle(.inline)
                        .labelsHidden()
                        Toggle("Show Names of New Notes", isOn: $settings.value.namesFade)
                    }
                    .help(NoteSetDescription.text(for: settings.value))
                }
                ToolbarItem {
                    Toggle("Accidentals", systemImage: "number", isOn: $settings.value.includeAccidentals)
                        .help("Include sharps and flats")
                }
                ToolbarItem {
                    Toggle("Any Octave", systemImage: "arrow.up.arrow.down", isOn: $settings.value.acceptAnyOctave)
                        .help("Accept the right note in any octave (F5 and F6 both count for F5)")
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
                    .help("Skip to the next note (Return)")
            }
            ToolbarItem {
                if quiz.sprint == nil {
                    Button("Sprint", systemImage: "stopwatch") { quiz.startSprint() }
                        .keyboardShortcut("t", modifiers: .command)
                        .help("Timed sprint: as many notes as you can in 60 seconds (⌘T)")
                } else {
                    Button("Stop Sprint", systemImage: "stop.circle") { quiz.stopSprint() }
                        .keyboardShortcut(.escape, modifiers: [])
                        .help("Stop the sprint without recording it (Esc)")
                }
            }
            ToolbarItem {
                Button("New Session", systemImage: "arrow.counterclockwise") { quiz.resetSession() }
                    .help("Reset session score")
                    .disabled(quiz.sprint != nil)
            }
        }
        .sheet(isPresented: Binding(get: { quiz.sprintOutcome != nil },
                                    set: { if !$0 { quiz.dismissSprintOutcome() } })) {
            if let outcome = quiz.sprintOutcome {
                SprintResultSheet(outcome: outcome) { quiz.startSprint() }
            }
        }
        .onAppear { quiz.activate() }
        .onDisappear { quiz.deactivate() }
        .onChange(of: settings.value) { quiz.settingsChanged() }
    }

    /// Nothing is given away in a sprint.
    private var noteName: String? {
        guard quiz.sprint == nil, let item = quiz.session.currentItem,
              settings.value.nameHelp(for: item, stats: stats.book) == .staffAndKey else { return nil }
        return item.pitch.name(settings.value.octaveNaming)
    }

    /// Just added to the few being asked.
    private var isNew: Bool {
        guard settings.value.noteSet == .growing, quiz.sprint == nil, let item = quiz.session.currentItem else { return false }
        return stats.book[item] == nil && settings.value.asked(stats: stats.book).count > SmallSteps.start
    }

    private var sessionSummary: String {
        let session = quiz.session
        let steps = settings.value.noteSet == .growing && quiz.sprint == nil
            ? "\(settings.value.asked(stats: stats.book).count) of \(settings.value.candidates().count) notes so far" : nil
        guard let accuracy = session.accuracy else { return steps ?? "Play the note you see" }
        var parts = [steps].compactMap(\.self) + ["\(session.correctCount) of \(session.attempts.count) on the first try (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"]
        if let time = session.averageCorrectResponseTime {
            parts.append("avg \(time.formatted(.units(allowed: [.seconds], fractionalPart: .show(length: 1))))")
        }
        return parts.joined(separator: " · ")
    }

    private func debugAnswer(_ fake: FakeInputSource, correct: Bool) {
        guard let target = quiz.session.currentItem?.pitch.midiNumber else { return }
        fake.tap(UInt8(clamping: correct ? target : target + 1))
    }
}

/// Time left, score so far, and the best to beat.
struct SprintBar: View {
    let sprint: Sprint
    let best: SprintResult?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { _ in
            let remaining = sprint.remaining(at: .now)
            HStack(spacing: 16) {
                Text(remaining, format: .time(pattern: .minuteSecond))
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(remaining < .seconds(10) && sprint.hasStarted(at: .now) ? Color.orange : .primary)
                ProgressView(value: remaining / sprint.duration)
                    .progressViewStyle(.linear)
                Label("\(sprint.correct)", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .monospacedDigit()
                    .help("Correct")
                Label("\(sprint.wrong)", systemImage: "xmark.circle.fill")
                    .foregroundStyle(.red)
                    .monospacedDigit()
                    .help("Wrong")
                Text(best.map { "Best \($0.correct)" } ?? "No best yet")
                    .foregroundStyle(.secondary)
            }
            .font(.title3)
            .accessibilityElement(children: .combine)
        }
    }
}

/// "3, 2, 1" over the empty staff before the first note.
struct SprintCountdown: View {
    let sprint: Sprint

    var body: some View {
        TimelineView(.periodic(from: .now, by: 0.1)) { _ in
            let now = ContinuousClock.now
            if !sprint.hasStarted(at: now) {
                let seconds = Int(now.duration(to: sprint.startsAt) / .seconds(1)) + 1
                VStack(spacing: 4) {
                    Text("\(seconds)")
                        .font(.system(size: 72, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(countsDown: true))
                    Text("Get ready").font(.title3).foregroundStyle(.secondary)
                }
                .animation(.default, value: seconds)
            }
        }
    }
}

struct SprintResultSheet: View {
    let outcome: QuizController.SprintOutcome
    let onAgain: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let result = outcome.result
        VStack(spacing: 16) {
            Image(systemName: outcome.isNewBest ? "trophy.fill" : "stopwatch")
                .font(.system(size: 40))
                .foregroundStyle(outcome.isNewBest ? Color.yellow : .secondary)
            Text(outcome.isNewBest ? "New Best!" : "Time's Up")
                .font(.title2.weight(.semibold))
            VStack(spacing: 2) {
                Text("\(result.correct)")
                    .font(.system(size: 56, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text(result.correct == 1 ? "note correct" : "notes correct").foregroundStyle(.secondary)
            }
            Text(details).foregroundStyle(.secondary).multilineTextAlignment(.center)
            HStack {
                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("Again") {
                    dismiss()
                    onAgain()
                }
                .keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
        }
        .padding(28)
        .frame(minWidth: 300)
    }

    private var details: String {
        let result = outcome.result
        var parts: [String] = []
        parts.append(result.wrong == 0 ? "No mistakes" : "\(result.wrong) wrong")
        if let accuracy = result.accuracy {
            parts.append("\(accuracy.formatted(.percent.precision(.fractionLength(0)))) accuracy")
        }
        var text = parts.joined(separator: " · ")
        if let previous = outcome.previousBest {
            text += outcome.isNewBest ? "\nPrevious best: \(previous.correct)" : "\nBest: \(previous.correct)"
        }
        return text
    }
}

/// Result line under the staff. Fixed height, so the staff doesn't jump when feedback appears.
struct FeedbackRow: View {
    let attempt: QuizSession.Attempt?
    let search: NoteSearch?
    let naming: OctaveNaming
    let acceptAnyOctave: Bool
    /// The custom pick has nothing on this staff, so every note in range is being asked.
    let emptyPick: Bool
    var isNew = false
    /// It was missed earlier, and came back.
    var isBack = false

    var body: some View {
        Group {
            if let search, search.isFound {
                Label("You found it: \(search.item.pitch.name(naming))", systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else if let search {
                Text(search.hint(acceptAnyOctave: acceptAnyOctave, naming: naming))
            } else if let attempt {
                if attempt.isCorrect {
                    Label(attempt.item.pitch.name(naming) + (isBack ? ": now you know it!" : ""), systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                } else {
                    HStack(spacing: 8) {
                        Label(attempt.item.pitch.name(naming), systemImage: "xmark.circle.fill")
                            .foregroundStyle(.red)
                        Text("You played \(attempt.playedName(naming))")
                            .foregroundStyle(.secondary)
                    }
                }
            } else if emptyPick {
                Text("No notes picked for this staff: practising all notes")
                    .foregroundStyle(.tertiary)
            } else if isNew {
                Text("Here’s a new one").foregroundStyle(.tint)
            } else {
                Text(acceptAnyOctave ? "Play this note in any octave" : "Play this note, or click it on the keyboard below")
                    .foregroundStyle(.tertiary)
            }
        }
        .font(.title2.weight(.medium))
        .contentTransition(.opacity)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .padding(.horizontal, 24)
        .animation(.easeOut(duration: 0.15), value: attempt)
        .animation(.easeOut(duration: 0.15), value: search)
    }
}

extension NoteSearch {
    /// The key last played, in grey beside the note. On the grand staff it goes on the note's own staff if there's room, and nil
    /// when it's too far off to be drawn.
    func missedEvent(on kind: StaffKind) -> StaffEvent? {
        guard !isFound else { return nil }
        var clef = item.clef
        if kind == .grand, !(-4...12).contains(clef.staffPosition(of: missedPitch)) { clef = clef == .treble ? .bass : .treble }
        guard (-8...16).contains(clef.staffPosition(of: missedPitch)) else { return nil }
        return StaffEvent(PracticeItem(pitch: missedPitch, clef: clef), color: .secondary)
    }
}

/// The piano under the staff: held keys, Musical Typing caps, and after an answer, the correct key in green
/// (and in a sprint, a wrong key in red). While a missed note is being looked for, its key is marked after the second miss.
private struct PracticeKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @Environment(QuizController.self) private var quiz
    @Environment(StatsController.self) private var stats

    var body: some View {
        let typing = input.musicalTyping
        let value = settings.value
        PianoKeyboardView(
            range: PianoLayout.displayRange(covering: practiceRanges + (typing.isEnabled ? [typing.keyboard.playableRange] : [])),
            heldNotes: input.heldNotes,
            marks: marks,
            keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
            named: named,
            naming: value.octaveNaming,
            input: input.onScreen
        )
    }

    /// Keys of the notes being asked that aren't learnt yet.
    private var named: Set<UInt8> {
        guard quiz.sprint == nil, settings.value.namesFade else { return [] }
        return Set(settings.value.asked(stats: stats.book).filter { settings.value.nameHelp(for: $0, stats: stats.book) != .none }
            .compactMap(\.pitch.midiNote))
    }

    private var practiceRanges: [ClosedRange<Int>] {
        let midis = settings.value.candidates().map(\.pitch.midiNumber)
        guard let low = midis.min(), let high = midis.max() else { return [] }
        return [low...high]
    }

    private var marks: [UInt8: Color] {
        if let search = quiz.search {
            guard search.showsKey || search.isFound, let target = search.item.pitch.midiNote else { return [:] }
            return [target: .green]
        }
        guard let attempt = quiz.lastAttempt, let target = attempt.item.pitch.midiNote else { return [:] }
        var marks: [UInt8: Color] = [target: .green]
        marks[attempt.played] = attempt.isCorrect ? .green : .red
        return marks
    }
}
