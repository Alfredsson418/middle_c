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

        let midi = MIDIOutputSink()
        var created: MIDIEndpointRef = 0
        midi.onVirtualSourceCreated = { created = $0 }
        midi.prepare()
        print(created != 0 ? "✔ Virtual MIDI source “\(MIDIOutputSink.virtualSourceName)” created" : "✘ Virtual source: \(midi.problem ?? "?")")
        print("  MIDI destinations: \(MIDIOutputSink.destinations().map(\.name))")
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
