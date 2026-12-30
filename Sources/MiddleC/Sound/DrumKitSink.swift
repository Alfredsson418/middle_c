import AudioToolbox
import AVFoundation
import MiddleCCore

/// The drum kit in the Mac's General MIDI sounds. It has its own audio engine, so it works whichever instrument the piano
/// notes are played on.
///
/// Drums ring out by themselves, so releases are ignored; closing the hi-hat silences the open one, as on a real kit.
@MainActor
final class DrumKitSink: NoteSink {
    private(set) var problem: String?
    private let engine = AVAudioEngine()
    private var sampler: AVAudioUnitSampler?
    private var pause: Task<Void, Never>?
    private var configObserver: NSObjectProtocol?
    private var isWanted = false

    init() {
        // The output device changed: the engine stops itself.
        configObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { if self?.isWanted == true { self?.start() } }
        }
    }

    var volume = 0.8 {
        didSet { if sampler != nil { engine.mainMixerNode.outputVolume = Float(volume) } }
    }

    /// Ready before the first hit, which would otherwise come late.
    func start() {
        isWanted = true
        pause?.cancel()
        do {
            if sampler == nil { sampler = try Self.makeSampler(in: engine) }
            engine.mainMixerNode.outputVolume = Float(volume)
            if !engine.isRunning {
                engine.prepare()
                try engine.start()
            }
            problem = nil
        } catch {
            problem = "Couldn’t load the drum kit: \(error.localizedDescription)"
        }
    }

    func stop() {
        guard isWanted else { return }
        isWanted = false
        // Once the last cymbal has died away.
        pause = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            self?.engine.pause()
        }
    }

    func noteOn(_ note: UInt8, velocity: UInt8) {
        guard let sampler, engine.isRunning else { return }
        if Self.closesHat(note) { sampler.stopNote(UInt8(DrumPiece.openHat.note), onChannel: 0) }
        sampler.startNote(note, withVelocity: velocity, onChannel: 0)
    }

    func noteOff(_ note: UInt8) {}
    func sustain(_ value: UInt8) {}

    func allNotesOff() {
        for piece in DrumPiece.allCases { sampler?.stopNote(UInt8(piece.note), onChannel: 0) }
    }

    private static func closesHat(_ note: UInt8) -> Bool {
        note == DrumPiece.closedHat.note || note == DrumPiece.pedalHat.note
    }

    private static func makeSampler(in engine: AVAudioEngine) throws -> AVAudioUnitSampler {
        let sampler = AVAudioUnitSampler()
        engine.attach(sampler)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)
        try sampler.loadSoundBankInstrument(at: AudioEngineSink.generalMIDIBank, program: 0,
                                            bankMSB: UInt8(kAUSampler_DefaultPercussionBankMSB), bankLSB: UInt8(kAUSampler_DefaultBankLSB))
        return sampler
    }

    /// How loud each piece is over its first second, and what's left after eight. Rendered without playing it, for the
    /// sound check.
    static func levels() throws -> [(piece: DrumPiece, peak: Float, tail: Float)] {
        try DrumPiece.allCases.map { piece in
            let engine = AVAudioEngine()
            let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!
            try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4096)
            let sampler = try makeSampler(in: engine)
            try engine.start()
            defer { engine.stop() }
            sampler.startNote(UInt8(piece.note), withVelocity: 100, onChannel: 0)
            let buffer = AVAudioPCMBuffer(pcmFormat: engine.manualRenderingFormat, frameCapacity: 4096)!
            func peak(seconds: Double) throws -> Float {
                var peak: Float = 0
                for _ in 0..<Int(seconds * 44_100 / 4096) {
                    guard try engine.renderOffline(4096, to: buffer) == .success, let samples = buffer.floatChannelData?[0] else { continue }
                    for i in 0..<Int(buffer.frameLength) { peak = max(peak, abs(samples[i])) }
                }
                return peak
            }
            let first = try peak(seconds: 1)
            _ = try peak(seconds: 7)
            return (piece, first, try peak(seconds: 1))
        }
    }
}

/// Drums over MIDI output: on channel 10, where General MIDI has them, whatever channel the piano notes use.
@MainActor
final class DrumChannelSink: NoteSink {
    private let output: MIDIOutputSink
    private static let channel: UInt8 = 9

    init(_ output: MIDIOutputSink) { self.output = output }

    func noteOn(_ note: UInt8, velocity: UInt8) { output.send(.on, note: note, velocity: velocity, channel: Self.channel) }
    func noteOff(_ note: UInt8) { output.send(.off, note: note, velocity: 0, channel: Self.channel) }
    func sustain(_ value: UInt8) {}
    func allNotesOff() {}
}
