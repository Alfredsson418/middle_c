import MiddleCCore
import SwiftUI

/// The daily session on its way: the current mode's own practice screen, with a bar on top that keeps the time.
struct DailySessionView: View {
    let session: DailySession
    @Environment(DailyController.self) private var daily

    var body: some View {
        Group {
            if let id = session.current?.lesson, let lesson = PathView.lesson(id) {
                LessonPlayerView(lesson: lesson, onDone: daily.finishLesson)
            } else if let stage = session.current?.stage.flatMap(LearningPath.stage), session.current?.isLesson == false {
                PathPracticeScreen(stage: stage)
            } else if let block = session.current, let practice = WarmUp.practice(block) {
                PathPracticeScreen(id: "warmUp:\(block.mode)", practice: practice)
            } else if let mode = session.current.flatMap({ PracticeMode.mode(id: $0.mode) }), session.current?.isLesson == false {
                mode.practice?()
            } else {
                // A mode this version doesn't have, from a newer one's session.
                ContentUnavailableView("This part isn’t available", systemImage: "questionmark.circle",
                                       description: Text("Go on to the next one."))
            }
        }
        .id(session.index)
        .safeAreaInset(edge: .top, spacing: 0) {
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                DailySessionBar(session: session, now: .now, onStop: daily.stop, onNext: daily.nextBlock)
            }
        }
        .onAppear { daily.appeared() }
        .onDisappear { daily.disappeared() }
    }
}

/// Which part this is, how much of it is left, and the way on. Nothing happens by itself when the time is up, so nobody
/// is cut off in the middle of a phrase.
struct DailySessionBar: View {
    let session: DailySession
    let now: ContinuousClock.Instant
    var onStop: () -> Void = {}
    var onNext: () -> Void = {}

    private var isWarmUp: Bool { session.blocks[0].items != nil }

    var body: some View {
        let remaining = session.remaining(at: now)
        // Lessons take the time they take.
        let isLesson = session.current?.isLesson == true
        let isTimeUp = remaining <= 0 && !isLesson
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Text("\(isWarmUp ? "Warm-Up, " : "")\(isWarmUp ? "part" : "Part") \(session.index + 1) of \(session.blocks.count)").font(.headline)
                if isLesson {
                    Text("A lesson, at your own pace").foregroundStyle(.secondary)
                } else if isTimeUp {
                    Label("Time’s up. Go on when you’re ready.", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .symbolRenderingMode(.multicolor)
                } else {
                    let total = Double(session.current?.minutes ?? 1) * 60
                    ProgressView(value: min(total, total - remaining), total: total)
                        .frame(maxWidth: 160)
                        .accessibilityHidden(true)
                    Text(Self.clock(remaining))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("\(Self.clock(remaining)) left")
                }
                Spacer(minLength: 12)
                if let next = session.next {
                    Text("Next: \(next.title)").foregroundStyle(.secondary)
                }
                Button("Stop", action: onStop)
                    .help(isWarmUp ? "Back to Today" : "Back to Today. You can continue this session later today.")
                nextButton(isTimeUp: isTimeUp)
            }
            .lineLimit(1)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            Divider()
        }
        .background(.bar)
        .onChange(of: isTimeUp) { _, isUp in
            if isUp { AccessibilityNotification.Announcement("Time’s up. Go on when you’re ready.").post() }
        }
    }

    /// Stands out once the time is up. Return is taken: the modes use it to skip.
    @ViewBuilder private func nextButton(isTimeUp: Bool) -> some View {
        let button = Button(session.next == nil ? "Finish" : "Next Part", action: onNext)
            .keyboardShortcut(.rightArrow, modifiers: .command)
            .help(session.next == nil ? "Finish the session (⌘→)" : "Go on to the next part (⌘→)")
        if isTimeUp { button.buttonStyle(.borderedProminent) } else { button }
    }

    /// "2:05", rounded up so it reaches 0:00 only at the end.
    static func clock(_ seconds: Double) -> String {
        Duration.seconds(seconds.rounded(.up)).formatted(.time(pattern: .minuteSecond))
    }
}

/// Today's session on the Today page: the plan with Start, one that was stopped with Continue, or how it went.
struct DailySessionCard: View {
    @Environment(DailyController.self) private var daily
    @Environment(SettingsStore.self) private var settings
    @Environment(\.openSettings) private var openSettings
    @AppStorage(SettingsView.tabKey) private var settingsTab = SettingsView.defaultTab

    var body: some View {
        @Bindable var settings = settings
        GroupBox {
            VStack(alignment: .leading, spacing: 12) {
                if let session = daily.session, !daily.wantsNewPlan {
                    Text(session.isFinished ? "Today’s Session Is Done" : "Today’s Session").font(.headline)
                    DailyBlockList(blocks: session.blocks, session: session)
                    HStack {
                        if !session.isFinished {
                            Button("Continue") { daily.resume() }.buttonStyle(.borderedProminent)
                        }
                        Button(session.isFinished ? "Practise More…" : "New Session…") { daily.planAnother() }
                    }
                } else {
                    HStack {
                        Text(daily.wantsNewPlan ? "Another Session" : "Today’s Session").font(.headline)
                        Spacer()
                        Picker("Length", selection: $settings.value.daily.minutes) {
                            ForEach(DailyPlanner.sessionMinutes, id: \.self) { Text("\($0) min").tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .fixedSize()
                    }
                    if daily.plan.isEmpty {
                        Text("No modes are included. Choose at least one.").foregroundStyle(.secondary)
                    } else {
                        DailyBlockList(blocks: daily.plan, session: nil)
                        Text(planNote)
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Button("Start") { daily.start() }
                            .buttonStyle(.borderedProminent)
                            .keyboardShortcut(.defaultAction)
                            .disabled(daily.plan.isEmpty)
                        Button("Choose Modes…") {
                            settingsTab = "daily"
                            openSettings()
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            if !daily.warmUpPlan.isEmpty {
                Divider().padding(.horizontal, 8)
                WarmUpRow().padding(8)
            }
        }
        .onAppear { daily.updatePlan() }
        .onChange(of: settings.value.daily) { daily.updatePlan() }
    }

    /// Where the plan comes from.
    private var planNote: String {
        guard let name = daily.plannedPath?.title else { return "Picked from what needs work and what you haven’t practised lately." }
        return "Starts with the next step in \(name), then goes back to what you’ve learned."
    }
}

/// For days when a session is too much.
private struct WarmUpRow: View {
    @Environment(DailyController.self) private var daily

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Only Two Minutes?").font(.headline)
                Text(detail).font(.callout).foregroundStyle(.secondary)
            }
            Spacer(minLength: 12)
            Button(daily.warmUp == nil ? "Warm Up" : "Once More") { daily.startWarmUp() }
                .help("Two minutes of what you know best. Today’s session stays as it is.")
        }
    }

    private var detail: String {
        guard let done = daily.warmUp else { return "Warm up with a few things you know well. Nothing new, nothing hard." }
        let answers = done.results.reduce(0) { $0 + $1.answers }
        return answers == 0 ? "Come back any time." : "You’re warmed up: \(answers) \(answers == 1 ? "answer" : "answers"). Stop here, or go on with a session."
    }
}

extension DailyBlock {
    /// "The Bass Clef", "Note Identification: Notes on the bass staff" or "Chord Identification".
    @MainActor var title: String {
        if let lesson { return PathView.lesson(lesson)?.title ?? PracticeMode.title(of: mode) }
        let title = PracticeMode.title(of: mode)
        return stage.flatMap(LearningPath.stage).map { "\(title): \($0.practice.title)" } ?? title
    }
}

/// The parts of a session, with how each went once it's begun.
struct DailyBlockList: View {
    let blocks: [DailyBlock]
    let session: DailySession?

    var body: some View {
        Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 12, verticalSpacing: 8) {
            ForEach(blocks.indices, id: \.self) { index in
                GridRow {
                    Image(systemName: symbol(index))
                        .foregroundStyle(isDone(index) ? AnyShapeStyle(.green) : AnyShapeStyle(.tint))
                        .accessibilityLabel(isDone(index) ? "Done" : "")
                        .gridColumnAlignment(.center)
                    Text(blocks[index].title)
                    Text(detail(index))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
        }
    }

    private func isPast(_ index: Int) -> Bool { session.map { index < $0.index } ?? false }
    private func isDone(_ index: Int) -> Bool { isPast(index) && session?.isDone(index) == true }

    private func symbol(_ index: Int) -> String {
        if isDone(index) { return "checkmark.circle.fill" }
        if blocks[index].isLesson { return "book" }
        return PracticeMode.mode(id: blocks[index].mode)?.symbol ?? "music.note"
    }

    /// "3 min" ahead, "18 of 20 correct, 3 min" behind.
    private func detail(_ index: Int) -> String {
        if blocks[index].isLesson { return isDone(index) ? "Lesson, done" : isPast(index) ? "Skipped" : "Lesson" }
        guard let session, index <= session.index, session.results[index].answers > 0 else {
            return isPast(index) ? "Skipped" : "\(blocks[index].minutes) min"
        }
        let result = session.results[index]
        // Rhythms are played clean or not.
        let word = ["rhythm", DrumSettings.groovesMode].contains(blocks[index].mode) ? "clean" : "correct"
        return "\(result.correct) of \(result.answers) \(word), \(PracticeTime.short(result.seconds))"
    }
}
