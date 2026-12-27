import MiddleCCore
import Observation

/// Runs one rhythm against the click: counts in, judges the keys played, and says when it's over. Shared by Rhythm
/// Reading's practice screen and its lessons, which decide what gets played and what a result means.
@MainActor
@Observable
final class RhythmSession {
    enum Phase: Equatable {
        /// Nothing runs.
        case waiting
        /// The app plays the rhythm.
        case listening
        case countIn
        case playing(RhythmRun)
        case finished(RhythmRun)
    }

    /// What to play and how to judge it.
    struct Take {
        var pattern: RhythmPattern
        var bpm: Int
        var clickVolume: Double
        var tolerance: Duration = RhythmJudge.defaultTolerance
        var calibration: Duration = .zero
        /// Over once the last note is settled, without waiting for the bar to end.
        var endsWithLastNote = false
    }

    private(set) var phase = Phase.waiting
    /// Its own metronome, so the Piano screen's tempo and accents stay as they are.
    let metronome = Metronome()
    @ObservationIgnored var onFinish: ((RhythmRun) -> Void)?

    @ObservationIgnored private var take: Take?
    @ObservationIgnored private var clock: Task<Void, Never>?
    /// Keys before this don't go on to the next step: they're most likely the tail of what was just played.
    @ObservationIgnored private var acceptsKeysFrom = ContinuousClock.now

    /// Events take a moment to arrive, so a note only counts as missed this long after its time was up.
    private static let arrivalAllowance: Duration = .milliseconds(50)
    private static let pauseAfterRun: Duration = .seconds(1)

    init() {
        // New headphones, say: the beats would jump, so start over when ready.
        metronome.onInterruption = { [weak self] in self?.cancel() }
    }

    var run: RhythmRun? {
        switch phase {
        case .playing(let run), .finished(let run): run
        case .waiting, .listening, .countIn: nil
        }
    }

    var isRunning: Bool {
        switch phase {
        case .listening, .countIn, .playing: true
        case .waiting, .finished: false
        }
    }

    /// Counts in, then listens to the player.
    func start(_ take: Take) {
        guard begin(take, beats: take.pattern.countInBeats + take.pattern.beatCount) else { return }
        phase = .countIn
        clock = Task { [weak self] in
            while !Task.isCancelled {
                self?.tick()
                try? await Task.sleep(for: .milliseconds(20))
            }
        }
    }

    /// Plays the rhythm over the click, for hearing how it goes.
    func listen(_ take: Take, note: @escaping @MainActor (Duration) -> Void) {
        guard begin(take, beats: take.pattern.beatCount) else { return }
        phase = .listening
        let pattern = take.pattern
        clock = Task { [weak self] in
            let onsets = pattern.onsets
            for (index, beat) in onsets.enumerated() {
                // Read afresh for each note: the grid firms up once the player runs.
                guard let self, let grid = metronome.grid else { return }
                try? await Task.sleep(until: grid.time(ofBeat: beat) - metronome.outputLatency, tolerance: .zero, clock: .continuous)
                guard !Task.isCancelled else { return }
                let next = index + 1 < onsets.count ? onsets[index + 1] : Double(pattern.beatCount)
                note(grid.beatDuration * ((next - beat) * 0.85))
            }
            guard let end = self?.metronome.grid?.time(ofBeat: Double(pattern.beatCount)) else { return }
            try? await Task.sleep(until: end, clock: .continuous)
            if !Task.isCancelled { self?.cancel() }
        }
    }

    func cancel() {
        stopClock()
        phase = .waiting
        acceptsKeysFrom = .now
    }

    /// Applies while running too.
    func setClickVolume(_ volume: Double) {
        var click = metronome.settings
        click.volume = volume
        metronome.apply(click)
    }

    /// Takes a key press. Returns true if it's free for the owner to use as "go on": nothing is running, and it isn't
    /// the tail of the last run.
    func handle(_ event: NoteEvent) -> Bool {
        guard event.isNoteOn else { return false }
        switch phase {
        case .waiting, .finished: return event.timestamp >= acceptsKeysFrom
        case .listening: return false
        case .countIn, .playing:
            beginIfCountedIn()
            guard case .playing(var run) = phase else { return false }
            run.handle(noteOnAt: event.timestamp, key: Int(event.midiNote))
            phase = .playing(run)
            return false
        }
    }

    // MARK: Private

    private func begin(_ take: Take, beats: Int) -> Bool {
        stopClock()
        self.take = take
        var click = MetronomeSettings()
        click.bpm = take.bpm
        click.beatsPerBar = take.pattern.beatsPerBar
        click.volume = take.clickVolume
        metronome.apply(click)
        metronome.start(beats: beats)
        if !metronome.isRunning { phase = .waiting }   // it says why in `problem`
        return metronome.isRunning
    }

    private func stopClock() {
        clock?.cancel()
        clock = nil
        metronome.stop()
    }

    private func tick() {
        beginIfCountedIn()
        guard case .playing(var run) = phase else { return }
        let settled = ContinuousClock.now - Self.arrivalAllowance
        run.advance(to: settled)
        if run.isOver(at: settled) || (take?.endsWithLastNote == true && run.judge.isFinished) {
            stopClock()
            phase = .finished(run)
            acceptsKeysFrom = .now + Self.pauseAfterRun
            onFinish?(run)
        } else if phase != .playing(run) {
            phase = .playing(run)
        }
    }

    /// The run's beats are fixed on the count-in's last beat: by then the player reports exactly when they're heard, and
    /// it's still too early for the first note to count.
    private func beginIfCountedIn() {
        guard phase == .countIn, let take, let grid = metronome.grid else { return }
        let countIn = take.pattern.countInBeats
        guard grid.beat(at: .now) >= Double(countIn - 1) else { return }
        phase = .playing(RhythmRun(pattern: take.pattern,
                                   grid: BeatGrid(start: grid.time(ofBeat: Double(countIn)), bpm: grid.bpm),
                                   tolerance: take.tolerance, calibration: take.calibration))
    }
}
