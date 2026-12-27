import AppKit
import MiddleCCore
import Observation

/// Keeps the practice reminders right, wherever they're shown: sets the coming two weeks, and takes back today's once
/// you've practised. Runs when the app opens or comes to the front, at midnight, on the day's first answer, and when the
/// settings change.
@MainActor
@Observable
final class ReminderController {
    enum Problem: Equatable {
        /// macOS has asked, and you haven't answered yet.
        case notAnswered
        case notificationsBlocked
        case remindersBlocked
        /// Reminders isn't synced, so the other devices won't get them.
        case onlyOnThisMac
        case failed(String)
    }

    private(set) var problem: Problem?
    /// Set when a notification is clicked; the window then opens Today.
    var opensToday = false

    @ObservationIgnored private let mac = MacReminders()
    @ObservationIgnored private let apple = AppleReminders()
    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private var updating: Task<Void, Never>?
    @ObservationIgnored private var needsUpdate = false
    @ObservationIgnored private var hasAskedMac = false
    @ObservationIgnored private var hasAskedApple = false
    /// The day practice was last taken into account, so only a day's first answer leads to an update.
    @ObservationIgnored private var practisedDay: PracticeDay?

    init(settings: SettingsStore, stats: StatsController) {
        self.settings = settings
        self.stats = stats
        stats.addAnswerHandler { [weak self] _, _ in
            if self?.practisedDay != PracticeDay(.now, calendar: .current) { self?.update() }
        }
    }

    func willFinishLaunching() {
        mac.listen { [weak self] in self?.opensToday = true }
    }

    /// One update at a time; changes made meanwhile lead to another right after.
    func update() {
        // Made-up answers must not take back real reminders.
        guard !LaunchOptions.isDebug else { return }
        needsUpdate = true
        guard updating == nil else { return }
        updating = Task {
            while needsUpdate {
                needsUpdate = false
                await updateNow()
            }
            updating = nil
        }
    }

    private func updateNow() async {
        let daily = settings.value.daily, reminder = daily.reminder
        let calendar = Calendar.current, now = Date.now, today = PracticeDay(now, calendar: calendar)
        let practised = stats.book.history.activity(on: today) != nil
        practisedDay = practised ? today : nil
        var problem: Problem?
        do {
            if practised { await mac.clearShown() }
            if reminder.isOn, reminder.place == .thisMac {
                switch await mac.access() {
                case .allowed:
                    try await mac.set(reminder.dates(after: now, practisedToday: practised, calendar: calendar),
                                      minutes: daily.minutes, calendar: calendar)
                case .notAsked:
                    problem = .notAnswered
                    ask(\.hasAskedMac, mac.ask)
                case .blocked: problem = .notificationsBlocked
                }
            } else {
                await mac.clear()
            }
            // Turned off or moved to this Mac, there may still be some in Reminders to take away.
            if reminder.isOn && reminder.place == .allDevices || apple.hasList {
                switch apple.access {
                case .allowed:
                    if reminder.isOn, reminder.place == .allDevices {
                        let isSynced = try await apple.update(reminder, now: now, practisedToday: practised, calendar: calendar)
                        if !isSynced { problem = .onlyOnThisMac }
                    } else {
                        try await apple.clear(calendar: calendar)
                    }
                case .notAsked:
                    problem = .notAnswered
                    ask(\.hasAskedApple, apple.ask)
                case .blocked:
                    if reminder.isOn, reminder.place == .allDevices { problem = .remindersBlocked }
                }
            }
        } catch {
            problem = .failed(error.localizedDescription)
        }
        self.problem = problem
    }

    /// Asks without holding up other updates, and updates again once there's an answer. Once per launch: if macOS won't
    /// ask, trying again would go round in circles.
    private func ask(_ hasAsked: ReferenceWritableKeyPath<ReminderController, Bool>, _ question: @escaping @MainActor () async -> Void) {
        guard !self[keyPath: hasAsked] else { return }
        self[keyPath: hasAsked] = true
        Task {
            await question()
            update()
        }
    }
}
