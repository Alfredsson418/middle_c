import Foundation
import MiddleCCore
import UserNotifications

/// Whether macOS lets the app remind you.
enum ReminderAccess { case notAsked, allowed, blocked }

/// Practice reminders as notifications on this Mac. macOS shows them even when the app is closed.
@MainActor
final class MacReminders {
    private static let prefix = "practice-"
    private let clicks = NotificationClicks()
    /// Asking for the center without a bundle (a bare binary) crashes.
    private var center: UNUserNotificationCenter? { Bundle.main.bundleIdentifier == nil ? nil : .current() }

    /// Must be called before the app has finished launching, or a click that launches it is lost.
    func listen(onClick: @escaping @MainActor () -> Void) {
        clicks.onClick = onClick
        center?.delegate = clicks
    }

    func access() async -> ReminderAccess {
        guard let center else { return .blocked }
        return switch await center.notificationSettings().authorizationStatus {
        case .notDetermined: .notAsked
        case .denied: .blocked
        default: .allowed
        }
    }

    /// Returns once you've answered, which can take long: the question is a banner that moves to Notification Center.
    func ask() async {
        _ = try? await center?.requestAuthorization(options: [.alert, .sound])
    }

    func set(_ dates: [Date], minutes: Int, calendar: Calendar) async throws {
        guard let center else { return }
        await clear()
        for date in dates {
            let content = UNMutableNotificationContent()
            content.title = "Time to practise"
            content.body = "Today’s session takes \(minutes) minutes."
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date), repeats: false)
            let id = Self.prefix + PracticeDay(date, calendar: calendar).id
            try await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
        }
    }

    /// Takes back what's still to come.
    func clear() async {
        guard let center else { return }
        let ids = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(Self.prefix) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    /// Takes back the ones already shown, once they've done their job.
    func clearShown() async {
        guard let center else { return }
        let ids = await center.deliveredNotifications().map(\.request.identifier).filter { $0.hasPrefix(Self.prefix) }
        center.removeDeliveredNotifications(withIdentifiers: ids)
    }
}

/// The system calls these on a thread of its own, so they aren't on the main actor.
@MainActor
private final class NotificationClicks: NSObject, UNUserNotificationCenterDelegate {
    var onClick: (@MainActor () -> Void)?

    private func clicked() { onClick?() }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        await clicked()
    }

    /// Also shown while the app is in front: you may be on another page.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
