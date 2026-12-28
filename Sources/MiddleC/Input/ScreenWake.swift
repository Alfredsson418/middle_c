import Foundation

/// Keeps the screen on while someone is playing. macOS doesn't count MIDI input as activity, so without this the
/// screen turns off in the middle of practice. It's let go a while after the last note, so a Mac left with the
/// app open still sleeps.
@MainActor
final class ScreenWake {
    /// Long enough to read a lesson step or think about a chord with the hands off the mouse.
    private static let holdTime = Duration.seconds(10 * 60)

    private var activity: (any NSObjectProtocol)?
    private var lastNote = ContinuousClock.now

    /// Called for every note, so it only does real work for the first one.
    func notePlayed() {
        lastNote = .now
        guard activity == nil else { return }
        activity = ProcessInfo.processInfo.beginActivity(
            options: [.idleDisplaySleepDisabled, .userInitiatedAllowingIdleSystemSleep], reason: "Practising")
        Task {
            while ContinuousClock.now < lastNote + Self.holdTime {
                try? await Task.sleep(until: lastNote + Self.holdTime, clock: .continuous)
            }
            if let activity { ProcessInfo.processInfo.endActivity(activity) }
            activity = nil
        }
    }
}
