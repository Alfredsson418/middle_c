import MiddleCCore
import Observation
import SwiftUI

/// Runs Keyboard Geography: shows a note name, takes the first key played as the answer, moves on.
///
/// Same shape as `QuizController`, with its own session and stats keys. Shares the General settings
/// (delays, octave naming) and the sound settings.
@MainActor
@Observable
final class GeographyController {
    private(set) var session = Quiz<GeographyItem>()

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
        input.addNoteOnHandler { [weak self] event in self?.handle(event) }
    }

    var lastAttempt: Quiz<GeographyItem>.Attempt? {
        if case .revealed(let attempt) = session.phase { attempt } else { nil }
    }

    private var geography: GeographySettings { settings.value.geography }

    func activate() {
        isActive = true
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

    func settingsChanged() {
        guard isActive else { return }
        if let item = session.currentItem, !geography.candidates().contains(item) { next() }
    }

    private func handle(_ event: NoteEvent) {
        guard isActive,
              let attempt = session.handle(event, acceptAnyOctave: geography.octaveMode == .any) else { return }
        stats.record(attempt)
        sound.playTargetIfNeeded(after: attempt)
        let name = attempt.item.prompt(settings.value.octaveNaming)
        AccessibilityNotification.Announcement(attempt.isCorrect ? "Correct, \(name)" : "Wrong, it was \(name)").post()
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
        guard let item = selector.select(from: geography.candidates(), stats: stats.book,
                                         excluding: session.currentItem, using: &rng) else { return }
        session.present(item)
    }
}

extension Quiz<GeographyItem>.Attempt {
    /// The key to mark as correct after an answer: with any octave allowed, the target's pitch class in the
    /// octave nearest the key played, so the green key appears next to where the hand is.
    var targetKey: UInt8? {
        let target = item.pitch.midiNumber
        guard !item.octaveMatters else { return item.pitch.midiNote }
        let played = Int(self.played)
        let offset = ((target - played) % 12 + 12) % 12
        let nearest = offset <= 6 ? played + offset : played + offset - 12
        return (0...127).contains(nearest) ? UInt8(nearest) : nil
    }
}
