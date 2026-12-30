import MiddleCCore
import Observation
import SwiftUI

/// Two Against Three: a rhythm for each hand at once, with the click. The same one stays until it's clean, or the player moves on.
@MainActor
@Observable
final class CrossRhythmController {
    private(set) var item: CrossRhythmItem?
    private(set) var playedCount = 0
    private(set) var cleanCount = 0
    let session = BeatSession<CrossRun>()

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private let sound: SoundController
    @ObservationIgnored private var isActive = false

    init(settings: SettingsStore, stats: StatsController, sound: SoundController, input: InputHub) {
        self.settings = settings
        self.stats = stats
        self.sound = sound
        input.addEventHandler { [weak self] in self?.handle($0) }
        input.addPauseHandler { [weak self] paused in if paused { self?.stop() } }
        session.onFinish = { [weak self] in self?.finished($0) }
    }

    private var own: CrossRhythmSettings { settings.value.crossRhythm }

    func activate() {
        isActive = true
        if item == nil { next() }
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
        item = own.next(stats: stats.book, excluding: item, using: &rng) ?? item
    }

    func startOrStop() { session.isRunning ? session.cancel() : start() }

    func start() {
        guard isActive, !session.isRunning, let take else { return }
        session.start(take)
    }

    func listen() {
        guard isActive, !session.isRunning, let item, let take else { return }
        let sound = sound
        var moments = item.moments[...]
        session.listen(take) { length in moments.popFirst()?.keys.forEach { sound.play(UInt8($0), length: length) } }
    }

    func resetSession() {
        playedCount = 0
        cleanCount = 0
        next()
    }

    func settingsChanged() {
        guard isActive else { return }
        if session.isRunning, session.metronome.settings.bpm != own.bpm { session.cancel() }
        session.setClickVolume(settings.value.metronome.volume)
        if let item, !own.candidates().contains(item) { next() }
    }

    private var take: BeatSession<CrossRun>.Take? {
        guard let item else { return nil }
        let tolerance = settings.value.rhythm.strictness.tolerance, calibration = settings.value.calibration
        return .init(plan: item.plan, bpm: own.bpm, clickVolume: settings.value.metronome.volume) {
            CrossRun(item.rhythm, grid: $0, tolerance: tolerance, calibration: calibration)
        }
    }

    private func handle(_ event: NoteEvent) {
        guard isActive, session.handle(event) else { return }
        if let run = session.run, run.isClean { next() } else { start() }
    }

    private func finished(_ run: CrossRun) {
        // Nobody played: don't count it.
        guard run.averageDistance != nil else { return }
        playedCount += 1
        if run.isClean { cleanCount += 1 }
        stats.record(run)
        AccessibilityNotification.Announcement(run.text).post()
    }
}
