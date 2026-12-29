import MiddleCCore
import Observation
import SwiftUI

/// Runs the quiz: picks notes, feeds input into `QuizSession`, and schedules the next note.
///
/// Only consumes input while `isActive` (the Practice screen is visible), so playing elsewhere
/// doesn't count as answers.
@MainActor
@Observable
final class QuizController {
    private(set) var session = QuizSession()
    /// Looking for a note that was missed; nil in a sprint, which can't wait.
    private(set) var search: NoteSearch?
    private var comebacks = Comebacks<PracticeItem>()
    /// The running sprint, from its countdown until it ends or is stopped.
    private(set) var sprint: Sprint?
    /// A finished sprint, shown until dismissed. Input is ignored meanwhile.
    private(set) var sprintOutcome: SprintOutcome?

    struct SprintOutcome: Equatable {
        let result: SprintResult
        let previousBest: SprintResult?
        var isNewBest: Bool { result.beats(previousBest) }
    }

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private let sound: SoundController
    @ObservationIgnored private let selector = WeightedSelector()
    @ObservationIgnored private var advanceTask: Task<Void, Never>?
    @ObservationIgnored private var sprintTask: Task<Void, Never>?
    @ObservationIgnored private var rng = SystemRandomNumberGenerator()
    @ObservationIgnored private var isActive = false

    init(settings: SettingsStore, stats: StatsController, sound: SoundController, input: InputHub) {
        self.settings = settings
        self.stats = stats
        self.sound = sound
        input.addEventHandler { [weak self] event in self?.handle(event) }
        input.addPauseHandler { [weak self] in self?.pauseChanged($0) }
    }

    /// What can be asked now. A sprint is always over every note, so that its best can be compared.
    private var asked: [PracticeItem] { sprint == nil ? settings.value.asked(stats: stats.book) : settings.value.candidates() }

    var lastAttempt: QuizSession.Attempt? {
        if case .revealed(let attempt) = session.phase { attempt } else { nil }
    }

    func activate() {
        isActive = true
        // Coming back to Practice: show a fresh note rather than a stale reveal.
        if sprintOutcome == nil, session.currentItem == nil || lastAttempt != nil { next() }
        // They may have changed while it was off screen.
        settingsChanged()
    }

    func deactivate() {
        isActive = false
        advanceTask?.cancel()
        stopSprint()
    }

    /// The note on screen was missed earlier.
    var isBack: Bool { session.currentItem.map(comebacks.isBack) ?? false }

    func skip() { next() }

    /// A sprint can't wait, so it stops; otherwise the note's timer starts over when practice goes on.
    private func pauseChanged(_ paused: Bool) {
        guard isActive else { return }
        if paused {
            stopSprint()
        } else if case .awaiting(let item, _) = session.phase {
            session.present(item)
        }
    }

    func resetSession() {
        session.reset()
        comebacks = Comebacks()
        next()
    }

    /// When settings change, replace the current note if it's no longer in range. A running sprint stops:
    /// its best is kept per configuration, so it can't switch halfway.
    func settingsChanged() {
        guard isActive else { return }
        if let sprint, sprint.key != settings.value.sprintKey { stopSprint() }
        if let item = session.currentItem, !asked.contains(item) { next() }
    }

    // MARK: Sprint

    /// Countdown, then the sprint's first note; the end is scheduled on the same clock.
    func startSprint() {
        stopSprint()
        sprintOutcome = nil
        search = nil
        advanceTask?.cancel()
        let sprint = Sprint(key: settings.value.sprintKey, startsAt: .now + Sprint.countdown)
        self.sprint = sprint
        session.clear()
        sprintTask = Task { [weak self] in
            try? await Task.sleep(until: sprint.startsAt, clock: .continuous)
            guard !Task.isCancelled else { return }
            self?.next()
            try? await Task.sleep(until: sprint.endsAt, clock: .continuous)
            guard !Task.isCancelled else { return }
            self?.finishSprint()
        }
    }

    /// Stops without recording a result.
    func stopSprint() {
        sprintTask?.cancel()
        sprintTask = nil
        guard sprint != nil else { return }
        sprint = nil
        if isActive, session.currentItem == nil { next() }
    }

    func dismissSprintOutcome() {
        sprintOutcome = nil
        if isActive { next() }
    }

    private func finishSprint() {
        guard let sprint else { return }
        self.sprint = nil
        sprintTask = nil
        advanceTask?.cancel()
        session.clear()
        let result = sprint.result(at: .now)
        let previous = stats.recordSprint(result, key: sprint.key)
        sprintOutcome = SprintOutcome(result: result, previousBest: previous)
        AccessibilityNotification.Announcement("Time's up: \(result.correct) correct").post()
    }

    /// The best sprint for the current settings.
    var sprintBest: SprintResult? { stats.book.sprintBests[settings.value.sprintKey] }

    // MARK: Answers

    private func handle(_ event: NoteEvent) {
        if isActive, search != nil { return keepLooking(event) }
        guard isActive, sprintOutcome == nil,
              let attempt = session.handle(event, acceptAnyOctave: settings.value.acceptAnyOctave) else { return }
        stats.record(attempt)
        if sprint == nil { comebacks.record(attempt.item, isCorrect: attempt.isCorrect) }
        sound.playTargetIfNeeded(after: attempt)
        if sprint != nil {
            sprint?.record(attempt)
            announce(attempt)
            advance(after: attempt.isCorrect ? Sprint.delayAfterCorrect : Sprint.delayAfterWrong)
        } else if attempt.isCorrect {
            announce(attempt)
            advance(after: .seconds(settings.value.delayAfterCorrect))
        } else {
            advanceTask?.cancel()
            search = NoteSearch(after: attempt)
            announceSearch()
        }
    }

    /// The miss is recorded already: from here on it's only about finding the note.
    private func keepLooking(_ event: NoteEvent) {
        guard search?.handle(event, acceptAnyOctave: settings.value.acceptAnyOctave) == true else { return }
        announceSearch()
        if search?.isFound == true { advance(after: .seconds(settings.value.delayAfterCorrect)) }
    }

    private func advance(after delay: Duration) {
        advanceTask?.cancel()
        advanceTask = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            self?.next()
        }
    }

    private func next() {
        advanceTask?.cancel()
        search = nil
        // During the countdown the staff stays empty.
        if let sprint, !sprint.hasStarted(at: .now) { return }
        let candidates = asked
        // Not in a sprint: a missed note would drag the score down twice.
        let back = sprint == nil ? comebacks.next(after: session.currentItem, where: candidates.contains) : nil
        guard let item = back ?? selector.select(from: candidates, stats: stats.book,
                                         excluding: session.currentItem, using: &rng) else { return }
        session.present(item)
    }

    private func announceSearch() {
        guard let search else { return }
        let value = settings.value
        AccessibilityNotification.Announcement(search.isFound ? "Found it, \(search.item.pitch.name(value.octaveNaming))"
                                               : search.hint(acceptAnyOctave: value.acceptAnyOctave, naming: value.octaveNaming)).post()
    }

    private func announce(_ attempt: QuizSession.Attempt) {
        let name = attempt.item.pitch.name(settings.value.octaveNaming)
        AccessibilityNotification.Announcement(attempt.isCorrect ? "Correct, \(name)" : "Wrong, it was \(name)").post()
    }
}

extension Quiz.Attempt {
    /// How to name what was played: the target's own spelling when it was right (enharmonics included),
    /// otherwise the spelling that matches the target's accidental direction.
    func playedName(_ naming: OctaveNaming) -> String {
        if Int(played) == item.pitch.midiNumber { return item.pitch.name(naming) }
        let preference: SpelledPitch.SpellingPreference = item.pitch.accidental == .flat ? .flat : .sharp
        return SpelledPitch(midi: Int(played), preferring: preference).name(naming)
    }
}
