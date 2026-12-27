import AVFoundation
import MiddleCCore
import Observation

/// Clicks on every beat, scheduled ahead on the audio clock, so they stay steady whatever the app is doing.
///
/// It has its own audio engine: it works with sound off or going to MIDI, and its volume is separate.
/// `grid` says when each beat is *heard* (output latency included), on the clock note events are stamped with, so what's
/// played can be judged against it.
@MainActor
@Observable
final class Metronome {
    private(set) var isRunning = false
    private(set) var problem: String?
    private(set) var settings = MetronomeSettings()

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored let player = AVAudioPlayerNode()
    @ObservationIgnored private var click: AVAudioPCMBuffer?
    @ObservationIgnored private var accent: AVAudioPCMBuffer?
    /// The beat at the player's sample 0; later beats are counted in samples from there.
    @ObservationIgnored private var firstBeat = 0
    /// The next beat to schedule.
    @ObservationIgnored private var nextBeat = 0
    /// Clicks stop before this beat; nil goes on until stopped.
    @ObservationIgnored private var endBeat: Int?
    /// Called instead of starting over when the sound output changes while running (the beats would jump).
    @ObservationIgnored var onInterruption: (() -> Void)?
    /// Where the beats were meant to fall, until the player reports where they do.
    @ObservationIgnored private var plannedGrid: BeatGrid?
    @ObservationIgnored private var scheduler: Task<Void, Never>?
    @ObservationIgnored private var configObserver: NSObjectProtocol?

    /// Clicks are scheduled this far ahead, enough to ride out a busy main thread.
    private static let lookahead: Duration = .seconds(1)
    /// Time to get going before the first click.
    private static let leadIn: Duration = .milliseconds(150)

    init() {
        engine.attach(player)
        // The output device changed: the engine has stopped, and latency and sample rate may differ.
        configObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.isRunning else { return }
                let endBeat = self.endBeat
                self.stop()
                if let onInterruption = self.onInterruption { onInterruption() } else { self.start(beats: endBeat) }
            }
        }
    }

    func toggle() { isRunning ? stop() : start() }

    /// `beats` limits how many clicks sound; the beat goes on silently after them until `stop()`.
    func start(beats: Int? = nil) {
        guard !isRunning else { return }
        endBeat = beats
        do { try prepare() } catch {
            problem = "Couldn’t start the metronome: \(error.localizedDescription)"
            return
        }
        problem = nil
        isRunning = true
        play(BeatGrid(start: .now + Self.leadIn + outputLatency, bpm: Double(settings.bpm)), from: 0)
        scheduler = Task { [weak self] in
            while !Task.isCancelled {
                self?.scheduleAhead()
                try? await Task.sleep(for: .milliseconds(200))
            }
        }
    }

    func stop() {
        scheduler?.cancel()
        scheduler = nil
        player.stop()
        engine.stop()
        plannedGrid = nil
        isRunning = false
    }

    /// Takes new settings, also while running: a new tempo starts from the next beat.
    func apply(_ new: MetronomeSettings) {
        let old = settings
        settings = new
        player.volume = Float(new.volume)
        guard isRunning, old.bpm != new.bpm || old.beatsPerBar != new.beatsPerBar, let grid else { return }
        let beat = grid.nextBeat(at: .now + Self.leadIn + outputLatency)
        play(grid.changingTempo(to: Double(new.bpm), atBeat: beat), from: beat)
        scheduleAhead()
    }

    /// When each beat is heard. Nil when stopped. Read from the player's own clock, so it stays right however far the
    /// audio device's clock drifts from the computer's.
    var grid: BeatGrid? {
        guard isRunning, let plannedGrid else { return nil }
        guard let node = player.lastRenderTime, node.isHostTimeValid,
              let time = player.playerTime(forNodeTime: node), time.isSampleTimeValid else { return plannedGrid }
        let bpm = plannedGrid.bpm
        let firstHeard = HostClock.instant(hostTime: node.hostTime) - .seconds(Double(time.sampleTime) / time.sampleRate) + outputLatency
        return BeatGrid(start: firstHeard - .seconds(Double(firstBeat) * 60 / bpm), bpm: bpm)
    }

    /// From a sample being handed to the device until it's heard, as far as the device reports it.
    var outputLatency: Duration { .seconds(engine.outputNode.presentationLatency) }

    // MARK: Private

    private func prepare() throws {
        let rate = engine.outputNode.outputFormat(forBus: 0).sampleRate
        guard rate > 0, let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: 1) else {
            throw MetronomeError.noOutput
        }
        if click?.format != format {
            engine.disconnectNodeOutput(player)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            click = Self.makeClick(frequency: 1000, format: format)
            accent = Self.makeClick(frequency: 1600, format: format)
        }
        player.volume = Float(settings.volume)
        engine.prepare()
        try engine.start()
    }

    /// (Re)starts the player so that `beat` is heard when `grid` says.
    private func play(_ grid: BeatGrid, from beat: Int) {
        player.stop()   // also drops the clicks scheduled at the old tempo
        plannedGrid = grid
        firstBeat = beat
        nextBeat = beat
        let device = grid.time(ofBeat: Double(beat)) - outputLatency
        player.play(at: AVAudioTime(hostTime: HostClock.hostTime(device)))
    }

    private func scheduleAhead() {
        guard isRunning, let grid, let click, let accent else { return }
        let end = grid.beat(at: .now + Self.lookahead)
        let framesPerBeat = click.format.sampleRate * 60 / grid.bpm
        while Double(nextBeat) < max(end, Double(firstBeat) + 1), nextBeat < endBeat ?? .max {
            let frame = AVAudioFramePosition((Double(nextBeat - firstBeat) * framesPerBeat).rounded())
            player.scheduleBuffer(settings.isAccented(nextBeat) ? accent : click,
                                  at: AVAudioTime(sampleTime: frame, atRate: click.format.sampleRate),
                                  options: [], completionHandler: nil)
            nextBeat += 1
        }
    }

    /// A short, dry tick: a sine that dies away within 40 ms.
    private static func makeClick(frequency: Double, format: AVAudioFormat) -> AVAudioPCMBuffer? {
        let frames = AVAudioFrameCount(format.sampleRate * 0.04)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames),
              let samples = buffer.floatChannelData?[0] else { return nil }
        buffer.frameLength = frames
        for i in 0..<Int(frames) {
            let t = Double(i) / format.sampleRate
            // Starts at the crest, so the attack is immediate.
            samples[i] = Float(0.8 * cos(2 * .pi * frequency * t) * exp(-t * 120))
        }
        return buffer
    }
}

enum MetronomeError: LocalizedError {
    case noOutput
    var errorDescription: String? { "there’s no sound output." }
}

/// Converts between the host time used by CoreMIDI and Core Audio and `ContinuousClock`. (The two differ by the time the
/// Mac has slept, so it's converted through "now".)
enum HostClock {
    static func instant(hostTime: UInt64) -> ContinuousClock.Instant {
        let now = ContinuousClock.now
        return now + .seconds(AVAudioTime.seconds(forHostTime: hostTime) - AVAudioTime.seconds(forHostTime: mach_absolute_time()))
    }

    static func hostTime(_ instant: ContinuousClock.Instant) -> UInt64 {
        let ahead = ContinuousClock.now.duration(to: instant).seconds
        return AVAudioTime.hostTime(forSeconds: max(0, AVAudioTime.seconds(forHostTime: mach_absolute_time()) + ahead))
    }
}
