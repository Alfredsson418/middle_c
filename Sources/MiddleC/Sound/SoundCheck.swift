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
        do {
            let (without, held, released) = try AudioEngineSink.pedalLevels()
            print("\(held > 0.005 && without < 0.001 && released < 0.001 ? "✔" : "✘") Sustain pedal: a second after the key, "
                  + String(format: "%.4f without it, %.4f with it, %.4f once it's up", without, held, released))
        } catch {
            print("✘ Sustain pedal: \(error)")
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

    /// `MiddleC --band-samples <folder>`: every style as a sound file, to listen to and compare.
    static func writeBandSamples(to folder: URL) async throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for (style, number) in BandStyle.allCases.flatMap({ style in (0..<BandVariation.ways).map { (style, $0) } }) {
            let tune = BandTune(scale: Scale(tonic: PitchName("C")!, type: .major), style: style, form: style == .blues ? .twelveBars : .verseChorus,
                                variation: BandVariation(all: number))
            let sound = try await BandRenderer.render(tune.notes, beats: tune.beats, bpm: style.usualTempo, style: style, variation: tune.variation, parts: tune.parts)
            let url = folder.appending(path: "\(style.rawValue)-\(number + 1).wav")
            let file = try AVAudioFile(forWriting: url, settings: [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: sound.format.sampleRate,
                                                                   AVNumberOfChannelsKey: 2, AVLinearPCMBitDepthKey: 16])
            try file.write(from: sound)
            print("Wrote \(url.path)")
        }
    }

    /// Renders each style, and each part of it alone: all must sound, without clipping, and quickly enough to wait for.
    private static func checkBand() async {
        for (style, form) in BandStyle.allCases.flatMap({ style in [BandForm.loop, .verseChorus].map { (style, $0) } }) {
            let tune = BandTune(scale: Scale(tonic: PitchName("A")!, type: .blues), style: style, form: form)
            do {
                let start = ContinuousClock.now
                let mix = try await BandRenderer.render(tune.notes, beats: tune.beats, bpm: style.usualTempo, style: style)
                let full = peak(mix), bright = brightness(mix), seam = seam(mix)
                let took = start.duration(to: .now).seconds
                var parts: [Float] = []
                for part in BandPart.accompaniment {
                    parts.append(peak(try await BandRenderer.render(tune.notes, beats: tune.beats, bpm: style.usualTempo, style: style, parts: [part])))
                }
                let ok = full < 1 && seam < 0.1 && parts.allSatisfy { $0 > 0.02 }
                print("\(ok ? "✔" : "✘") Band, \(style.title), \(form.title): peak \(String(format: "%.2f", full)), drums, bass, chords and pad "
                      + parts.map { String(format: "%.2f", $0) }.joined(separator: ", ") + ", brightness \(String(format: "%.3f", bright)), rendered in \(String(format: "%.2f", took)) s")
            } catch {
                print("✘ Band, \(style.title), \(form.title): \(error)")
            }
        }
        // The other instruments: each must sound, and not far louder than the usual ones.
        for (style, number) in BandStyle.allCases.flatMap({ style in (1..<BandVariation.ways).map { (style, $0) } }) {
            let tune = BandTune(scale: Scale(tonic: PitchName("A")!, type: .blues), style: style, variation: BandVariation(all: number))
            do {
                var peaks: [Float] = []
                for parts in [tune.parts, [.bass], [.chords], [.pad]] {
                    peaks.append(peak(try await BandRenderer.render(tune.notes, beats: tune.beats, bpm: style.usualTempo, style: style, variation: tune.variation, parts: parts)))
                }
                print("\(peaks[0] < 0.8 && peaks.allSatisfy { $0 > 0.015 } ? "✔" : "✘") Band, \(style.title), variation \(number + 1): peak, bass, chords and pad "
                      + peaks.map { String(format: "%.2f", $0) }.joined(separator: ", "))
            } catch {
                print("✘ Band, \(style.title), variation \(number + 1): \(error)")
            }
        }
        do {
            var rng = SystemRandomNumberGenerator()
            let phrase = CallPhrase.make(in: Scale(tonic: PitchName("C")!, type: .major), length: 6, style: .pop, using: &rng)
            let start = ContinuousClock.now
            let level = peak(try await BandRenderer.render(phrase.bandNotes, beats: phrase.beatCount, bpm: 100, style: .pop, parts: [.lead]))
            print("\(level > 0.02 && level < 1 ? "✔" : "✘") Call and response: peak \(String(format: "%.2f", level)), "
                  + "rendered in \(String(format: "%.2f", start.duration(to: .now).seconds)) s")
        } catch {
            print("✘ Call and response: \(error)")
        }
        for id in ["twelveBars", "cuckoo"] {
            let tune = Backing.backing(id: id)!.bandTune
            do {
                let full = peak(try await BandRenderer.render(tune.notes, beats: tune.beats, bpm: 80, style: tune.style, parts: tune.parts))
                let lead = peak(try await BandRenderer.render(tune.notes, beats: tune.beats, bpm: 80, style: tune.style, parts: [.lead]))
                print("\(full < 1 && lead > 0.05 ? "✔" : "✘") Backing, \(id): peak \(String(format: "%.2f", full)), melody \(String(format: "%.2f", lead))")
            } catch {
                print("✘ Backing, \(id): \(error)")
            }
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
        await checkNewTempo()
        await checkFollowing()
        let ok = countsIn && later == 1 && changed && band.chord == nil
        print("\(ok ? "✔" : "✘") Band plays: count-in \(countsIn), then bar \(later.map { "\($0 + 1)" } ?? "none"), changes tune \(changed)")
    }

    /// The bass that follows the player: on the beat, and quickly on another chord.
    private static func checkFollowing() async {
        guard case .chord(let a, _) = ChordAnalyzer.analyze([57, 60, 64]), case .chord(let f, _) = ChordAnalyzer.analyze([53, 57, 60]) else { return }
        let band = Band(), onsets = OnsetRecorder()
        band.volume = 0
        // Two long notes a bar.
        var variation = BandVariation()
        variation.bass = 1
        band.start(BandTune(scale: Scale(tonic: PitchName("C")!, type: .major), style: .swing, form: .follow, variation: variation), bpm: 120)
        while band.isRunning, band.tune == nil { try? await Task.sleep(for: .milliseconds(5)) }
        guard let bass = band.bass else { return print("✘ Band follows: \(band.problem ?? "no bass")") }
        bass.installTap(onBus: 0, bufferSize: 1024, format: nil, block: onsets.makeTapBlock())
        band.follow(a)
        while band.isRunning, band.bar != 3 { try? await Task.sleep(for: .milliseconds(5)) }
        guard let grid = band.grid else { return print("✘ Band follows: \(band.problem ?? "no grid")") }
        band.follow(f)
        let isF = band.chord?.symbol == "F"
        try? await Task.sleep(for: .milliseconds(400))
        bass.removeTap(onBus: 0)
        band.stop()
        let beats = onsets.hostTimes.map { grid.beat(at: HostClock.instant(hostTime: $0)) }
        // A low string takes a moment to get loud enough to be found: as long as it does in the rendered band.
        func swell(_ note: Int, _ velocity: Int) async -> Double {
            let sound = try? await BandRenderer.render([BandNote(part: .bass, beat: 0, length: 1.8, note: note, velocity: velocity)], beats: 4, bpm: 120,
                                                       style: .swing, parts: [.bass])
            guard let sound, let samples = sound.floatChannelData?[0] else { return 0 }
            return Double((0..<Int(sound.frameLength)).first { abs(samples[$0]) > 0.1 * BandRenderer.level(.bass, .swing) } ?? 0) / 44.1
        }
        // A1 on the first beat and E2 on the third, about as strong as the pattern has them.
        let swells = [await swell(33, 96), await swell(40, 84)]
        let errors = beats.filter { $0 < 11.9 }.map { beat in
            let half = (beat / 2).rounded()
            return abs((beat - half * 2) * 500 - swells[Int(half) % 2])
        }
        let ok = errors.count >= 5 && (errors.max() ?? 99) < 15 && isF
        print("\(ok ? "✔" : "✘") Band follows: \(errors.count) bass notes, at most \(String(format: "%.1f", errors.max() ?? -1)) ms off, after \(swells.map { String(format: "%.0f", $0) }.joined(separator: " and ")) ms to swell; at beats "
              + beats.map { String(format: "%.2f", $0) }.joined(separator: ", "))
    }

    /// The band goes over to another tempo when the form comes round: exactly there, and heard when `grid` says so.
    private static func checkNewTempo() async {
        do {
            let (change, gaps) = try loopChange()
            let band = Band()
            band.volume = 0
            let tune = BandTune(scale: Scale(tonic: PitchName("C")!, type: .major), style: .pop, chords: [SpelledChord(root: PitchName("C")!, quality: .major)])
            band.start(tune, bpm: 160)
            while band.bar == nil, band.isRunning { try await Task.sleep(for: .milliseconds(5)) }
            band.getReady([120])
            var rounds = 1, goesOver = false
            while !goesOver, rounds < 8, let grid = band.grid {
                try await Task.sleep(until: grid.time(ofBeat: Double(4 * rounds) - 0.5), clock: .continuous)
                goesOver = band.goOver(to: 120, afterRounds: rounds)
                rounds += 1
            }
            let due = band.grid?.start
            while goesOver, band.bpm != 120 { try await Task.sleep(for: .milliseconds(2)) }
            // Looked for every 30 ms, and by the piece the player is about to render, so it's never exact.
            let late = due.map { $0.duration(to: .now).seconds * 1000 } ?? .infinity
            band.stop()
            let ok = change == 20_000 && gaps == 0 && goesOver && (-20...60).contains(late)
            print("\(ok ? "✔" : "✘") Band changes tempo: at frame \(change.map(String.init) ?? "none") of 20000, \(gaps) empty, "
                  + "heard \(String(format: "%.0f", late)) ms after the grid's first beat")
        } catch {
            print("✘ Band changes tempo: \(error)")
        }
    }

    /// The player by itself: a loop of 10,000 frames, and what takes its place. Where that begins, and how many frames are empty.
    private static func loopChange() throws -> (at: Int?, gaps: Int) {
        func buffer(_ value: Float) -> AVAudioPCMBuffer {
            let buffer = AVAudioPCMBuffer(pcmFormat: BandRenderer.format, frameCapacity: 10_000)!
            buffer.frameLength = 10_000
            for channel in 0..<2 { buffer.floatChannelData![channel].update(repeating: value, count: 10_000) }
            return buffer
        }
        let engine = AVAudioEngine(), player = AVAudioPlayerNode()
        try engine.enableManualRenderingMode(.offline, format: BandRenderer.format, maximumFrameCount: 1000)
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: BandRenderer.format)
        try engine.start()
        defer { engine.stop() }
        player.scheduleBuffer(buffer(0.1), at: nil, options: .loops, completionHandler: nil)
        player.play()
        let piece = AVAudioPCMBuffer(pcmFormat: BandRenderer.format, frameCapacity: 1000)!
        var samples: [Float] = []
        for part in 0..<60 {
            if part == 14 { player.scheduleBuffer(buffer(0.3), at: nil, options: [.interruptsAtLoop, .loops], completionHandler: nil) }
            guard try engine.renderOffline(1000, to: piece) == .success else { throw MetronomeError.noOutput }
            samples += UnsafeBufferPointer(start: piece.floatChannelData![0], count: Int(piece.frameLength))
        }
        return (samples.firstIndex { $0 > 0.2 }, samples.count { $0 < 0.05 })
    }

    /// How much of the sound is high: the step from sample to sample, next to the level.
    private static func brightness(_ buffer: AVAudioPCMBuffer) -> Float {
        guard let samples = buffer.floatChannelData?[0] else { return 0 }
        var steps: Float = 0, level: Float = 0
        for i in 1..<Int(buffer.frameLength) {
            steps += (samples[i] - samples[i - 1]) * (samples[i] - samples[i - 1])
            level += samples[i] * samples[i]
        }
        return (steps / max(level, 1e-9)).squareRoot()
    }

    /// The jump where a loop comes round.
    private static func seam(_ buffer: AVAudioPCMBuffer) -> Float {
        guard let samples = buffer.floatChannelData?[0] else { return 0 }
        return abs(samples[0] - samples[Int(buffer.frameLength) - 1])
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
