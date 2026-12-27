import MiddleCCore
import Observation
import SwiftUI

/// Runs Rhythm Reading: shows a rhythm, counts in, and judges the keys played against the click. Unlike the other modes
/// nothing waits for you once it has started, so it has its own state instead of `ModeController`'s.
///
/// Any key works as "go on" between runs, so hands can stay on the keyboard. Only consumes input while its screen is
/// visible.
@MainActor
@Observable
final class RhythmController {
    enum Phase: Equatable {
        /// The rhythm is shown, nothing runs.
        case waiting
        case countIn
        case playing(RhythmRun)
        case finished(RhythmRun)
    }

    private(set) var pattern: RhythmPattern?
    private(set) var phase = Phase.waiting
    /// This session: rhythms played, and those played clean.
    private(set) var playedCount = 0
    private(set) var cleanCount = 0

    /// Its own metronome, so the Piano screen's tempo and accents stay as they are.
    let metronome = Metronome()

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private var clock: Task<Void, Never>?
    @ObservationIgnored private var isActive = false
    /// Keys before this don't go on to the next step: they're most likely the tail of what was just played.
    @ObservationIgnored private var acceptsKeysFrom = ContinuousClock.now

    /// Events take a moment to arrive, so a note only counts as missed this long after its time was up.
    private static let arrivalAllowance: Duration = .milliseconds(50)
    private static let pauseAfterRun: Duration = .seconds(1)

    init(settings: SettingsStore, stats: StatsController, input: InputHub) {
        self.settings = settings
        self.stats = stats
        input.addEventHandler { [weak self] event in self?.handle(event) }
        // New headphones, say: the beats would jump, so start over when ready.
        metronome.onInterruption = { [weak self] in self?.cancelRun() }
    }

    var run: RhythmRun? {
        switch phase {
        case .playing(let run), .finished(let run): run
        case .waiting, .countIn: nil
        }
    }

    var isRunning: Bool {
        switch phase {
        case .countIn, .playing: true
        case .waiting, .finished: false
        }
    }

    func activate() {
        isActive = true
        if pattern == nil { next() }
        settingsChanged()
    }

    func deactivate() {
        isActive = false
        if isRunning { cancelRun() }
    }

    func next() {
        cancelRun()
        var rng = SystemRandomNumberGenerator()
        pattern = settings.value.rhythm.generator.pattern(stats: stats.book, excluding: pattern, using: &rng)
    }

    func startOrStop() { isRunning ? cancelRun() : start() }

    func resetSession() {
        playedCount = 0
        cleanCount = 0
        next()
    }

    func settingsChanged() {
        guard isActive else { return }
        var click = MetronomeSettings()
        click.bpm = settings.value.rhythm.bpm
        click.beatsPerBar = settings.value.rhythm.beatsPerBar
        click.volume = settings.value.metronome.volume
        let changesBeat = click.bpm != metronome.settings.bpm || click.beatsPerBar != metronome.settings.beatsPerBar
        if isRunning, changesBeat { cancelRun() }
        metronome.apply(click)
        if let pattern, !settings.value.rhythm.allows(pattern) { next() }
    }

    func start() {
        guard isActive, !isRunning, let pattern else { return }
        metronome.start(beats: pattern.countInBeats + pattern.beatCount)
        guard metronome.isRunning else { return }   // it says why in `problem`
        phase = .countIn
        clock = Task { [weak self] in
            while !Task.isCancelled {
                self?.tick()
                try? await Task.sleep(for: .milliseconds(20))
            }
        }
    }

    private func cancelRun() {
        clock?.cancel()
        clock = nil
        metronome.stop()
        phase = .waiting
        acceptsKeysFrom = .now
    }

    private func handle(_ event: NoteEvent) {
        guard isActive, event.isNoteOn else { return }
        switch phase {
        case .waiting where event.timestamp >= acceptsKeysFrom:
            start()
        case .finished(let run) where event.timestamp >= acceptsKeysFrom:
            if run.isClean { next() } else { start() }
        case .countIn, .playing:
            beginIfCountedIn()
            guard case .playing(var run) = phase else { return }
            run.handle(noteOnAt: event.timestamp)
            phase = .playing(run)
        default: break
        }
    }

    private func tick() {
        beginIfCountedIn()
        guard case .playing(var run) = phase else { return }
        let settled = ContinuousClock.now - Self.arrivalAllowance
        run.advance(to: settled)
        if run.isOver(at: settled) { finish(run) } else if phase != .playing(run) { phase = .playing(run) }
    }

    /// The run's beats are fixed on the count-in's last beat: by then the player reports exactly when they're heard, and
    /// it's still too early for the first note to count.
    private func beginIfCountedIn() {
        guard phase == .countIn, let pattern, let grid = metronome.grid,
              grid.beat(at: .now) >= Double(pattern.countInBeats - 1) else { return }
        phase = .playing(RhythmRun(pattern: pattern, grid: BeatGrid(start: grid.time(ofBeat: Double(pattern.countInBeats)),
                                                                    bpm: grid.bpm)))
    }

    private func finish(_ run: RhythmRun) {
        clock?.cancel()
        clock = nil
        metronome.stop()
        phase = .finished(run)
        acceptsKeysFrom = .now + Self.pauseAfterRun
        let summary = run.summary
        // Nobody played: don't count it.
        guard summary.onTime + summary.early + summary.late > 0 else { return }
        playedCount += 1
        if run.isClean { cleanCount += 1 }
        stats.record(run)
        AccessibilityNotification.Announcement(RhythmFeedback.text(for: run)).post()
    }
}
