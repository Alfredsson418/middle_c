import MiddleCCore
import SwiftUI

/// Practice without an end: everything is made up, and the level follows how it goes. Each skill has its own.
struct EndlessView: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            ChoiceBar(title: "Skill", choices: EndlessSkill.allCases, selection: $settings.value.endless.skill) { $0.title }
            switch settings.value.endless.skill {
            case .reading: EndlessReadingView()
            case .rhythm: EndlessRhythmView()
            case .ear: EndlessEarView()
            case .chords: EndlessChordView()
            }
        }
    }
}

private struct EndlessReadingView: View {
    @Environment(EndlessController.self) private var quiz
    @Environment(SettingsStore.self) private var settings
    @Environment(StatsController.self) private var stats
    @Environment(InputHub.self) private var input

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                if let item = quiz.session.currentItem {
                    EndlessTop(track: item.track.endless, step: item.step, news: item.news.map(EndlessNews.init))
                    ReadingPiece(item: item, marks: marks(item), isGentle: quiz.pace == nil, cursor: cursor(item))
                        .id(item)
                }
                EndlessFeedbackRow().frame(height: quiz.pace == nil ? 64 : 90)
            }
            .padding(.top, 12)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            keyboard
                .frame(height: 130)
                .padding(12)
        }
        .modifier(EndlessTitle())
        .focusedSceneValue(\.exportableScore, quiz.session.currentItem.map { ExportableScore($0.score, title: "Endless, Step \($0.step)") })
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Hands", selection: $settings.value.endless.track) {
                    ForEach(ReadingTrack.allCases, id: \.self) { Text($0.title) }
                }
                .pickerStyle(.segmented)
                .fixedSize()
                .help("Which hand to read for. Each has a level of its own.")
            }
            EndlessStepMenu { quiz.skip() }
            TempoToolbar(tempo: tempo)
            if let fake = input.fake {
                ToolbarItem {
                    Menu("Debug", systemImage: "ladybug") {
                        Button("Answer Correctly") { debugAnswer(fake, slips: 0) }.keyboardShortcut("1", modifiers: .command)
                        Button("Answer With Slips") { debugAnswer(fake, slips: 4) }.keyboardShortcut("2", modifiers: .command)
                    }
                    .help("Fake input (debug mode)")
                }
            }
            ToolbarItem {
                Button("Another Piece", systemImage: "forward") { quiz.skip() }
                    .keyboardShortcut(.return, modifiers: [])
                    .help("Another piece at the same step (Return)")
            }
        }
        .onAppear { quiz.activate() }
        .onDisappear { quiz.deactivate() }
        .onChange(of: settings.value) { quiz.settingsChanged() }
    }

    private var tempo: Binding<TempoSettings> { settings.endlessTempo(stats: stats) }

    private func marks(_ item: ReadingItem) -> [SongPassage.NoteRef: TempoResult.Mark] {
        if quiz.pace != nil { return item.marks(quiz.tempoResult?.marks ?? []) }
        return item.marks(item.marks(played: played).map { $0.map { $0 == .right ? .right : .missed } })
    }

    private func cursor(_ item: ReadingItem) -> Int? {
        guard quiz.lastAttempt == nil else { return nil }
        if quiz.pace != nil, let result = quiz.tempoResult { return result.next.map(item.tick(of:)) }
        return item.nextIndex(played: played).map(item.tick(of:))
    }

    private var played: [Int] { quiz.lastAttempt?.playedNotes.map(Int.init) ?? quiz.session.judge?.played ?? [] }

    private var keyboard: some View {
        let typing = input.musicalTyping, item = quiz.session.currentItem
        let keys = item?.pitches.map(\.midiNumber) ?? []
        return PianoKeyboardView(
            range: PianoLayout.displayRange(covering: [(keys.min() ?? 60)...(keys.max() ?? 72)] + (typing.isEnabled ? [typing.keyboard.playableRange] : []),
                                            minimumOctaves: 4),
            heldNotes: input.heldNotes,
            marks: quiz.pace == nil && quiz.lastAttempt == nil ? quiz.marks : [:],
            keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
            naming: settings.value.octaveNaming, noteNames: .cOnly, input: input.onScreen)
    }

    /// Slips: a whole step too high before each of the first few moments.
    private func debugAnswer(_ fake: FakeInputSource, slips: Int) {
        guard let item = quiz.session.currentItem else { return }
        for (index, moment) in item.passage.moments.enumerated() {
            if index < slips, let highest = moment.keys.max(), let wrong = UInt8(exactly: highest + 2) { fake.tap(wrong) }
            moment.keys.compactMap(UInt8.init(exactly:)).forEach { fake.tap($0) }
        }
    }
}

extension SettingsStore {
    /// The step's own tempo, with what the player adds to it.
    fileprivate func endlessTempo(stats: StatsController) -> Binding<TempoSettings> {
        func step() -> ReadingStep { ReadingStep(stats.book.level(self.value.endless.track.endless).step, track: self.value.endless.track) }
        return Binding { self.value.endless.tempo(step()) } set: { self.value.endless.setTempo($0, at: step()) }
    }
}

/// The music: as large as it fits, or in lines to scroll when it's long.
struct ReadingPiece: View {
    let item: ReadingItem
    var marks: [SongPassage.NoteRef: TempoResult.Mark] = [:]
    var isGentle = true
    var cursor: Int?

    private static let sizes: ClosedRange<CGFloat> = 8...14

    var body: some View {
        GeometryReader { geometry in
            let engraver = ScoreEngraver(score: item.score), size = engraver.bestSpacing(in: geometry.size)
            if size >= Self.sizes.lowerBound {
                ScoreView(score: item.score, colors: item.score.colors(marks, isGentle: isGentle), cursor: cursor,
                          symbols: isGentle ? [:] : Score.symbols(marks), spacing: min(size, Self.sizes.upperBound))
            } else {
                SongScore(engraver: engraver, passage: item.passage, cursor: cursor, marks: marks, spacing: Self.sizes.lowerBound, isGentle: isGentle)
            }
        }
    }
}

/// What a step brings, the first time it's there.
struct EndlessNewsCard: View {
    let news: [EndlessNews]
    @State private var showsAll = false
    @State private var sheet: Lesson?

    var body: some View {
        if let latest = news.last {
            EndlessCard(title: "New: \(latest.title)", text: latest.tip) {
                if let lesson = lesson(latest) { Button("Cheat Sheet", systemImage: "list.bullet.rectangle") { sheet = lesson } }
                if news.count > 1 {
                    Button("Also New", systemImage: "ellipsis.circle") { showsAll = true }
                        .help("What else came with the steps in between")
                        .popover(isPresented: $showsAll, arrowEdge: .bottom) { others }
                }
            }
            .sheet(item: $sheet) { CheatSheetSheet(lesson: $0) }
        }
    }

    private var others: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(news.dropLast(), id: \.self) { change in
                VStack(alignment: .leading, spacing: 3) {
                    Text(change.title).font(.headline)
                    Text(change.tip).foregroundStyle(.secondary)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(width: 340, alignment: .leading)
        .padding()
    }

    private func lesson(_ change: EndlessNews) -> Lesson? {
        change.lesson.flatMap(PathView.lesson).flatMap { $0.cheatSheet == nil ? nil : $0 }
    }
}

struct EndlessCard<Buttons: View>: View {
    let title: String
    let text: String
    @ViewBuilder var buttons: Buttons

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.headline)
                Text(text).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            buttons
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(maxWidth: 760)
        .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 10))
        // Room for all of the text. With a fixed size it would set the window's least height, worked out for the narrowest card.
        .layoutPriority(1)
    }
}

extension EndlessCard where Buttons == EmptyView {
    init(title: String, text: String) { self.init(title: title, text: text) { EmptyView() } }
}

/// Where to look after a miss, how it went, and where it goes from here.
private struct EndlessFeedbackRow: View {
    @Environment(EndlessController.self) private var quiz
    @Environment(SettingsStore.self) private var settings
    @Environment(StatsController.self) private var stats

    var body: some View {
        VStack(spacing: 4) {
            if quiz.pace != nil, let session = quiz.tempo {
                TempoStatus(tempo: settings.endlessTempo(stats: stats), session: session, result: quiz.lastAttempt?.tempo,
                            detail: quiz.lastAttempt.flatMap { $0.item.hand(ofMissed: $0.item.marks(played: [], tempo: $0.tempo)) },
                            instruction: quiz.session.currentItem?.score.beatUnit == 8 ? "The click counts eighths." : "Play the written rhythm.",
                            whatsNext: move.map { "\($0). Play any key to go on" }, startOrStop: quiz.startOrStop)
            } else if let attempt = quiz.lastAttempt {
                let hand = attempt.item.hand(ofMissed: attempt.item.marks(played: attempt.playedNotes.map(Int.init)))
                Text(attempt.isCorrect ? "Every note right" : (["You found every note, after \(attempt.slips)", hand].compactMap { $0 }.joined(separator: " ")))
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(attempt.isCorrect ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
                Text(move ?? " ").font(.title3).foregroundStyle(.secondary)
            } else if let item = quiz.session.currentItem {
                Text(quiz.hint ?? "\(item.score.key.majorTonic.description) major, at your own pace")
                    .font(.title3)
                    .foregroundStyle(quiz.hint == nil ? AnyShapeStyle(.tertiary) : AnyShapeStyle(.secondary))
            }
        }
    }

    /// Nil while it stays where it is.
    private var move: String? { (quiz.lastAttempt?.item).flatMap { stats.book.endlessMove($0.track.endless, from: $0.step) } }
}

// MARK: Shared by the skills

extension StatsBook {
    /// Where it goes after a step; nil while it stays there.
    fileprivate func endlessMove(_ track: EndlessTrack, from old: Int) -> String? {
        let step = level(track).step
        if step > old { return "On to step \(step): \(track.title(ofStep: step))" }
        return step < old ? "The next one is a little easier" : nil
    }
}

/// "Step 7: Triplets", and the furthest when that's another.
private struct EndlessTitle: ViewModifier {
    @Environment(SettingsStore.self) private var settings
    @Environment(StatsController.self) private var stats

    func body(content: Content) -> some View {
        let track = settings.value.endless.current, level = stats.book.level(track)
        content
            .navigationTitle("Endless")
            .navigationSubtitle("Step \(level.step): \(track.title(ofStep: level.step))" + (level.furthest > level.step ? " (furthest: \(level.furthest))" : ""))
    }
}

/// Easier or harder by hand.
private struct EndlessStepMenu: ToolbarContent {
    /// Something from the new step.
    let next: () -> Void
    @Environment(SettingsStore.self) private var settings
    @Environment(StatsController.self) private var stats

    var body: some ToolbarContent {
        ToolbarItem {
            Menu("Step", systemImage: "stairs") {
                let level = stats.book.level(settings.value.endless.current)
                Button("Easier", systemImage: "arrow.down") { move(-1) }.disabled(level.step == 1)
                Button("Harder", systemImage: "arrow.up") { move(1) }
                if level.furthest > level.step {
                    Button("Back to Step \(level.furthest), Your Furthest", systemImage: "arrow.up.to.line") { move(level.furthest - level.step) }
                }
            }
            .help("It follows how you play, but you can change it yourself")
        }
    }

    private func move(_ steps: Int) {
        stats.moveEndless(settings.value.endless.current, by: steps)
        next()
    }
}

/// How it works, at the very beginning, and later what a step brings.
private struct EndlessTop: View {
    let track: EndlessTrack
    let step: Int
    let news: [EndlessNews]
    @Environment(StatsController.self) private var stats

    var body: some View {
        if step == 1, stats.book.level(track).furthest == 1 {
            EndlessCard(title: title, text: text)
        } else if !news.isEmpty {
            EndlessNewsCard(news: news)
        }
    }

    private var title: String {
        switch track.skill {
        case .reading: "Music that keeps up with you"
        case .rhythm: "Rhythms that keep up with you"
        case .ear: "Your ear, a small step at a time"
        case .chords: "Chords, a small step at a time"
        }
    }

    private var text: String {
        switch track.skill {
        case .reading: "Every piece is new. When two in a row go well, the next step makes one thing harder; when it’s a struggle, it goes back one. The first pieces take bigger steps, to find your place."
        case .rhythm: "Every rhythm is new, and any key plays it. When two in a row go well, the next step makes one thing harder; when it’s a struggle, it goes back one. The first ones take bigger steps, to find your place."
        case .ear, .chords: "After every five, it moves: when four go well at the first try, the next step makes one thing harder; when most don’t, it goes back one. The first rounds take bigger steps, to find your place."
        }
    }
}

/// "2 of 5 in this round", as dots.
struct EndlessRound: View {
    let answers: [Double]

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<EndlessLevel.roundLength, id: \.self) { index in
                Image(systemName: index < answers.count ? "circle.fill" : "circle")
                    .foregroundStyle(index < answers.count ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
            }
        }
        .imageScale(.small)
        .font(.caption)
        .help("Five questions make a round. Then the step can move.")
        .accessibilityElement()
        .accessibilityLabel("\(answers.count) of \(EndlessLevel.roundLength) in this round")
    }
}

// MARK: Rhythm

private struct EndlessRhythmView: View {
    @Environment(EndlessRhythmController.self) private var rhythm
    @Environment(RhythmController.self) private var calibration
    @Environment(SettingsStore.self) private var settings
    @Environment(StatsController.self) private var stats
    @Environment(SoundController.self) private var sound
    @Environment(InputHub.self) private var input
    @State private var showsTempo = false
    @State private var showsCalibration = false

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                if let piece = rhythm.piece {
                    EndlessTop(track: .rhythm, step: piece.step, news: piece.news)
                    RhythmPieceView(pattern: piece.pattern, results: rhythm.session.run?.judge.results ?? [],
                                    labels: settings.value.rhythm.showsCounting ? .counting : .none)
                }
                status.frame(height: 90)
            }
            .padding(.top, 12)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            RhythmKeyboard()
                .frame(height: 130)
                .padding(12)
        }
        .modifier(EndlessTitle())
        .toolbar {
            ToolbarItem {
                Button(rhythm.session.isRunning ? "Stop" : "Start", systemImage: rhythm.session.isRunning ? "stop.fill" : "play.fill") { rhythm.startOrStop() }
                    .keyboardShortcut(.space, modifiers: [])
                    .help(rhythm.session.isRunning ? "Stop (Space)" : "Start the count-in (Space, or any key on the keyboard)")
            }
            EndlessStepMenu { rhythm.next() }
            ToolbarItem {
                Button("\(rhythm.bpm) BPM") { showsTempo = true }
                    .monospacedDigit()
                    .help("Tempo and click")
                    .popover(isPresented: $showsTempo, arrowEdge: .bottom) { tempo }
            }
            ToolbarItem {
                Button("Listen", systemImage: "speaker.wave.2") { rhythm.listen { [sound] in sound.play(60, length: $0) } }
                    .disabled(sound.isSilent || rhythm.session.isRunning)
                    .help("Hear how the rhythm goes")
            }
            if let fake = input.fake {
                ToolbarItem {
                    Menu("Debug", systemImage: "ladybug") {
                        Button("Play It Clean") { debugPlay(fake, clean: true) }.keyboardShortcut("1", modifiers: .command)
                        Button("Play It With Mistakes") { debugPlay(fake, clean: false) }.keyboardShortcut("2", modifiers: .command)
                    }
                    .help("Fake input (debug mode)")
                }
            }
            ToolbarItem {
                Button("Another Rhythm", systemImage: "forward") { rhythm.next() }
                    .keyboardShortcut(.return, modifiers: [])
                    .help("Another rhythm at the same step (Return)")
            }
        }
        .sheet(isPresented: $showsCalibration, onDismiss: { rhythm.activate() }) { CalibrationSheet() }
        .onAppear { rhythm.activate() }
        .onDisappear { rhythm.deactivate() }
        .onChange(of: settings.value) { rhythm.settingsChanged() }
    }

    private var tempo: some View {
        @Bindable var settings = settings
        @Bindable var rhythm = rhythm
        return Form {
            TempoRow(bpm: $rhythm.bpm)
            LabeledContent("Click volume") { Slider(value: $settings.value.metronome.volume, in: 0...1).labelsHidden() }
            LabeledContent("Sound delay") {
                Button("Calibrate…") {
                    showsTempo = false
                    calibrate()
                }
            }
            .help("If notes you play on time are marked late, as with Bluetooth headphones")
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 400)
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private var status: some View {
        switch rhythm.session.phase {
        case .waiting:
            if let problem = rhythm.session.metronome.problem {
                Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            } else {
                Text("Play any key, or press Space, to start the count-in").font(.title3).foregroundStyle(.secondary)
            }
        case .listening, .countIn, .playing: RhythmBeat(session: rhythm.session, size: 44)
        case .finished(let run):
            RhythmFeedback(run: run, calibrate: calibrate,
                           whatsNext: (rhythm.piece.flatMap { stats.book.endlessMove(.rhythm, from: $0.step) }).map { "\($0). Play any key to go on" })
        }
    }

    /// The keys belong to the calibration while it's up.
    private func calibrate() {
        rhythm.deactivate()
        calibration.startCalibration()
        showsCalibration = true
    }

    private func debugPlay(_ fake: FakeInputSource, clean: Bool) {
        guard let pattern = rhythm.piece?.pattern else { return }
        rhythm.start()
        Task {
            while rhythm.session.phase == .countIn { try? await Task.sleep(for: .milliseconds(5)) }
            guard let grid = rhythm.session.run?.grid else { return }
            for (index, beat) in pattern.heardOnsets.enumerated() where clean || !index.isMultiple(of: 2) {
                try? await Task.sleep(until: grid.time(ofBeat: beat), tolerance: .zero, clock: .continuous)
                guard rhythm.session.isRunning else { return }
                fake.tap(60)
            }
        }
    }
}

/// The rhythm: as large as it fits, or in lines that scroll along when it's long.
struct RhythmPieceView: View {
    let pattern: RhythmPattern
    var results: [RhythmJudge.Result] = []
    var labels: RhythmIllustration.Labels = .none

    /// The least height for a line that's still easy to read.
    private static let lineHeight: CGFloat = 78

    var body: some View {
        let lines = RhythmStaffView.lineCount(pattern)
        GeometryReader { geometry in
            if CGFloat(lines) * Self.lineHeight <= max(geometry.size.height, Self.lineHeight) {
                staff.frame(maxWidth: 860, maxHeight: 280 * max(1, CGFloat(lines) / 2)).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        staff
                            .frame(height: CGFloat(lines) * Self.lineHeight)
                            .overlay {
                                VStack(spacing: 0) { ForEach(0..<lines, id: \.self) { Color.clear.id($0) } }
                            }
                            .frame(maxWidth: 860)
                            .frame(maxWidth: .infinity)
                    }
                    .onChange(of: line, initial: true) { withAnimation { proxy.scrollTo(line, anchor: .center) } }
                }
            }
        }
    }

    private var staff: some View { RhythmStaffView(pattern: pattern, results: results, labels: labels) }

    /// Where the next note is; the top before and after.
    private var line: Int {
        guard let next = results.firstIndex(of: .pending), let place = pattern.placed.first(where: { $0.notes.contains(next) }) else { return 0 }
        return RhythmStaffView.line(ofBar: place.bar)
    }
}

// MARK: Ear and chords

/// Under the question: where to look, how it went and where it goes, and how far the round has come.
private struct EndlessQuestionRow: View {
    let track: EndlessTrack
    var title: String?
    var tint: Color = .primary
    let detail: String
    /// Only an instruction.
    var isFaint = false
    @Environment(StatsController.self) private var stats

    var body: some View {
        VStack(spacing: 6) {
            if let title { Text(title).font(.title2.weight(.semibold)).foregroundStyle(tint).lineLimit(1).minimumScaleFactor(0.6) }
            Text(detail).font(.title3).foregroundStyle(isFaint ? AnyShapeStyle(.tertiary) : AnyShapeStyle(.secondary))
            EndlessRound(answers: stats.book.level(track).answers)
        }
    }
}

/// The keys, with those that are given or found.
private struct EndlessKeyboard: View {
    let covering: ClosedRange<Int>
    let marks: [UInt8: Color]
    var noteNames: NoteNameLabels = .cOnly
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        let typing = input.musicalTyping
        PianoKeyboardView(range: PianoLayout.displayRange(covering: [covering] + (typing.isEnabled ? [typing.keyboard.playableRange] : []), minimumOctaves: 4),
                          heldNotes: input.heldNotes, marks: marks, keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
                          naming: settings.value.octaveNaming, noteNames: noteNames, input: input.onScreen)
            .frame(height: 130)
            .padding(12)
    }
}

private struct EndlessEarView: View {
    @Environment(EndlessEarController.self) private var quiz
    @Environment(SettingsStore.self) private var settings
    @Environment(StatsController.self) private var stats
    @Environment(SoundController.self) private var sound
    @Environment(InputHub.self) private var input

    var body: some View {
        VStack(spacing: 0) {
            Group {
                if sound.isSilent {
                    ContentUnavailableView {
                        Label("Sound Is Off", systemImage: "speaker.slash")
                    } description: {
                        Text("Playing by ear needs sound. Choose an output in Settings → Sound.")
                    } actions: {
                        SettingsLink { Text("Open Settings…") }
                    }
                } else if let item = quiz.session.currentItem {
                    VStack(spacing: 8) {
                        EndlessTop(track: .ear, step: item.step, news: item.news)
                        Spacer(minLength: 0)
                        Image(systemName: "ear")
                            .font(.system(size: 96, weight: .light))
                            .foregroundStyle(quiz.showsAnswer ? AnyShapeStyle(quiz.tint) : AnyShapeStyle(.secondary))
                            .accessibilityHidden(true)
                        feedback(item).frame(height: 96)
                        Spacer(minLength: 0)
                    }
                    .padding(.top, 12)
                    .padding(.horizontal, 24)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            EndlessKeyboard(covering: 48...84, marks: marks, noteNames: .none)
        }
        .modifier(EndlessTitle())
        .toolbar {
            EndlessStepMenu { quiz.skip() }
            if let fake = input.fake {
                ToolbarItem {
                    Menu("Debug", systemImage: "ladybug") {
                        Button("Answer Correctly") { debugAnswer(fake, correct: true) }.keyboardShortcut("1", modifiers: .command)
                        Button("Answer Wrong") { debugAnswer(fake, correct: false) }.keyboardShortcut("2", modifiers: .command)
                    }
                    .help("Fake input (debug mode)")
                }
            }
            ToolbarItem {
                Button("Replay", systemImage: "speaker.wave.2") { quiz.repeatCurrent() }
                    .keyboardShortcut(.space, modifiers: [])
                    .disabled((quiz.lastAttempt != nil && quiz.hint == nil) || sound.isSilent)
                    .help("Hear it again (Space)")
            }
            ToolbarItem {
                Button("Skip", systemImage: "forward") { quiz.skip() }
                    .keyboardShortcut(.return, modifiers: [])
                    .help("Skip to the next one (Return)")
            }
        }
        .onAppear { quiz.activate() }
        .onDisappear { quiz.deactivate() }
        .onChange(of: settings.value) { quiz.settingsChanged() }
    }

    /// Where the sound starts from, until the answer is out.
    private var marks: [UInt8: Color] {
        guard !quiz.showsAnswer, let given = quiz.session.currentItem?.givenNote.flatMap(UInt8.init(exactly:)) else { return quiz.marks }
        return [given: .accentColor].merging(quiz.marks) { _, answer in answer }
    }

    @ViewBuilder private func feedback(_ item: EarItem) -> some View {
        if quiz.showsAnswer, let attempt = quiz.lastAttempt {
            EndlessQuestionRow(track: .ear, title: item.sound.name(settings.value.octaveNaming).capitalizedFirst, tint: quiz.tint,
                               detail: quiz.hint ?? stats.book.endlessMove(.ear, from: item.step)
                                   ?? (attempt.isCorrect ? quiz.praise : quiz.search != nil ? "You found it" : "You found it, after \(attempt.slips)"))
        } else {
            EndlessQuestionRow(track: .ear, detail: quiz.hint ?? instruction(item), isFaint: quiz.hint == nil)
        }
    }

    private func instruction(_ item: EarItem) -> String {
        if let judge = quiz.session.judge, !item.sound.isTogether, item.sound.notes.count > 1, judge.progress > 0 {
            return "\(judge.progress) of \(item.sound.notes.count) found"
        }
        let home = item.givenNote == nil ? "C" : "The marked note"
        return switch item.sound.sound {
        case .note: "\(home), then the note. Play the note. Space to hear it again."
        case .interval: "Play both notes. The first one is marked. Space to hear it again."
        case .chord: "Play the whole chord, then let go. Its root is marked. Space to hear it again."
        case .melody: "\(home), then the melody. Play the melody. Space to hear it again."
        }
    }

    private func debugAnswer(_ fake: FakeInputSource, correct: Bool) {
        guard let item = quiz.session.currentItem?.sound else { return }
        var notes = item.notes
        if !correct { notes[notes.count - 1] += 1 }
        if item.isTogether {
            fake.chord(notes.map { UInt8(clamping: $0) })
        } else {
            for note in notes + (correct || notes.count == 1 ? [] : [item.notes.last!]) { fake.tap(UInt8(clamping: note)) }
        }
    }
}

private struct EndlessChordView: View {
    @Environment(EndlessChordController.self) private var quiz
    @Environment(SettingsStore.self) private var settings
    @Environment(StatsController.self) private var stats
    @Environment(InputHub.self) private var input

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                if let item = quiz.session.currentItem {
                    EndlessTop(track: .chords, step: item.step, news: item.news)
                    prompt(item).frame(maxHeight: .infinity)
                    feedback(item).frame(height: 96)
                }
            }
            .padding(.top, 12)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            // A whole row at once would say nothing.
            EndlessKeyboard(covering: 48...84, marks: quiz.lastAttempt?.item.isRow == true ? [:] : quiz.marks)
        }
        .modifier(EndlessTitle())
        .toolbar {
            EndlessStepMenu { quiz.skip() }
            if let fake = input.fake {
                ToolbarItem {
                    Menu("Debug", systemImage: "ladybug") {
                        Button("Answer Correctly") { debugAnswer(fake, correct: true) }.keyboardShortcut("1", modifiers: .command)
                        Button("Answer Wrong") { debugAnswer(fake, correct: false) }.keyboardShortcut("2", modifiers: .command)
                    }
                    .help("Fake input (debug mode)")
                }
            }
            ToolbarItem {
                Button("Skip", systemImage: "forward") { quiz.skip() }
                    .keyboardShortcut(.return, modifiers: [])
                    .help("Skip to the next one (Return)")
            }
        }
        .onAppear { quiz.activate() }
        .onDisappear { quiz.deactivate() }
        .onChange(of: settings.value) { quiz.settingsChanged() }
    }

    /// Which of a row is next, or nil when it's done.
    private func current(_ item: ChordRowItem) -> Int? { quiz.lastAttempt == nil ? quiz.session.judge?.progress ?? 0 : nil }

    @ViewBuilder private func prompt(_ item: ChordRowItem) -> some View {
        if item.isRow {
            ChordRow(item: item, colors: Array(repeating: .green, count: current(item) ?? item.chords.count), current: current(item))
        } else {
            ChordPrompt(item: item.chords[0], color: quiz.tint)
        }
    }

    @ViewBuilder private func feedback(_ item: ChordRowItem) -> some View {
        let move = stats.book.endlessMove(.chords, from: item.step)
        if item.isRow {
            if let attempt = quiz.lastAttempt {
                EndlessQuestionRow(track: .chords, title: attempt.isCorrect ? "That’s every chord!" : "You found every chord, after \(attempt.slips)", tint: quiz.tint,
                                   detail: move ?? quiz.praise)
            } else {
                EndlessQuestionRow(track: .chords, detail: quiz.hint ?? "One after the other, in any voicing, together or one note at a time", isFaint: quiz.hint == nil)
            }
        } else if quiz.showsAnswer, let attempt = quiz.lastAttempt {
            let chord = item.chords[0]
            EndlessQuestionRow(track: .chords, title: "\(chord.spokenName.capitalizedFirst): \(chord.pitches.map(\.pitchClassName).joined(separator: " "))", tint: quiz.tint,
                               detail: quiz.hint ?? move ?? (attempt.isCorrect ? quiz.praise : "You found it"))
        } else {
            EndlessQuestionRow(track: .chords, detail: quiz.hint ?? item.chords[0].instruction, isFaint: quiz.hint == nil)
        }
    }

    private func debugAnswer(_ fake: FakeInputSource, correct: Bool) {
        guard let item = quiz.session.currentItem else { return }
        for (index, chord) in item.chords.enumerated() {
            var notes = chord.pitches.compactMap(\.midiNote)
            if !correct, index == 0 {
                if item.isRow { fake.tap(notes[1] &+ 1) } else { notes[1] = notes[1] &+ 1 }
            }
            fake.chord(notes)
        }
    }
}

/// Chords in a row, four to a line. Scrolls along when there are very many.
struct ChordRow: View {
    let item: ChordRowItem
    var colors: [Color?] = []
    var current: Int?

    var body: some View {
        ViewThatFits(in: .vertical) {
            chart
            ScrollViewReader { proxy in
                ScrollView { chart }
                    .onChange(of: current) { if let current { withAnimation { proxy.scrollTo(current, anchor: .center) } } }
            }
        }
    }

    private var chart: some View { BackingChart(chords: item.chords.map(\.chord), colors: colors, current: current) }
}
