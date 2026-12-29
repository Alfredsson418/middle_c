import MiddleCCore
import SwiftUI

/// Reading without an end: every piece is made up, and the level follows how it goes.
struct EndlessView: View {
    @Environment(EndlessController.self) private var quiz
    @Environment(SettingsStore.self) private var settings
    @Environment(StatsController.self) private var stats
    @Environment(InputHub.self) private var input

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                if let item = quiz.session.currentItem {
                    if item.step == 1, stats.book.readingLevel(item.track).furthest == 1 {
                        EndlessCard(title: "Music that keeps up with you",
                                    text: "Every piece is new. When two in a row go well, the next step makes one thing harder; when it’s a struggle, it goes back one. The first pieces take bigger steps, to find your place.")
                    } else if !item.news.isEmpty {
                        ReadingNews(news: item.news)
                    }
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
        .navigationTitle("Endless")
        .navigationSubtitle(subtitle)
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
            ToolbarItem {
                Menu("Step", systemImage: "stairs") {
                    let level = stats.book.readingLevel(settings.value.endless.track)
                    Button("Easier", systemImage: "arrow.down") { move(-1) }.disabled(level.step == 1)
                    Button("Harder", systemImage: "arrow.up") { move(1) }
                    if level.furthest > level.step {
                        Button("Back to Step \(level.furthest), Your Furthest", systemImage: "arrow.up.to.line") { move(level.furthest - level.step) }
                    }
                }
                .help("It follows how you play, but you can change it yourself")
            }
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

    private var subtitle: String {
        let track = settings.value.endless.track, level = stats.book.readingLevel(track)
        return "Step \(level.step): \(ReadingStep(level.step, track: track).title)" + (level.furthest > level.step ? " (furthest: \(level.furthest))" : "")
    }

    private var tempo: Binding<TempoSettings> { settings.endlessTempo(stats: stats) }

    private func move(_ steps: Int) {
        stats.moveReading(settings.value.endless.track, by: steps)
        quiz.skip()
    }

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

extension ReadingStep {
    /// "Jumps of a 4th", or where it starts.
    var title: String { change?.title ?? ReadingChange.range(.fiveNotes).title }
}

extension SettingsStore {
    /// The step's own tempo, with what the player adds to it.
    fileprivate func endlessTempo(stats: StatsController) -> Binding<TempoSettings> {
        func step() -> ReadingStep { ReadingStep(stats.book.readingLevel(self.value.endless.track).step, track: self.value.endless.track) }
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
struct ReadingNews: View {
    let news: [ReadingChange]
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

    private func lesson(_ change: ReadingChange) -> Lesson? {
        change.lesson.flatMap(PathView.lesson).flatMap { $0.cheatSheet == nil ? nil : $0 }
    }
}

private struct EndlessCard<Buttons: View>: View {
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
    private var move: String? {
        guard let item = quiz.lastAttempt?.item else { return nil }
        let step = stats.book.readingLevel(item.track).step
        if step > item.step { return "On to step \(step): \(ReadingStep(step, track: item.track).title)" }
        return step < item.step ? "The next one is a little easier" : nil
    }
}
