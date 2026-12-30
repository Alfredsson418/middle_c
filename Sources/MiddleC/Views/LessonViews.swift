import MiddleCCore
import SwiftUI

/// A section's lessons: a list, each opening the lesson player.
struct LessonsView: View {
    let section: String
    let lessons: [Lesson]
    /// Opens the section's Practice screen.
    var onPractise: (() -> Void)?
    @Environment(LessonStore.self) private var store
    @State private var path: [String] = []
    @State private var cheatSheet: Lesson?

    var body: some View {
        NavigationStack(path: $path) {
            List(Array(lessons.enumerated()), id: \.element.id) { index, lesson in
                NavigationLink(value: lesson.id) {
                    LessonRow(number: index + 1, lesson: lesson, progress: store.progress) { cheatSheet = lesson }
                }
                .contextMenu {
                    Button("Open Lesson", systemImage: "play") { path.append(lesson.id) }
                    if lesson.cheatSheet != nil {
                        Button("Show Cheat Sheet", systemImage: "list.bullet.rectangle") { cheatSheet = lesson }
                        Button("Print Cheat Sheet…", systemImage: "printer") { CheatSheetPrinter.print(lesson) }
                    }
                }
            }
            .sheet(item: $cheatSheet) { lesson in CheatSheetSheet(lesson: lesson) }
            .navigationDestination(for: String.self) { id in
                if let lesson = lessons.first(where: { $0.id == id }) {
                    LessonPlayerView(lesson: lesson, onPractise: onPractise)
                }
            }
            .navigationTitle(section)
            .navigationSubtitle("Lessons")
        }
    }
}

private struct LessonRow: View {
    let number: Int
    let lesson: Lesson
    let progress: LessonProgress
    let showCheatSheet: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                if progress.completed.contains(lesson.id) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                } else {
                    Image(systemName: "\(number).circle").foregroundStyle(.secondary)
                }
            }
            .font(.title2)
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(lesson.title).font(.headline)
                    ForEach(LessonAudience.allCases.filter(lesson.audiences.contains), id: \.self) { audience in
                        Text(audience.title)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(.quaternary, in: .capsule)
                    }
                }
                Text(lesson.summary).foregroundStyle(.secondary)
            }
            Spacer()
            if let step = progress.resumeStep[lesson.id] {
                Text("Step \(step + 1) of \(lesson.steps.count)").font(.callout).foregroundStyle(.secondary)
            }
            if lesson.cheatSheet != nil {
                Button("Cheat Sheet", systemImage: "list.bullet.rectangle", action: showCheatSheet)
                    .labelStyle(.titleAndIcon)
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .help("Show the cheat sheet")
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityValue(progress.completed.contains(lesson.id) ? "Completed" : "")
        .accessibilityAction(named: "Show Cheat Sheet", showCheatSheet)
    }
}

/// One lesson, a step at a time: text, an illustration (staff, grand staff, keyboard), a task if there is
/// one, Back and Next.
struct LessonPlayerView: View {
    let lesson: Lesson
    var onPractise: (() -> Void)?
    /// Instead of going back to where the lesson was opened from.
    var onDone: (() -> Void)?

    @Environment(LessonStore.self) private var store
    @Environment(SoundController.self) private var sound
    @Environment(SettingsStore.self) private var settings
    @Environment(LessonInput.self) private var lessonInput
    @Environment(InputHub.self) private var input
    @Environment(\.dismiss) private var dismiss

    @State private var index = 0
    @State private var task: LessonTaskState?
    @State private var feedback: Feedback?
    @State private var wrongKey: Int?
    @State private var loaded = false
    @State private var inputOwner = UUID()
    @State private var showsCheatSheet = false
    /// When the step appeared or its task was solved. Middle C goes on only a moment later, so a key that's still part of the
    /// answer doesn't.
    @State private var readySince = ContinuousClock.now
    /// Times the step's rhythm was played through, clean or not.
    @State private var rhythmTries = 0
    /// The notes of a step's music that are still to come.
    @State private var sounding: [Task<Void, Never>] = []

    enum Feedback: Equatable {
        case right
        case progress(found: Int, of: Int)
        case wrong(String)
        /// Rhythm: how it went. Not a failure, so not red.
        case almost(String)
    }

    /// Forgiving: lessons are about reading the rhythm, precision is for Practice.
    private static let rhythmTolerance: Duration = .milliseconds(120)

    private var step: LessonStep { lesson.steps[index] }
    private var isLast: Bool { index == lesson.steps.count - 1 }
    /// Nobody gets stuck on timing (a delay in the headphones would do it): two tries at a rhythm are enough to go on.
    private var canContinue: Bool { step.task == nil || step.task == .pressPedal || task?.isSolved == true || rhythmTries >= 2 }
    private var showsKeyboard: Bool { step.keyboard != nil || step.task?.targets != nil || step.task == .playRhythm }
    private var rhythm: RhythmSession { lessonInput.rhythm }

    /// The player's own pads, unless they leave out something the lesson needs.
    private var padLayout: PadLayout {
        let own = settings.value.drums.layout
        return Set(DrumPiece.allCases.filter { piece in lesson.steps.contains { $0.asks(for: piece) } }).isSubset(of: own.pieces) ? own : .generalMIDI
    }

    private var padMarks: [DrumPiece: Color] {
        var marks = Dictionary(uniqueKeysWithValues: (step.pads ?? []).map { ($0, Color.accentColor.opacity(0.6)) })
        // With a grid to read, finding the pad is the exercise.
        if step.groove != nil, step.task != nil { marks = [:] }
        if let wrongKey, let piece = DrumPiece(generalMIDI: wrongKey) { marks[piece] = .red }
        return marks
    }

    var body: some View {
        VStack(spacing: 0) {
            ProgressView(value: Double(index + 1), total: Double(lesson.steps.count))
                .progressViewStyle(.linear)
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .accessibilityLabel("Step \(index + 1) of \(lesson.steps.count)")

            Text(Self.markdown(step.text))
                .font(.title2)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 640)
                .frame(minHeight: 100)
                .padding(.horizontal, 24)
                .id(index)
                .transition(.opacity)

            illustration
                .frame(maxWidth: 760, maxHeight: .infinity)
                .padding(.horizontal, 24)

            LessonFooter(step: step, feedback: feedback, soundOff: sound.isSilent, rhythm: rhythm,
                         play: { playRhythm() }, listen: { listen() })
                .frame(height: 44)
                .padding(.vertical, 6)

            if step.usesPads {
                PadGridView(layout: padLayout, heldNotes: input.heldNotes, marks: padMarks,
                            showsKeys: input.musicalTyping.isEnabled, input: input.onScreen)
                    .frame(width: 440, height: 184)
                    .padding(.bottom, 10)
            }

            if showsKeyboard {
                LessonKeyboard(step: step, found: task?.found ?? [], wrongKey: wrongKey)
                    .frame(height: 120)
                    .padding(.horizontal, 12)
                    .padding(.bottom, 8)
            }

            Divider()
            navigation
        }
        .navigationTitle(lesson.title)
        .toolbar {
            if lesson.cheatSheet != nil {
                Button("Cheat Sheet", systemImage: "list.bullet.rectangle") { showsCheatSheet = true }
                    .labelStyle(.titleAndIcon)
                    .help("Show the lesson's cheat sheet")
            }
        }
        .sheet(isPresented: $showsCheatSheet) { CheatSheetSheet(lesson: lesson) }
        .focusedSceneValue(\.cheatSheetLesson, lesson)
        .playsPads(step.usesPads ? padLayout : nil)
        .goesOnWithMiddleC { goOn(with: $0) }
        .animation(.easeOut(duration: 0.2), value: index)
        .onAppear {
            lessonInput.begin(inputOwner, onFinish: { run in rhythmFinished(run) }, onPedalUp: { pedalUp() }, handler: { event in handle(event) })
            guard !loaded else { return }
            loaded = true
            enter(store.progress.startStep(for: lesson))
        }
        .onDisappear {
            sounding.forEach { $0.cancel() }
            lessonInput.end(inputOwner)
        }
    }

    @ViewBuilder
    private var illustration: some View {
        if let illustration = step.rhythm {
            RhythmStaffView(pattern: illustration.pattern, results: rhythm.run?.judge.results ?? [], labels: illustration.labels)
                .frame(maxHeight: 200)
        } else if let illustration = step.score {
            ScoreView(score: illustration.score).frame(maxHeight: 300)
        } else if let groove = step.groove {
            TimelineView(.animation(minimumInterval: 1 / 30, paused: !lessonInput.groove.isRunning)) { _ in
                StepGridView(groove: groove, marks: hitMarks(groove), playhead: playhead(groove))
            }
        } else if step.usesPads {
            Spacer(minLength: 0)
        } else if let staff = step.staff {
            LessonStaffView(illustration: staff, mark: mark, onClick: clickHandler)
                .frame(maxHeight: 280)
        } else if let grand = step.grandStaff {
            StaffView(kind: .grand, note: grand.note.map { PracticeItem(pitch: $0, clef: grand.clef) })
                .frame(maxHeight: 320)
        } else if !showsKeyboard {
            Image(systemName: step.symbol ?? "ear")
                .font(.system(size: 72, weight: .light))
                .foregroundStyle(.secondary)
                .frame(maxHeight: .infinity)
                .accessibilityHidden(true)
        } else {
            Spacer(minLength: 0)
        }
    }

    private var navigation: some View {
        HStack {
            Button("Back", systemImage: "chevron.left") { enter(index - 1) }
                .keyboardShortcut(.leftArrow, modifiers: [])
                .disabled(index == 0)
            Spacer()
            Text("\(index + 1) of \(lesson.steps.count)").foregroundStyle(.secondary).monospacedDigit()
            Spacer()
            if middleCGoesOn { MiddleCHint() }
            if isLast {
                if lesson.offersPractice, let onPractise {
                    Button("Practise This") {
                        store.complete(lesson)
                        onPractise()
                    }
                }
                Button("Done") { finish() }
                    .keyboardShortcut(.defaultAction)
            } else {
                Button { if canContinue { enter(index + 1) } } label: {
                    Label("Next", systemImage: "chevron.right").labelStyle(.titleAndIcon)
                }
                .keyboardShortcut(.rightArrow, modifiers: [])
                .disabled(!canContinue)
                .help(canContinue ? "Next step (→)" : "Complete the task first")
            }
        }
        .controlSize(.large)
        .padding(16)
    }

    /// Until a task is solved its keys are answers. Trying a rhythm again takes any key, so there only a clean one frees middle C.
    private var middleCGoesOn: Bool {
        guard step.task == nil || task?.isSolved == true, !rhythm.isRunning else { return false }
        return !step.usesPads || padLayout.piece(for: SpelledPitch.middleC.midiNumber) == nil
    }

    private func goOn(with event: NoteEvent) -> Bool {
        guard middleCGoesOn, event.timestamp > readySince + .milliseconds(400) else { return false }
        if isLast { finish() } else { enter(index + 1) }
        return true
    }

    // MARK: Drums

    private func playhead(_ groove: Groove) -> Int? {
        guard lessonInput.groove.isRunning, let beat = lessonInput.groove.metronome.grid?.beat(at: .now), beat >= 0,
              beat < Double(groove.beatCount) else { return nil }
        return Int(beat * Double(Groove.stepsPerBeat))
    }

    /// The hits played so far, green on the grid.
    private func hitMarks(_ groove: Groove) -> [Groove.Cell: TempoResult.Mark] {
        guard case .hitPads = step.task, let task else { return [:] }
        return Dictionary(uniqueKeysWithValues: groove.hits.prefix(task.progress).map { ($0, .right) })
    }

    // MARK: Staff clicks

    private var clickHandler: ((Int) -> Void)? {
        guard case .clickStaff = step.task else { return nil }
        return { position in click(position) }
    }

    private var mark: (position: Int, color: Color)? {
        guard case .clickStaff(let target) = step.task, task?.isSolved == true else { return nil }
        return (target, .green)
    }

    private func click(_ position: Int) {
        guard var state = task, !state.isSolved else { return }
        if state.task.isSolved(byClicking: position) {
            state.markSolved()
            task = state
            show(.right)
        } else {
            show(.wrong("That's the \(StaffPositionName.name(of: position)). Try again."))
        }
    }

    // MARK: Keys

    private func handle(_ event: NoteEvent) {
        if step.task == .playRhythm {
            if rhythm.handle(event) { playRhythm() }
            return
        }
        guard var state = task else { return }
        var note = Int(event.midiNote)
        if step.usesPads {
            guard let piece = padLayout.piece(for: note) else { return }
            note = piece.note
        }
        let outcome = state.handle(note: note)
        task = state
        switch outcome {
        case .solved:
            wrongKey = nil
            show(.right)
        case .progress:
            wrongKey = nil
            show(.progress(found: state.progress, of: state.task.noteCount))
        case .wrong:
            wrongKey = note
            let name = step.usesPads ? DrumPiece(generalMIDI: note).map { "the \($0.title.lowercased())" } ?? "another pad"
                : SpelledPitch(midi: note).name(settings.value.octaveNaming)
            show(.wrong("That's \(name). Try again."))
        case .ignored:
            break
        }
    }

    private func pedalUp() {
        guard step.task == .pressPedal, task?.isSolved == false else { return }
        task?.markSolved()
        show(.right)
    }

    private func show(_ newFeedback: Feedback) {
        feedback = newFeedback
        if newFeedback == .right { readySince = .now }
        let text = switch newFeedback {
        case .right: "Right"
        case .progress(let found, let total): "\(found) of \(total)"
        case .wrong(let message), .almost(let message): message
        }
        AccessibilityNotification.Announcement(text).post()
    }

    // MARK: Rhythm

    private func playRhythm() {
        guard let illustration = step.rhythm else { return }
        if rhythm.isRunning { return rhythm.cancel() }
        feedback = nil
        rhythm.start(settings.value.rhythmTake(illustration.pattern, bpm: illustration.bpm, tolerance: Self.rhythmTolerance))
    }

    private func rhythmFinished(_ run: RhythmRun) {
        guard step.task == .playRhythm, run.averageDistance != nil else { return }
        rhythmTries += 1
        if run.isClean {
            task?.markSolved()
            show(.right)
        } else {
            show(.almost(RhythmFeedback.swingHint(run) ?? RhythmFeedback.text(for: run)))
        }
    }

    // MARK: Navigation

    private func enter(_ newIndex: Int) {
        guard lesson.steps.indices.contains(newIndex) else { return }
        rhythm.cancel()
        lessonInput.groove.cancel()
        sounding.forEach { $0.cancel() }
        sounding = []
        rhythmTries = 0
        index = newIndex
        readySince = .now
        let newStep = lesson.steps[newIndex]
        task = newStep.task.map(LessonTaskState.init)
        feedback = nil
        wrongKey = nil
        store.reached(step: newIndex, of: lesson)
        // A task with a sound is a listening question: play it straight away.
        if newStep.task != nil, !newStep.sound.isEmpty {
            listen(after: .milliseconds(300))
        }
    }

    private func finish() {
        store.complete(lesson)
        if let onDone { onDone() } else { dismiss() }
    }

    private func listen(after delay: Duration = .zero) {
        if let groove = step.groove {
            if lessonInput.groove.isRunning { return lessonInput.groove.cancel() }
            let take = GrooveTake(groove, loops: 1)
            var moment = 0
            lessonInput.groove.listen(.init(plan: take.plan, bpm: groove.bpm, clickVolume: settings.value.metronome.volume, makeRun: {
                KeyRun(moments: take.moments, beatCount: take.plan.beatCount, anyOctave: false, grid: $0)
            })) { [sound] _ in
                take.pieces(atMoment: moment).forEach { sound.playDrum($0) }
                moment += 1
            }
            return
        }
        if let illustration = step.rhythm {
            feedback = nil
            rhythm.listen(settings.value.rhythmTake(illustration.pattern, bpm: illustration.bpm, tolerance: .zero)) { length in
                sound.play(60, length: length)
            }
            return
        }
        if let illustration = step.score {
            sounding.forEach { $0.cancel() }
            let tick = Duration.seconds(60 / Double(illustration.bpm)) / Score.ticksPerQuarter
            sounding = illustration.moments.flatMap { moment in
                moment.strikes.compactMap { sound.play(UInt8(clamping: $0.key), after: delay + tick * (Double(moment.tick) + $0.start), length: tick * $0.length * 0.92) }
            }
            return
        }
        for (i, note) in step.sound.enumerated() {
            sound.play(UInt8(note), after: delay + .milliseconds(420 * i))
        }
    }

    /// Lesson text uses **bold** for the terms being introduced.
    static func markdown(_ text: String) -> AttributedString {
        (try? AttributedString(markdown: text)) ?? AttributedString(text)
    }
}

/// Task feedback or hint, plus a Listen button for steps with sound.
private struct LessonFooter: View {
    let step: LessonStep
    let feedback: LessonPlayerView.Feedback?
    let soundOff: Bool
    let rhythm: RhythmSession
    /// Starts or stops the step's rhythm.
    let play: () -> Void
    let listen: () -> Void

    private var playsRhythm: Bool { step.task == .playRhythm }

    var body: some View {
        HStack(spacing: 16) {
            Group {
                if rhythm.isRunning {
                    RhythmBeat(session: rhythm)
                } else {
                switch feedback {
                case .almost(let text):
                    Label(text, systemImage: "arrow.counterclockwise").foregroundStyle(.orange)
                case .right:
                    Label("Right!", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                case .progress(let found, let total):
                    Label("\(found) of \(total)", systemImage: "checkmark.circle").foregroundStyle(.green)
                case .wrong(let text):
                    Label(text, systemImage: "xmark.circle.fill").foregroundStyle(.red)
                case nil:
                    switch step.task {
                    case .clickStaff: Text("Click on the staff").foregroundStyle(.tertiary)
                    case .play, .playEach: Text("Play it on your keyboard").foregroundStyle(.tertiary)
                    case .playInOrder, .playMoments: Text("Play the notes in order").foregroundStyle(.tertiary)
                    case .hitPads(let pieces): Text(pieces.count == 1 ? "Hit the pad" : "Hit the pads in order").foregroundStyle(.tertiary)
                    case .pressPedal: Text("Press the pedal and let it up, or just go on").foregroundStyle(.tertiary)
                    case .playRhythm: Text("Play any key to start the count-in").foregroundStyle(.tertiary)
                    case nil: EmptyView()
                    }
                }
                }
            }
            .font(.title3)
            if playsRhythm {
                Button(rhythm.isRunning ? "Stop" : "Start", systemImage: rhythm.isRunning ? "stop.fill" : "play.fill", action: play)
                    .keyboardShortcut(.space, modifiers: [])
                    .help("Start or stop the count-in (Space)")
            }
            if step.rhythm != nil {
                Button("Listen", systemImage: "speaker.wave.2", action: listen)
                    .keyboardShortcut(playsRhythm ? nil : KeyboardShortcut(.space, modifiers: []))
                    .disabled(soundOff || rhythm.isRunning)
                    .help(soundOff ? "Sound is off (Settings → Sound)" : "Hear the rhythm with the click")
            }
            if step.groove != nil {
                Button("Listen", systemImage: "speaker.wave.2", action: listen)
                    .keyboardShortcut(.space, modifiers: [])
                    .disabled(soundOff)
                    .help(soundOff ? "Sound is off (Settings → Sound)" : "Hear the beat with the click (Space)")
            }
            if !step.sound.isEmpty || step.score != nil {
                Button("Listen", systemImage: "speaker.wave.2", action: listen)
                    .keyboardShortcut(.space, modifiers: [])
                    .disabled(soundOff)
                    .help(soundOff ? "Sound is off (Settings → Sound)" : "Play the sound (Space)")
            }
        }
    }
}

/// The piano under a lesson step: highlighted keys and labels from the step, keys found so far in green,
/// the last wrong key in red. No note names: several lessons are about finding keys without them.
private struct LessonKeyboard: View {
    let step: LessonStep
    let found: Set<Int>
    let wrongKey: Int?
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        let typing = input.musicalTyping
        let labels = step.keyboard?.labels ?? [:]
        PianoKeyboardView(
            range: PianoLayout.displayRange(covering: ranges + (typing.isEnabled ? [typing.keyboard.playableRange] : []),
                                            minimumOctaves: 3),
            heldNotes: input.heldNotes,
            marks: marks,
            keyLabels: labels.isEmpty
                ? (typing.isEnabled ? typing.keyboard.noteLabels : [:])
                : Dictionary(uniqueKeysWithValues: labels.compactMap { key, text in UInt8(exactly: key).map { ($0, text) } }),
            naming: settings.value.octaveNaming,
            noteNames: .none,
            input: input.onScreen
        )
    }

    /// Keys worth showing: what's highlighted or labelled, and the task's keys when there are only a few.
    private var ranges: [ClosedRange<Int>] {
        var keys = found.union(step.keyboard?.highlighted ?? [])
        keys.formUnion(step.keyboard?.labels.keys.map { $0 } ?? [])
        if let targets = step.task?.targets, targets.count <= 6 { keys.formUnion(targets) }
        guard let low = keys.min(), let high = keys.max() else { return [48...83] }
        return [low...high]
    }

    private var marks: [UInt8: Color] {
        var marks: [UInt8: Color] = [:]
        for key in step.keyboard?.highlighted ?? [] { if let k = UInt8(exactly: key) { marks[k] = .accentColor.opacity(0.6) } }
        for key in found { if let k = UInt8(exactly: key) { marks[k] = .green } }
        if let wrongKey, let k = UInt8(exactly: wrongKey) { marks[k] = .red }
        return marks
    }
}
