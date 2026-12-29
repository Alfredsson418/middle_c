import AVFoundation
import MiddleCCore
import Observation

/// Drums, bass and chords to improvise over, on the Mac's General MIDI sounds.
///
/// The whole form is rendered to a buffer first and then looped, so it keeps perfect time whatever the app is doing. It has
/// its own audio engine, like the metronome: it works whatever instrument or output the player uses.
@MainActor
@Observable
final class Band {
    private(set) var isRunning = false
    private(set) var problem: String?
    /// What's sounding now. It lags behind what was asked for while a change is being rendered.
    private(set) var tune: BandTune?
    /// The bar being heard; nil during the count-in and while stopped.
    private(set) var bar: Int?

    /// The chord being heard.
    var chord: SpelledChord? { bar.flatMap { bar in tune.map { $0.chords[bar] } } }

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private let player = AVAudioPlayerNode()
    @ObservationIgnored private var preparation: Task<Void, Never>?
    @ObservationIgnored private var follower: Task<Void, Never>?
    @ObservationIgnored private var configObserver: NSObjectProtocol?
    @ObservationIgnored private var bpm = 0

    /// Time to get going before the first beat.
    private static let leadIn: Duration = .milliseconds(150)

    init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: Self.format)
        // The output device changed: the engine has stopped, so start over.
        configObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.isRunning, let tune = self.tune else { return }
                let bpm = self.bpm
                self.stop()
                self.start(tune, bpm: bpm)
            }
        }
    }

    var volume = 0.6 {
        didSet { player.volume = Float(volume) }
    }

    /// Counts in, then plays until stopped.
    func start(_ tune: BandTune, bpm: Int) {
        guard !isRunning else { return }
        isRunning = true
        problem = nil
        prepare(tune, bpm: bpm, countsIn: true)
    }

    /// Goes over to another tune or tempo, from its first bar. The old one plays until the new one is ready.
    func change(to tune: BandTune, bpm: Int) {
        guard isRunning else { return }
        prepare(tune, bpm: bpm, countsIn: false, after: .milliseconds(250))
    }

    func stop() {
        preparation?.cancel()
        follower?.cancel()
        player.stop()
        engine.stop()
        isRunning = false
        tune = nil
        bar = nil
    }

    // MARK: Private

    /// `delay` lets a slider being dragged settle.
    private func prepare(_ tune: BandTune, bpm: Int, countsIn: Bool, after delay: Duration = .zero) {
        preparation?.cancel()
        preparation = Task { [weak self] in
            do {
                try await Task.sleep(for: delay)
                let countIn = countsIn ? try await BandRenderer.render(BandTune.countIn, beats: BandTune.beatsPerBar, bpm: bpm) : nil
                let form = try await BandRenderer.render(tune.notes, beats: tune.beats, bpm: bpm)
                try Task.checkCancellation()
                try self?.play(form, after: countIn, tune: tune, bpm: bpm)
            } catch is CancellationError {
            } catch {
                self?.stop()
                self?.problem = "Couldn’t start the band: \(error.localizedDescription)"
            }
        }
    }

    private func play(_ form: AVAudioPCMBuffer, after countIn: AVAudioPCMBuffer?, tune: BandTune, bpm: Int) throws {
        follower?.cancel()
        player.stop()
        if !engine.isRunning {
            engine.prepare()
            try engine.start()
        }
        player.volume = Float(volume)
        if let countIn { player.scheduleBuffer(countIn, completionHandler: nil) }
        player.scheduleBuffer(form, at: nil, options: .loops, completionHandler: nil)
        player.play(at: AVAudioTime(hostTime: HostClock.hostTime(.now + Self.leadIn)))
        self.tune = tune
        self.bpm = bpm
        bar = nil
        let countInFrames = Double(countIn?.frameLength ?? 0), formFrames = Double(form.frameLength)
        follower = Task { [weak self] in
            while !Task.isCancelled {
                self?.follow(countIn: countInFrames, form: formFrames)
                try? await Task.sleep(for: .milliseconds(30))
            }
        }
    }

    /// Finds the bar from the player's own clock. Set only when it changes, so views aren't redrawn for nothing.
    private func follow(countIn: Double, form: Double) {
        guard let tune, let node = player.lastRenderTime, node.isSampleTimeValid,
              let time = player.playerTime(forNodeTime: node) else { return }
        let heard = Double(time.sampleTime) / time.sampleRate - engine.outputNode.presentationLatency
        let frame = heard * Self.format.sampleRate - countIn
        let now = frame < 0 ? nil : tune.bar(atBeat: frame / form * Double(tune.beats))
        if now != bar { bar = now }
    }

    private static var format: AVAudioFormat { BandRenderer.format }
}

/// Plays the band into a buffer, faster than it sounds. Nothing here touches the main actor.
enum BandRenderer {
    static var format: AVAudioFormat { AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)! }

    /// General MIDI programs, counted from 0: "Electric Bass (finger)" and "Electric Piano 1".
    private static func program(_ part: BandPart) -> UInt8 {
        switch part {
        case .drums: 0
        case .bass: 33
        case .chords: 4
        }
    }

    private static func level(_ part: BandPart) -> Float {
        switch part {
        case .drums: 0.7
        case .bass: 0.9
        case .chords: 0.6
        }
    }

    /// A buffer of exactly `beats`, to be looped: what still rings at the end is mixed into the start.
    static func render(_ notes: [BandNote], beats: Int, bpm: Int, parts: [BandPart] = BandPart.allCases) async throws -> sending AVAudioPCMBuffer {
        let engine = AVAudioEngine()
        let chunk: AVAudioFrameCount = 4096
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: chunk)
        var samplers: [BandPart: AVAudioUnitSampler] = [:]
        for part in parts {
            let sampler = AVAudioUnitSampler()
            engine.attach(sampler)
            engine.connect(sampler, to: engine.mainMixerNode, format: nil)
            try sampler.loadSoundBankInstrument(
                at: AudioEngineSink.generalMIDIBank, program: program(part),
                bankMSB: UInt8(part == .drums ? kAUSampler_DefaultPercussionBankMSB : kAUSampler_DefaultMelodicBankMSB),
                bankLSB: UInt8(kAUSampler_DefaultBankLSB))
            sampler.volume = level(part)
            samplers[part] = sampler
        }
        try engine.start()
        defer { engine.stop() }

        let framesPerBeat = format.sampleRate * 60 / Double(bpm)
        let length = Int((Double(beats) * framesPerBeat).rounded())
        let tail = min(length, Int(format.sampleRate * 1.5))
        var events: [(frame: Int, isOn: Bool, note: BandNote)] = []
        for note in notes where samplers[note.part] != nil {
            events.append((Int((note.beat * framesPerBeat).rounded()), true, note))
            if note.part != .drums { events.append((Int(((note.beat + note.length) * framesPerBeat).rounded()), false, note)) }
        }
        // Releases first, so a key let go and played again at the same moment sounds.
        events.sort { ($0.frame, $0.isOn ? 1 : 0) < ($1.frame, $1.isOn ? 1 : 0) }

        guard let result = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(length)),
              let piece = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: chunk),
              let output = result.floatChannelData, let input = piece.floatChannelData else { throw MetronomeError.noOutput }
        result.frameLength = AVAudioFrameCount(length)
        for channel in 0..<2 { output[channel].update(repeating: 0, count: length) }

        var frame = 0, next = 0
        while frame < length + tail {
            try Task.checkCancellation()
            while next < events.count, events[next].frame <= frame {
                let event = events[next], sampler = samplers[event.note.part]!, key = UInt8(clamping: event.note.note)
                if event.isOn {
                    sampler.startNote(key, withVelocity: UInt8(clamping: event.note.velocity), onChannel: 0)
                } else {
                    sampler.stopNote(key, onChannel: 0)
                }
                next += 1
            }
            // Up to the next event, so each starts on its own sample.
            let end = min(next < events.count ? events[next].frame : .max, length + tail, frame + Int(chunk))
            guard try engine.renderOffline(AVAudioFrameCount(end - frame), to: piece) == .success, piece.frameLength > 0 else {
                throw MetronomeError.noOutput
            }
            let count = Int(piece.frameLength)
            for channel in 0..<2 {
                for i in 0..<count {
                    let position = frame + i
                    // Fades out what's wrapped round, so it doesn't end in a click.
                    let gain = position < length ? 1 : 1 - Float(position - length) / Float(tail)
                    output[channel][position % length] += input[channel][i] * gain
                }
            }
            frame += count
        }
        return result
    }
}
