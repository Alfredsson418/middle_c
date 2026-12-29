import MiddleCCore
import Observation
import SwiftUI

/// Rhythm Reading's practice: chooses rhythms, keeps the session's score and the stats, and runs the calibration. Unlike
/// the other modes nothing waits for you once a rhythm has started, so it builds on `RhythmSession` instead of
/// `ModeController`.
///
/// Any key works as "go on" between runs, so hands can stay on the keyboard. Only consumes input while its screen is
/// visible.
@MainActor
@Observable
final class RhythmController {
    enum Calibration: Equatable {
        case tapping(TapCalibration)
        case done(TapCalibration.Outcome)
        /// The sound output changed on the way.
        case interrupted
    }

    private(set) var pattern: RhythmPattern?
    /// This session: rhythms played, those played clean, and how far off the beat each was on average.
    private(set) var playedCount = 0
    private(set) var cleanCount = 0
    private(set) var distances: [Duration] = []
    /// Non-nil while the calibration sheet is up; keys then go there.
    private(set) var calibration: Calibration?

    let session = RhythmSession()
    @ObservationIgnored private let calibrationClick = Metronome()
    @ObservationIgnored private var calibratedOutput: AudioOutputDevice?

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private var isActive = false

    init(settings: SettingsStore, stats: StatsController, input: InputHub) {
        self.settings = settings
        self.stats = stats
        input.addEventHandler { [weak self] event in self?.handle(event) }
        input.addPauseHandler { [weak self] paused in if paused { self?.stopRunning() } }
        session.onFinish = { [weak self] in self?.finished($0) }
        calibrationClick.onInterruption = { [weak self] in
            self?.calibrationClick.stop()
            self?.calibration = .interrupted
        }
    }

    var averageDistance: Duration? {
        distances.isEmpty ? nil : distances.reduce(.zero, +) / distances.count
    }

    func activate() {
        isActive = true
        if pattern == nil { next() }
        settingsChanged()
    }

    func deactivate() {
        isActive = false
        stopRunning()
    }

    private func stopRunning() {
        endCalibration()
        if session.isRunning { session.cancel() }
    }

    func next() {
        session.cancel()
        var rng = SystemRandomNumberGenerator()
        pattern = settings.value.rhythm.generator.pattern(stats: stats.book, excluding: pattern, using: &rng)
    }

    func start() {
        guard isActive, calibration == nil, !session.isRunning, let pattern else { return }
        session.start(settings.value.rhythmTake(pattern, bpm: settings.value.rhythm.bpm,
                                                tolerance: settings.value.rhythm.strictness.tolerance))
    }

    /// Plays the rhythm over the click.
    func listen(note: @escaping @MainActor (Duration) -> Void) {
        guard isActive, calibration == nil, !session.isRunning, let pattern else { return }
        session.listen(settings.value.rhythmTake(pattern, bpm: settings.value.rhythm.bpm, tolerance: .zero), note: note)
    }

    func startOrStop() { session.isRunning ? session.cancel() : start() }

    func resetSession() {
        playedCount = 0
        cleanCount = 0
        distances = []
        next()
    }

    func settingsChanged() {
        guard isActive else { return }
        let rhythm = settings.value.rhythm
        if session.isRunning, session.metronome.settings.bpm != rhythm.bpm { session.cancel() }
        session.setClickVolume(settings.value.metronome.volume)
        setCalibrationVolume()
        if let pattern, !rhythm.allows(pattern) { next() }
    }

    private func handle(_ event: NoteEvent) {
        // Endless calibrates here too.
        if calibration != nil { return calibrate(with: event) }
        guard isActive else { return }
        guard session.handle(event) else { return }
        if let run = session.run, run.isClean { next() } else { start() }
    }

    private func finished(_ run: RhythmRun) {
        // Nobody played: don't count it.
        guard let distance = run.averageDistance else { return }
        playedCount += 1
        if run.isClean { cleanCount += 1 }
        distances.append(distance)
        stats.record(run)
        AccessibilityNotification.Announcement(RhythmFeedback.text(for: run)).post()
    }

    // MARK: Calibration

    func startCalibration() {
        session.cancel()
        calibrationClick.stop()
        calibratedOutput = .current
        setCalibrationVolume()
        calibrationClick.start()
        calibration = .tapping(TapCalibration())
    }

    /// Why the click can't be heard, if it can't.
    var calibrationProblem: String? { calibrationClick.problem }

    /// Keeps the measured offset for the output it was measured on.
    func saveCalibration() {
        if case .done(.offset(let milliseconds)) = calibration, let output = calibratedOutput {
            settings.value.rhythm.calibrations[output.uid] = milliseconds
        }
        endCalibration()
    }

    func endCalibration() {
        calibrationClick.stop()
        calibration = nil
    }

    private func setCalibrationVolume() {
        var click = MetronomeSettings()
        click.bpm = TapCalibration.bpm
        click.beatsPerBar = 1
        click.volume = settings.value.metronome.volume
        calibrationClick.apply(click)
    }

    private func calibrate(with event: NoteEvent) {
        guard event.isNoteOn, case .tapping(var taps) = calibration, let grid = calibrationClick.grid else { return }
        taps.handle(noteOnAt: event.timestamp, grid: grid)
        if let outcome = taps.outcome {
            calibrationClick.stop()
            calibration = .done(outcome)
        } else {
            calibration = .tapping(taps)
        }
    }
}

extension PracticeSettings {
    /// A take with the click volume and the current output's calibration filled in.
    @MainActor
    func rhythmTake(_ pattern: RhythmPattern, bpm: Int, tolerance: Duration) -> RhythmSession.Take {
        let calibration = calibration
        return RhythmSession.Take(plan: BeatPlan(pattern), bpm: bpm, clickVolume: metronome.volume) {
            RhythmRun(pattern: pattern, grid: $0, tolerance: tolerance, calibration: calibration)
        }
    }

    /// For the sound output in use.
    var calibration: Duration { rhythm.calibration(forOutput: AudioOutputDevice.current?.uid) }
}
