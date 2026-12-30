import Foundation
import MiddleCCore
import Observation

/// Lesson progress, saved in UserDefaults as JSON (separate from practice settings and stats: lessons are
/// independent of practice).
@MainActor
@Observable
final class LessonStore {
    private(set) var progress: LessonProgress

    @ObservationIgnored private let defaults: UserDefaults
    private static let key = "lessonProgress"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        progress = defaults.data(forKey: Self.key)
            .flatMap { try? JSONDecoder().decode(LessonProgress.self, from: $0) } ?? LessonProgress()
    }

    func reached(step: Int, of lesson: Lesson) {
        progress.reached(step: step, of: lesson)
        save()
    }

    func complete(_ lesson: Lesson) {
        progress.complete(lesson)
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(progress) { defaults.set(data, forKey: Self.key) }
    }
}

/// Hands note-ons to the lesson on screen, if any. Registered with `InputHub` once; the player calls `begin` when it appears
/// and `end` when it's gone.
@MainActor
@Observable
final class LessonInput {
    @ObservationIgnored private var handler: ((NoteEvent) -> Void)?
    @ObservationIgnored private var onPedalUp: (() -> Void)?
    @ObservationIgnored private var pedalWasDown = false
    @ObservationIgnored private var owner: UUID?
    /// Plays and judges the rhythms in lessons.
    let rhythm = RhythmSession()
    /// Plays the drum beats in lessons.
    let groove = KeySession()

    func begin(_ owner: UUID, onFinish: @escaping (RhythmRun) -> Void, onPedalUp: @escaping () -> Void, handler: @escaping (NoteEvent) -> Void) {
        self.owner = owner
        self.handler = handler
        self.onPedalUp = onPedalUp
        rhythm.onFinish = onFinish
    }

    /// Does nothing once another lesson has begun: when one replaces another, the new one appears first.
    func end(_ owner: UUID) {
        guard owner == self.owner else { return }
        self.owner = nil
        handler = nil
        onPedalUp = nil
        rhythm.onFinish = nil
        rhythm.cancel()
        groove.cancel()
    }

    init(input: InputHub) {
        input.addEventHandler { [weak self] event in if event.isNoteOn { self?.handler?(event) } }
        input.addPedalHandler { [weak self] event in
            guard let self else { return }
            if !event.isDown, pedalWasDown { onPedalUp?() }
            pedalWasDown = event.isDown
        }
        input.addPauseHandler { [weak self] paused in
            if paused, let rhythm = self?.rhythm, rhythm.isRunning { rhythm.cancel() }
            if paused { self?.groove.cancel() }
        }
    }
}
