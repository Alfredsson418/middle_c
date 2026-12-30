import Accelerate
import AVFoundation
import MiddleCCore

/// Drums made from scratch, for the styles whose drums were never a drummer's: General MIDI only has the acoustic kind.
struct BandDrums {
    enum Kit {
        /// Deep kick, layered clap, crisp hi-hats.
        case electronic
        /// As if sampled from an old record: a short, thick kick and a snare without any top.
        case dusty
    }

    private let kit: Kit
    private let rate: Double
    private var sounds: [Int: [Float]] = [:]

    init(_ kit: Kit, rate: Double) {
        self.kit = kit
        self.rate = rate
    }

    /// Adds a hit to a loop. What rings past the end goes on at the start.
    mutating func add(_ note: BandNote, at frame: Int, to channels: UnsafePointer<UnsafeMutablePointer<Float>>, count: Int) {
        guard let piece = DrumPiece(generalMIDI: note.note) else { return }
        let sound = sounds[note.note] ?? make(piece)
        sounds[note.note] = sound
        let strength = powf(Float(note.velocity) / 100, 1.4) * (kit == .dusty ? 0.5 : 0.27), pan = Self.pan(piece)
        for (channel, side) in [1 - max(0, pan), 1 + min(0, pan)].enumerated() {
            var gain = strength * side
            sound.withUnsafeBufferPointer { sound in
                var done = 0, position = frame % count
                while done < min(sound.count, count) {
                    let length = min(sound.count - done, count - position)
                    let target = channels[channel] + position
                    vDSP_vsma(sound.baseAddress! + done, 1, &gain, target, 1, target, 1, vDSP_Length(length))
                    done += length
                    position = 0
                }
            }
        }
    }

    /// Everything else gives way to the kick and swells back: the pumping of dance music, and of an overloaded tape.
    static func duck(_ channels: UnsafePointer<UnsafeMutablePointer<Float>>, count: Int, kicks: [Int], depth: Float, rate: Double) {
        let length = min(count, Int(rate * 0.32)), attack = Float(rate * 0.004)
        let gain = (0..<length).map { i in
            let t = Float(i) / Float(length)
            return 1 - depth * min(1, Float(i) / attack) * (1 - t) * (1 - t)
        }
        for kick in kicks {
            let start = kick % count, first = min(length, count - start)
            for channel in 0..<2 {
                gain.withUnsafeBufferPointer { gain in
                    vDSP_vmul(channels[channel] + start, 1, gain.baseAddress!, 1, channels[channel] + start, 1, vDSP_Length(first))
                    if length > first { vDSP_vmul(channels[channel], 1, gain.baseAddress! + first, 1, channels[channel], 1, vDSP_Length(length - first)) }
                }
            }
        }
    }

    /// -1 (left) to 1.
    private static func pan(_ piece: DrumPiece) -> Float {
        switch piece {
        case .closedHat, .pedalHat, .openHat: 0.25
        case .highTom, .ride: -0.3
        case .floorTom, .crash: 0.3
        default: 0
        }
    }

    // MARK: Making the sounds

    private func make(_ piece: DrumPiece) -> [Float] {
        let isDusty = kit == .dusty
        switch piece {
        case .kick:
            return isDusty ? drum(from: 150, to: 58, bend: 0.03, decay: 0.11, drive: 2.6, level: 0.5)
                : drum(from: 230, to: 47, bend: 0.024, decay: 0.17, drive: 1.8, level: 0.55)
        case .highTom: return drum(from: 260, to: 170, bend: 0.05, decay: 0.13, drive: 1.5, level: 0.35)
        case .lowTom: return drum(from: 200, to: 125, bend: 0.05, decay: 0.16, drive: 1.5, level: 0.38)
        case .floorTom: return drum(from: 150, to: 88, bend: 0.05, decay: 0.2, drive: 1.5, level: 0.42)
        case .snare:
            let body = drum(from: 260, to: 185, bend: 0.02, decay: 0.06, drive: 1.5, level: isDusty ? 0.3 : 0.22)
            let rattle = isDusty ? noise(above: 500, below: 4200, decay: 0.075, level: 0.6) : noise(above: 1500, below: 11_000, decay: 0.09, level: 0.32)
            return sum(body, rattle)
        case .clap:
            // Several hands, never quite together.
            let hand = noise(above: 900, below: 5500, decay: 0.006, level: 0.4), room = noise(above: 900, below: 5000, decay: 0.085, level: 0.42)
            return sum(sum(hand, hand, after: 0.011), room, after: 0.022)
        case .closedHat, .pedalHat:
            return isDusty ? noise(above: 4000, below: 7000, decay: 0.022, level: 0.45) : noise(above: 7500, below: 16_000, decay: 0.022, level: 0.35)
        case .openHat: return isDusty ? noise(above: 4000, below: 7000, decay: 0.12, level: 0.35) : noise(above: 7000, below: 16_000, decay: 0.09, level: 0.28)
        case .ride: return noise(above: 6000, below: 12_000, decay: 0.16, level: 0.2)
        case .crash: return noise(above: 3500, below: isDusty ? 6500 : 14_000, decay: 0.5, level: 0.22)
        case .sideStick: return noise(above: 1200, below: 3500, decay: 0.012, level: 0.8)
        }
    }

    /// A falling tone.
    private func drum(from top: Double, to bottom: Double, bend: Double, decay: Double, drive: Float, level: Float) -> [Float] {
        var phase = 0.0
        return (0..<Int(rate * decay * 6)).map { i in
            let t = Double(i) / rate
            phase += 2 * .pi * (bottom + (top - bottom) * exp(-t / bend)) / rate
            return tanhf(Float(sin(phase) * exp(-t / decay)) * drive) / tanhf(drive) * level
        }
    }

    /// Noise between two frequencies, dying away. The same each time.
    private func noise(above low: Double, below high: Double, decay: Double, level: Float) -> [Float] {
        var state: UInt32 = 88_172_645
        let up = Float(1 - exp(-2 * .pi * high / rate)), down = Float(1 - exp(-2 * .pi * low / rate))
        var a: Float = 0, b: Float = 0, c: Float = 0, d: Float = 0
        let fall = Float(exp(-1 / (decay * rate)))
        var envelope: Float = 1
        let raw = (0..<Int(rate * decay * 6)).map { _ in
            state ^= state << 13; state ^= state >> 17; state ^= state << 5
            // Twice each way, for steeper sides.
            a += (Float(state >> 8) / Float(1 << 23) - 1 - a) * up
            b += (a - b) * up
            c += (b - c) * down
            let high = b - c
            d += (high - d) * down
            envelope *= fall
            return (high - d) * envelope
        }
        let peak = raw.reduce(0) { max($0, abs($1)) }
        return raw.map { $0 / max(peak, 0.001) * level }
    }

    private func sum(_ a: [Float], _ b: [Float], after delay: Double = 0) -> [Float] {
        let start = Int(delay * rate)
        var result = a + [Float](repeating: 0, count: max(0, start + b.count - a.count))
        for i in b.indices { result[start + i] += b[i] }
        return result
    }
}
