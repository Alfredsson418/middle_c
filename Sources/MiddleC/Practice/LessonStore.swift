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

/// Hands note-ons to the lesson on screen, if any. Registered with `InputHub` once; the player sets
/// `handler` while it's visible.
@MainActor
@Observable
final class LessonInput {
    @ObservationIgnored var handler: ((NoteEvent) -> Void)?
    /// Plays and judges the rhythms in lessons.
    let rhythm = RhythmSession()

    init(input: InputHub) {
        input.addEventHandler { [weak self] event in if event.isNoteOn { self?.handler?(event) } }
        input.addPauseHandler { [weak self] paused in
            if paused, let rhythm = self?.rhythm, rhythm.isRunning { rhythm.cancel() }
        }
    }
}
