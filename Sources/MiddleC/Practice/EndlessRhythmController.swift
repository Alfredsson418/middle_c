import MiddleCCore
import Observation
import SwiftUI

/// Rhythms without an end. Like Rhythm Reading's practice, with the level choosing what comes next. The same rhythm comes again
/// until it's clean, unless the level has moved. Only consumes input while its screen is visible.
@MainActor
@Observable
final class EndlessRhythmController {
    private(set) var piece: RhythmPiece?
    let session = RhythmSession()

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private var isActive = false

    init(settings: SettingsStore, stats: StatsController, input: InputHub) {
        self.settings = settings
        self.stats = stats
        input.addEventHandler { [weak self] event in self?.handle(event) }
        input.addPauseHandler { [weak self] paused in if paused { self?.stop() } }
        session.onFinish = { [weak self] in self?.finished($0) }
    }

    var bpm: Int {
        get { settings.value.endless.bpm(step) }
        set { settings.value.endless.setBPM(newValue, at: step) }
    }

    private var step: RhythmStep { RhythmStep(stats.book.level(.rhythm).step) }

    /// The level has moved on, or back, since this one.
    private var isBehind: Bool { piece.map { $0.step != stats.book.level(.rhythm).step } ?? true }

    func activate() {
        isActive = true
        if isBehind { next() }
        settingsChanged()
    }

    func deactivate() {
        isActive = false
        stop()
    }

    private func stop() { if session.isRunning { session.cancel() } }

    func next() {
        session.cancel()
        var rng = SystemRandomNumberGenerator()
        piece = settings.value.nextRhythm(stats: stats.book, excluding: piece, using: &rng)
    }

    func start() {
        guard isActive, !session.isRunning else { return }
        if isBehind { next() }
        guard let piece else { return }
        session.start(settings.value.rhythmTake(piece.pattern, bpm: bpm, tolerance: settings.value.rhythm.strictness.tolerance))
    }

    func listen(note: @escaping @MainActor (Duration) -> Void) {
        guard isActive, !session.isRunning, let piece else { return }
        session.listen(settings.value.rhythmTake(piece.pattern, bpm: bpm, tolerance: .zero), note: note)
    }

    func startOrStop() { session.isRunning ? session.cancel() : start() }

    func settingsChanged() {
        guard isActive else { return }
        if session.isRunning, session.metronome.settings.bpm != bpm { session.cancel() }
        session.setClickVolume(settings.value.metronome.volume)
    }

    private func handle(_ event: NoteEvent) {
        guard isActive, session.handle(event) else { return }
        // After a clean one, a look at the next before it starts.
        if session.run?.isClean == true || isBehind { next() } else { start() }
    }

    private func finished(_ run: RhythmRun) {
        // Nobody played: don't count it.
        guard let piece, run.averageDistance != nil else { return }
        stats.record(run, mode: EndlessSettings.mode)
        stats.recordEndless(.rhythm, step: piece.step, share: run.share)
        AccessibilityNotification.Announcement(RhythmFeedback.text(for: run)).post()
    }
}
