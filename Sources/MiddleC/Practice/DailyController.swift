import Foundation
import MiddleCCore
import Observation

/// Runs the daily session: keeps the plan until it's started, follows the answers given while the session is on screen,
/// and moves on between blocks. The modes' own controllers do the asking and know nothing about it.
@MainActor
@Observable
final class DailyController {
    /// The Today page shows the running session instead of the overview.
    private(set) var isRunning = false
    /// What Start would begin.
    private(set) var plan: [DailyBlock] = []
    /// The learning path the plan follows, if any.
    private(set) var plannedPath: LearningPath?
    /// Set to plan another session although today's is done or half done.
    private(set) var wantsNewPlan = false

    /// A two-minute warm-up, running or done. Never saved: it's over in two minutes, and today's session waits beside it.
    private(set) var warmUp: DailySession?
    /// What a warm-up would be; empty until enough is known.
    private(set) var warmUpPlan: [DailyBlock] = []
    private var isWarmingUp: Bool { warmUp?.isFinished == false }

    /// What the plan was made for; a new one is only made when this changes, so it doesn't reshuffle by itself.
    private struct PlanKey: Equatable {
        let day: PracticeDay
        let instrument: Instrument
        let minutes: Int
        let modes: [String]
        let step: PathStep?
    }
    @ObservationIgnored private var planKey: PlanKey?
    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private let path: PathController
    @ObservationIgnored private let lessons: LessonStore
    @ObservationIgnored private let input: InputHub
    @ObservationIgnored private var isOnScreen = false

    init(settings: SettingsStore, stats: StatsController, path: PathController, lessons: LessonStore, input: InputHub) {
        self.settings = settings
        self.stats = stats
        self.path = path
        self.lessons = lessons
        self.input = input
        input.addPauseHandler { [weak self] _ in self?.updateClock() }
        stats.addAnswerHandler { [weak self] mode, isCorrect in
            self?.change { $0.record(mode: mode, isCorrect: isCorrect, at: .now) }
        }
    }

    private var instrument: Instrument { settings.value.instrument }

    /// The session being run, or today's. One left over from yesterday doesn't count, unless it's still going at midnight.
    var session: DailySession? {
        if isWarmingUp { return warmUp }
        guard let session = stats.book[sessionOn: instrument] else { return nil }
        return isRunning || session.day == PracticeDay(.now, calendar: .current).id ? session : nil
    }

    /// The path's next step, if sessions should start with it.
    private var pathStep: PathStep? {
        // The paths are for the piano.
        guard instrument == .piano, settings.value.daily.followsPath, path.progress.isStarted else { return nil }
        return path.progress.next(in: path.chosen.stages, lessons: lessons.progress.completed)
    }

    /// What a session can have in it. Loud and Soft takes a keyboard that senses touch.
    private var modes: [String] {
        PracticeMode.modes(of: instrument).map(\.id).filter { settings.value.daily.includes($0) && ($0 != DynamicsItem.mode || !input.midi.devices.isEmpty) }
    }

    /// Makes a new plan if the day, the settings or the path's next step changed.
    func updatePlan() {
        path.update()
        if let warmUp, warmUp.day != PracticeDay(.now, calendar: .current).id, !isRunning { self.warmUp = nil }
        if !isRunning, warmUpPlan.isEmpty { planWarmUp() }
        let daily = settings.value.daily
        let key = PlanKey(day: PracticeDay(.now, calendar: .current), instrument: instrument, minutes: daily.minutes,
                          modes: modes, step: pathStep)
        guard key != planKey else { return }
        if let planKey, planKey.day != key.day || planKey.instrument != key.instrument { wantsNewPlan = false }
        planKey = key
        var rng = SystemRandomNumberGenerator()
        plannedPath = nil
        if let step = key.step {
            let chosen = path.chosen
            let stages = (chosen.id == LearningPath.firstSteps.id ? [] : LearningPath.firstSteps.stages) + chosen.stages
            plan = DailyPlanner().plan(minutes: key.minutes, modes: key.modes, following: step, stages: stages,
                                       progress: path.progress, book: stats.book, today: .now, calendar: .current, using: &rng)
            // Not when the player has left out the mode the path has come to.
            if plan.first?.stage == step.stage { plannedPath = chosen }
        } else {
            plan = DailyPlanner().plan(minutes: key.minutes, modes: key.modes, book: stats.book, today: .now, calendar: .current,
                                       using: &rng)
        }
    }

    /// Starts what's planned.
    func start() {
        updatePlan()
        guard let session = DailySession(blocks: plan, day: PracticeDay(.now, calendar: .current)) else { return }
        stats.setDailySession(session, on: instrument)
        wantsNewPlan = false
        isRunning = true
    }

    private func planWarmUp() {
        var rng = SystemRandomNumberGenerator()
        warmUpPlan = WarmUp.plan(modes: modes, book: stats.book, using: &rng)
    }

    func startWarmUp() {
        planWarmUp()
        guard let session = DailySession(blocks: warmUpPlan, day: PracticeDay(.now, calendar: .current)) else { return }
        warmUp = session
        isRunning = true
    }

    /// Goes on with a session that was stopped.
    func resume() {
        guard let session, !session.isFinished else { return }
        isRunning = true
    }

    /// Back to the overview; the session can be continued today.
    func stop() {
        disappeared()
        isRunning = false
        // Two minutes aren't worth continuing.
        if isWarmingUp { warmUp = nil }
    }

    /// To another instrument. A session that's running stops, and can be continued when you're back.
    func change(to instrument: Instrument) {
        guard instrument != self.instrument else { return }
        stop()
        settings.value.instrument = instrument
        warmUp = nil
        warmUpPlan = []
        updatePlan()
    }

    /// The lesson on screen was read to the end.
    func finishLesson() {
        change { $0.finishLesson() }
        nextBlock()
    }

    func nextBlock() {
        if isWarmingUp {
            warmUp?.advance(at: .now)
            if !isWarmingUp { isRunning = false }
            return
        }
        change { $0.advance(at: .now) }
        if session?.isFinished ?? true {
            isRunning = false
            // The next session should take this one into account.
            planKey = nil
        }
    }

    func planAnother() {
        planKey = nil
        updatePlan()
        wantsNewPlan = true
    }

    /// The clock runs only while the session is on screen.
    func appeared() {
        isOnScreen = true
        updateClock()
    }

    func disappeared() {
        isOnScreen = false
        updateClock()
    }

    private func updateClock() {
        let runs = isOnScreen && !input.isPracticePaused
        change { if runs { $0.resume(at: .now) } else { $0.pause(at: .now) } }
    }

    private func change(_ body: (inout DailySession) -> Void) {
        if isRunning, isWarmingUp { return body(&warmUp!) }
        guard isRunning, var session = stats.book[sessionOn: instrument] else { return }
        body(&session)
        stats.setDailySession(session, on: instrument)
    }
}
