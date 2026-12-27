import Foundation

/// When to be reminded to practise, and where.
public struct ReminderSettings: Codable, Sendable, Equatable {
    public enum Place: String, Codable, Sendable, CaseIterable {
        /// A notification from the app itself.
        case thisMac
        /// Through Apple's Reminders, which iCloud brings to the other devices.
        case allDevices

        public var title: String {
            switch self {
            case .thisMac: "This Mac"
            case .allDevices: "All My Devices"
            }
        }
    }

    public var isOn = false
    public var place: Place = .thisMac
    public var hour = 18
    public var minute = 0
    /// `Calendar` weekdays: 1 is Sunday.
    public var weekdays = Set(1...7)

    public init() {}

    private enum CodingKeys: String, CodingKey { case isOn, place, hour, minute, weekdays }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = ReminderSettings()
        isOn = (try? c.decodeIfPresent(Bool.self, forKey: .isOn)) ?? d.isOn
        place = (try? c.decodeIfPresent(Place.self, forKey: .place)) ?? d.place
        hour = ((try? c.decodeIfPresent(Int.self, forKey: .hour)) ?? d.hour).clamped(to: 0...23)
        minute = ((try? c.decodeIfPresent(Int.self, forKey: .minute)) ?? d.minute).clamped(to: 0...59)
        weekdays = ((try? c.decodeIfPresent(Set<Int>.self, forKey: .weekdays)) ?? d.weekdays).intersection(1...7)
    }

    /// Reminders are set this many days ahead, and topped up whenever the app is open.
    public static let daysAhead = 14

    /// The reminders to come, leaving out today once you've practised.
    public func dates(after now: Date, practisedToday: Bool, calendar: Calendar) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return (0..<Self.daysAhead).compactMap { ahead in
            guard !(ahead == 0 && practisedToday), let day = calendar.date(byAdding: .day, value: ahead, to: today),
                  let date = date(on: day, calendar: calendar), date > now else { return nil }
            return date
        }
    }

    /// The reminder on a day, or nil when there's none.
    func date(on day: Date, calendar: Calendar) -> Date? {
        guard isOn, weekdays.contains(calendar.component(.weekday, from: day)) else { return nil }
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day)
    }
}

/// What to change in the Reminders list so it holds what it should.
public struct ReminderChanges: Sendable, Equatable {
    /// One of our reminders, as found in the list.
    public struct Existing: Sendable, Equatable {
        public let id: String
        public let due: Date
        public let isCompleted: Bool

        public init(id: String, due: Date, isCompleted: Bool) {
            self.id = id
            self.due = due
            self.isCompleted = isCompleted
        }
    }

    public private(set) var complete: [String] = []
    public private(set) var remove: [String] = []
    public private(set) var add: [Date] = []

    public init(existing: [Existing], settings: ReminderSettings, now: Date, practisedToday: Bool, calendar: Calendar) {
        let wanted = settings.dates(after: now, practisedToday: practisedToday, calendar: calendar)
        var covered: Set<Date> = []
        let todays = settings.date(on: now, calendar: calendar)
        // Ticked-off ones first, so one still open for the same day goes.
        for reminder in existing.filter(\.isCompleted) + existing.filter({ !$0.isCompleted }) {
            let isToday = calendar.isDate(reminder.due, inSameDayAs: now)
            if reminder.isCompleted, isToday || reminder.due > now {
                // Ticked off, here or on another device: that day is dealt with.
                covered.insert(calendar.startOfDay(for: reminder.due))
            } else if !reminder.isCompleted, isToday, practisedToday {
                complete.append(reminder.id)
            } else if !reminder.isCompleted, !covered.contains(calendar.startOfDay(for: reminder.due)),
                      wanted.contains(reminder.due) || reminder.due == todays {
                // Still to come, or due earlier today and not done yet.
                covered.insert(calendar.startOfDay(for: reminder.due))
            } else {
                remove.append(reminder.id)
            }
        }
        add = wanted.filter { !covered.contains(calendar.startOfDay(for: $0)) }
    }
}
