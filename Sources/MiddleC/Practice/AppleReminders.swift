import EventKit
import MiddleCCore

/// Practice reminders in a "Middle C" list in Apple's Reminders, which iCloud brings to iPhone, iPad and Watch.
///
/// macOS only offers access to all reminders. This only ever touches ones with our title in our own list.
@MainActor
final class AppleReminders {
    enum Failure: LocalizedError {
        case noAccount
        var errorDescription: String? { "Reminders has no account to add a list to" }
    }

    static let listTitle = "Middle C"
    nonisolated static let title = "Practise piano"
    private static let listKey = "remindersListID"

    private var store = EKEventStore()
    private let defaults = UserDefaults.standard

    /// After an update it's `notAsked` again: to macOS, each ad hoc signed build is a new app.
    var access: ReminderAccess {
        switch EKEventStore.authorizationStatus(for: .reminder) {
        case .fullAccess: .allowed
        case .notDetermined: .notAsked
        default: .blocked
        }
    }

    /// Returns once you've answered.
    func ask() async {
        await Self.requestAccess()
        // One made before access was given doesn't see the lists.
        store = EKEventStore()
    }

    private nonisolated static func requestAccess() async {
        _ = try? await EKEventStore().requestFullAccessToReminders()
    }

    /// Whether there may be reminders of ours to clean up.
    var hasList: Bool { defaults.string(forKey: Self.listKey) != nil }

    /// Makes the list hold the coming reminders, with today's ticked off if you've practised. Returns false if the list
    /// is only kept on this Mac.
    func update(_ settings: ReminderSettings, now: Date, practisedToday: Bool, calendar: Calendar) async throws -> Bool {
        let list = try existingList() ?? makeList()
        let changes = ReminderChanges(existing: await reminders(in: list, calendar: calendar), settings: settings, now: now,
                                      practisedToday: practisedToday, calendar: calendar)
        for id in changes.complete {
            guard let reminder = store.calendarItem(withIdentifier: id) as? EKReminder else { continue }
            reminder.isCompleted = true
            try store.save(reminder, commit: false)
        }
        try remove(changes.remove)
        for date in changes.add {
            let reminder = EKReminder(eventStore: store)
            reminder.title = Self.title
            reminder.calendar = list
            // No time zone, so it's that time wherever you are.
            reminder.dueDateComponents = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            reminder.addAlarm(EKAlarm(absoluteDate: date))
            try store.save(reminder, commit: false)
        }
        try store.commit()
        return list.source?.sourceType != .local
    }

    /// With access: removes our reminders, and the list unless you've put something of your own in it.
    func clear(calendar: Calendar) async throws {
        if let list = existingList() {
            try remove(await reminders(in: list, calendar: calendar).map(\.id))
            try store.commit()
            if await count(in: list) == 0 { try store.removeCalendar(list, commit: true) }
        }
        defaults.removeObject(forKey: Self.listKey)
    }

    private func remove(_ ids: [String]) throws {
        for id in ids {
            guard let reminder = store.calendarItem(withIdentifier: id) as? EKReminder else { continue }
            try store.remove(reminder, commit: false)
        }
    }

    /// By id, or by name: syncing can give a list a new id.
    private func existingList() -> EKCalendar? {
        let lists = store.calendars(for: .reminder)
        let id = defaults.string(forKey: Self.listKey)
        let list = lists.first { $0.calendarIdentifier == id }
            ?? lists.first { $0.title == Self.listTitle && $0.allowsContentModifications }
        if let list { defaults.set(list.calendarIdentifier, forKey: Self.listKey) }
        return list
    }

    private func makeList() throws -> EKCalendar {
        guard let source = store.defaultCalendarForNewReminders()?.source else { throw Failure.noAccount }
        let list = EKCalendar(for: .reminder, eventStore: store)
        list.title = Self.listTitle
        list.source = source
        try store.saveCalendar(list, commit: true)
        defaults.set(list.calendarIdentifier, forKey: Self.listKey)
        return list
    }

    private func reminders(in list: EKCalendar, calendar: Calendar) async -> [ReminderChanges.Existing] {
        await fetch(list) { reminder in
            guard reminder.title == Self.title, let due = reminder.dueDateComponents.flatMap(calendar.date(from:)) else { return nil }
            return ReminderChanges.Existing(id: reminder.calendarItemIdentifier, due: due, isCompleted: reminder.isCompleted)
        }
    }

    private func count(in list: EKCalendar) async -> Int {
        await fetch(list) { _ in 0 }.count
    }

    /// EventKit answers on its own thread, and its reminders can't leave it, so what's needed is read there.
    private func fetch<T: Sendable>(_ list: EKCalendar, _ read: @escaping @Sendable (EKReminder) -> T?) async -> [T] {
        await withCheckedContinuation { continuation in
            let answer: @Sendable ([EKReminder]?) -> Void = { continuation.resume(returning: ($0 ?? []).compactMap(read)) }
            store.fetchReminders(matching: store.predicateForReminders(in: [list]), completion: answer)
        }
    }
}
