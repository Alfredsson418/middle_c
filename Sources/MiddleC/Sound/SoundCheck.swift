import AVFoundation
import CoreMIDI
import Foundation
import MiddleCCore
import Synchronization

/// `MiddleC --sound-check`: exercises the real sound classes without playing anything. Loads the built-in
/// piano and every installed Audio Unit instrument, creates the MIDI virtual port and lists destinations.
@MainActor
enum SoundCheck {
    static func run() async {
        let sink = AudioEngineSink()
        sink.volume = 0
        do {
            try sink.loadBuiltInPiano()
            print("✔ Built-in piano loaded")
        } catch {
            print("✘ Built-in piano: \(error)")
        }
        for id in AudioUnitID.installedInstruments() {
            do {
                try await sink.loadAudioUnit(id)
                print("✔ Audio Unit loaded: \(id.name) [\(id.key)]")
            } catch {
                print("✘ Audio Unit \(id.name): \(error.localizedDescription)")
            }
        }
        sink.suspend()
        do {
            let levels = try DrumKitSink.levels()
            let silent = levels.filter { $0.peak < 0.01 }.map(\.piece.title), endless = levels.filter { $0.tail > 0.01 }.map(\.piece.title)
            print(silent.isEmpty && endless.isEmpty ? "✔ Drum kit: all \(levels.count) pieces sound and ring out"
                  : "✘ Drum kit: silent \(silent), never ends \(endless)")
        } catch {
            print("✘ Drum kit: \(error)")
        }
        await checkMetronome()
        do {
            let levels = try Drone.heldLevels(seconds: 20)
            let quietest = levels.dropFirst().min() ?? 0
            print("\(quietest > 0.01 ? "✔" : "✘") Drone: held for 20 s, level \(String(format: "%.3f–%.3f", quietest, levels.max() ?? 0))")
        } catch {
            print("✘ Drone: \(error)")
        }

        await checkBand()

        let midi = MIDIOutputSink()
        var created: MIDIEndpointRef = 0
        midi.onVirtualSourceCreated = { created = $0 }
        midi.prepare()
        print(created != 0 ? "✔ Virtual MIDI source “\(MIDIOutputSink.virtualSourceName)” created" : "✘ Virtual source: \(midi.problem ?? "?")")
        print("  MIDI destinations: \(MIDIOutputSink.destinations().map(\.name))")
    }

    /// Renders each style, and each part of it alone: all must sound, without clipping, and quickly enough to wait for.
    private static func checkBand() async {
        for style in BandStyle.allCases {
            let tune = BandTune(scale: Scale(tonic: PitchName("A")!, type: .blues), style: style)
            do {
                let start = ContinuousClock.now
                let full = peak(try await BandRenderer.render(tune.notes, beats: tune.beats, bpm: style.usualTempo))
                let took = start.duration(to: .now).seconds
                var parts: [Float] = []
                for part in BandPart.accompaniment {
                    parts.append(peak(try await BandRenderer.render(tune.notes, beats: tune.beats, bpm: style.usualTempo, parts: [part])))
                }
                let ok = full < 1 && parts.allSatisfy { $0 > 0.02 }
                print("\(ok ? "✔" : "✘") Band, \(style.title): peak \(String(format: "%.2f", full)), drums, bass and chords "
                      + parts.map { String(format: "%.2f", $0) }.joined(separator: ", ") + ", rendered in \(String(format: "%.2f", took)) s")
            } catch {
                print("✘ Band, \(style.title): \(error)")
            }
        }
        do {
            var rng = SystemRandomNumberGenerator()
            let phrase = CallPhrase.make(in: Scale(tonic: PitchName("C")!, type: .major), length: 6, style: .pop, using: &rng)
            let start = ContinuousClock.now
            let level = peak(try await BandRenderer.render(phrase.bandNotes, beats: BandTune.beatsPerBar, bpm: 100, parts: [.lead]))
            print("\(level > 0.02 && level < 1 ? "✔" : "✘") Call and response: peak \(String(format: "%.2f", level)), "
                  + "rendered in \(String(format: "%.2f", start.duration(to: .now).seconds)) s")
        } catch {
            print("✘ Call and response: \(error)")
        }
        // Really played, silently: counts in, reaches the first bar, and goes over to another tune.
        let band = Band()
        band.volume = 0
        let first = BandTune(scale: Scale(tonic: PitchName("C")!, type: .major), style: .pop)
        band.start(first, bpm: 160)
        try? await Task.sleep(for: .seconds(1))
        let countsIn = band.tune == first && band.bar == nil
        try? await Task.sleep(for: .seconds(2.6))
        let later = band.bar
        let second = BandTune(scale: Scale(tonic: PitchName("A")!, type: .blues), style: .blues)
        band.change(to: second, bpm: 160)
        try? await Task.sleep(for: .seconds(1.5))
        let changed = band.tune == second && band.bar == 0
        band.stop()
        let ok = countsIn && later == 1 && changed && band.chord == nil
        print("\(ok ? "✔" : "✘") Band plays: count-in \(countsIn), then bar \(later.map { "\($0 + 1)" } ?? "none"), changes tune \(changed)")
    }

    private static func peak(_ buffer: AVAudioPCMBuffer) -> Float {
        guard let samples = buffer.floatChannelData else { return 0 }
        var peak: Float = 0
        for channel in 0..<Int(buffer.format.channelCount) {
            for i in 0..<Int(buffer.frameLength) { peak = max(peak, abs(samples[channel][i])) }
        }
        return peak
    }

    /// Runs the metronome silently, with a tempo change, and measures where its clicks really fall against `grid`.
    private static func checkMetronome() async {
        let metronome = Metronome()
        var settings = MetronomeSettings()
        settings.volume = 0
        settings.bpm = 200
        metronome.apply(settings)
        let onsets = OnsetRecorder()
        // Tapped at the player, so the clicks are there at volume 0.
        metronome.start()
        guard metronome.isRunning else { return print("✘ Metronome: \(metronome.problem ?? "didn't start")") }
        metronome.player.installTap(onBus: 0, bufferSize: 1024, format: nil, block: onsets.makeTapBlock())
        try? await Task.sleep(for: .seconds(2))
        guard let before = metronome.grid else { return print("✘ Metronome: no beat grid") }
        settings.bpm = 150
        metronome.apply(settings)
        let change = Double(before.nextBeat(at: .now + .milliseconds(100)))
        try? await Task.sleep(for: .seconds(2.5))
        guard let after = metronome.grid else { return print("✘ Metronome: no beat grid") }
        let latency = metronome.outputLatency
        metronome.player.removeTap(onBus: 0)
        metronome.stop()

        let clicks = onsets.hostTimes.map { HostClock.instant(hostTime: $0) + latency }
        let errors = clicks.map { click in
            let grid = click < before.time(ofBeat: change) - .milliseconds(20) ? before : after
            return abs(grid.time(ofBeat: grid.beat(at: click).rounded()).duration(to: click).seconds) * 1000
        }
        let worst = errors.max() ?? .infinity
        let ok = clicks.count >= 10 && worst < 3
        print("\(ok ? "✔" : "✘") Metronome: \(clicks.count) clicks, at most \(String(format: "%.2f", worst)) ms off the beat grid"
              + " (output latency \(Int(latency.seconds * 1000)) ms)")
    }
}

/// Finds where clicks start in tapped audio. The tap runs on an audio thread.
private final class OnsetRecorder: Sendable {
    private let state = Mutex<(times: [UInt64], quiet: Int)>(([], .max / 2))

    var hostTimes: [UInt64] { state.withLock { $0.times } }

    nonisolated func makeTapBlock() -> AVAudioNodeTapBlock {
        { [self] buffer, when in
            guard let samples = buffer.floatChannelData?[0] else { return }
            let rate = buffer.format.sampleRate
            state.withLock { state in
                for i in 0..<Int(buffer.frameLength) {
                    if abs(samples[i]) > 0.1 {
                        // A new click if it was quiet for 50 ms.
                        if state.quiet > Int(rate * 0.05) {
                            state.times.append(when.hostTime + AVAudioTime.hostTime(forSeconds: Double(i) / rate))
                        }
                        state.quiet = 0
                    } else {
                        state.quiet += 1
                    }
                }
            }
        }
    }
}
