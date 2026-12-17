import MiddleCCore
import Observation
import SwiftUI

/// Runs the quiz: picks notes, feeds input into `QuizSession`, and schedules the next note.
///
/// Only consumes input while `isActive` (the Practice screen is visible), so playing in the Input Monitor
/// doesn't count as answers.
@MainActor
@Observable
final class QuizController {
    private(set) var session = QuizSession()

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private let sound: SoundController
    @ObservationIgnored private let selector = WeightedSelector()
    @ObservationIgnored private var advanceTask: Task<Void, Never>?
    @ObservationIgnored private var rng = SystemRandomNumberGenerator()
    @ObservationIgnored private var isActive = false

    init(settings: SettingsStore, stats: StatsController, sound: SoundController, input: InputHub) {
        self.settings = settings
        self.stats = stats
        self.sound = sound
        input.onNoteOn = { [weak self] event in self?.handle(event) }
    }

    var lastAttempt: QuizSession.Attempt? {
        if case .revealed(let attempt) = session.phase { attempt } else { nil }
    }

    func activate() {
        isActive = true
        // Coming back to Practice: show a fresh note rather than a stale reveal.
        if session.currentItem == nil || lastAttempt != nil { next() }
    }

    func deactivate() {
        isActive = false
        advanceTask?.cancel()
    }

    func skip() { next() }

    func resetSession() {
        session.reset()
        next()
    }

    /// When settings change, replace the current note if it's no longer in range.
    func settingsChanged() {
        guard isActive else { return }
        if let item = session.currentItem, !settings.value.candidates().contains(item) { next() }
    }

    private func handle(_ event: NoteEvent) {
        guard isActive,
              let attempt = session.handle(event, acceptAnyOctave: settings.value.acceptAnyOctave) else { return }
        stats.record(attempt)
        sound.playTargetIfNeeded(after: attempt)
        announce(attempt)
        let delay = attempt.isCorrect ? settings.value.delayAfterCorrect : settings.value.delayAfterWrong
        advanceTask?.cancel()
        advanceTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            self?.next()
        }
    }

    private func next() {
        advanceTask?.cancel()
        let candidates = settings.value.candidates()
        guard let item = selector.select(from: candidates, stats: stats.book,
                                         excluding: session.currentItem, using: &rng) else { return }
        session.present(item)
    }

    private func announce(_ attempt: QuizSession.Attempt) {
        let name = attempt.item.pitch.name(settings.value.octaveNaming)
        AccessibilityNotification.Announcement(attempt.isCorrect ? "Correct, \(name)" : "Wrong, it was \(name)").post()
    }
}

extension QuizSession.Attempt {
    /// How to name what was played: the target's own spelling when it was right (enharmonics included),
    /// otherwise the spelling that matches the target's accidental direction.
    func playedName(_ naming: OctaveNaming) -> String {
        if Int(played) == item.pitch.midiNumber { return item.pitch.name(naming) }
        let preference: SpelledPitch.SpellingPreference = item.pitch.accidental == .flat ? .flat : .sharp
        return SpelledPitch(midi: Int(played), preferring: preference).name(naming)
    }
}
