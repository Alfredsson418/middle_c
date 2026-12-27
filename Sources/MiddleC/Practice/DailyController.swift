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
    /// Set to plan another session although today's is done or half done.
    private(set) var wantsNewPlan = false

    /// What the plan was made for; a new one is only made when this changes, so it doesn't reshuffle by itself.
    private struct PlanKey: Equatable {
        let day: PracticeDay
        let minutes: Int
        let modes: [String]
    }
    @ObservationIgnored private var planKey: PlanKey?
    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController

    @ObservationIgnored private let input: InputHub
    @ObservationIgnored private var isOnScreen = false

    init(settings: SettingsStore, stats: StatsController, input: InputHub) {
        self.settings = settings
        self.stats = stats
        self.input = input
        input.addPauseHandler { [weak self] _ in self?.updateClock() }
        stats.addAnswerHandler { [weak self] mode, isCorrect in
            self?.change { $0.record(mode: mode, isCorrect: isCorrect, at: .now) }
        }
    }

    /// The session being run, or today's. One left over from yesterday doesn't count, unless it's still going at midnight.
    var session: DailySession? {
        guard let session = stats.book.dailySession else { return nil }
        return isRunning || session.day == PracticeDay(.now, calendar: .current).id ? session : nil
    }

    /// Makes a new plan if the day or the settings changed.
    func updatePlan() {
        let daily = settings.value.daily
        let key = PlanKey(day: PracticeDay(.now, calendar: .current), minutes: daily.minutes,
                          modes: PracticeMode.all.map(\.id).filter(daily.includes))
        guard key != planKey else { return }
        if let planKey, planKey.day != key.day { wantsNewPlan = false }
        planKey = key
        var rng = SystemRandomNumberGenerator()
        plan = DailyPlanner().plan(minutes: key.minutes, modes: key.modes, book: stats.book, today: .now, calendar: .current,
                                   using: &rng)
    }

    /// Starts what's planned.
    func start() {
        updatePlan()
        guard let session = DailySession(blocks: plan, day: PracticeDay(.now, calendar: .current)) else { return }
        stats.setDailySession(session)
        wantsNewPlan = false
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
    }

    func nextBlock() {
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
        guard isRunning, var session = stats.book.dailySession else { return }
        body(&session)
        stats.setDailySession(session)
    }
}
