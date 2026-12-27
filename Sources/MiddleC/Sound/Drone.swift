import AVFoundation
import MiddleCCore
import Observation

/// Holds a few notes to play over, on a soft pad from the Mac's General MIDI sounds.
///
/// It has its own audio engine, like the metronome: it works whatever instrument or output the player uses, and playing
/// one of its keys can't cut it off.
@MainActor
@Observable
final class Drone {
    private(set) var problem: String?
    private(set) var notes: [Int] = []

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private var sampler: AVAudioUnitSampler?
    @ObservationIgnored private var pause: Task<Void, Never>?
    @ObservationIgnored private var configObserver: NSObjectProtocol?

    /// General MIDI "Pad 2 (warm)", counted from 0.
    static let program: UInt8 = 89

    init() {
        // The output device changed: the engine has stopped, and the notes with it.
        configObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.notes.isEmpty else { return }
                let notes = self.notes
                self.release()
                self.play(notes)
            }
        }
    }

    var volume: Double = 0.5 {
        didSet { engine.mainMixerNode.outputVolume = Float(volume) }
    }

    /// Changes to these notes, or to silence with none. Notes it already holds go on.
    func play(_ new: [Int]) {
        guard new != notes else { return }
        guard !new.isEmpty else { return stop() }
        pause?.cancel()
        do {
            let sampler = try prepare()
            for note in Set(notes).subtracting(new) { sampler.stopNote(UInt8(clamping: note), onChannel: 0) }
            for note in Set(new).subtracting(notes) { sampler.startNote(UInt8(clamping: note), withVelocity: 80, onChannel: 0) }
            notes = new
            problem = nil
        } catch {
            release()
            problem = "Couldn’t play the drone: \(error.localizedDescription)"
        }
    }

    func stop() {
        guard !notes.isEmpty else { return }
        release()
        // Once the notes have died away.
        pause = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            self?.engine.pause()
        }
    }

    private func release() {
        for note in notes { sampler?.stopNote(UInt8(clamping: note), onChannel: 0) }
        notes = []
    }

    private func prepare() throws -> AVAudioUnitSampler {
        let sampler = try self.sampler ?? makeSampler()
        engine.mainMixerNode.outputVolume = Float(volume)
        if !engine.isRunning {
            engine.prepare()
            try engine.start()
        }
        return sampler
    }

    private func makeSampler() throws -> AVAudioUnitSampler {
        let sampler = AVAudioUnitSampler()
        engine.attach(sampler)
        engine.connect(sampler, to: engine.mainMixerNode, format: nil)
        try sampler.loadSoundBankInstrument(at: AudioEngineSink.generalMIDIBank, program: Self.program,
                                            bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB), bankLSB: UInt8(kAUSampler_DefaultBankLSB))
        self.sampler = sampler
        return sampler
    }

    /// The level of a held note, second by second, rendered without playing it. For the sound check.
    static func heldLevels(seconds: Int) throws -> [Float] {
        let drone = Drone()
        let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!
        try drone.engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4410)
        drone.volume = 1
        drone.play(DroneKind.tonicAndFifth.notes(on: PitchName("C")!))
        guard drone.problem == nil, let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4410) else { return [] }
        return try (0..<seconds).map { _ in
            var peak: Float = 0
            for _ in 0..<10 {
                guard try drone.engine.renderOffline(4410, to: buffer) == .success, let samples = buffer.floatChannelData?[0] else { return 0 }
                for i in 0..<Int(buffer.frameLength) { peak = max(peak, abs(samples[i])) }
            }
            return peak
        }
    }
}
