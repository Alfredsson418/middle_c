import Accelerate
import AVFoundation
import MiddleCCore

/// How a style is recorded: the room, how dark it is, and what an old tape or record adds.
struct BandTone {
    var room = AVAudioUnitReverbPreset.mediumRoom
    /// Percent.
    var wetness: Float = 16
    /// Nothing much above this, in Hz.
    var highCut: Float?
    /// How far the tape's speed wanders, in seconds of delay. Too little to be heard as late.
    var wobble = 0.0
    /// 0…1: how much of a record's crackle and hiss there is.
    var crackle: Float = 0
    /// Rounds off what's loud, as tape does. 0 is clean.
    var drive: Float = 0

    /// Drums of our own instead of General MIDI's.
    var kit: BandDrums.Kit?
    /// 0…1: how far the others give way to the kick.
    var ducking: Float = 0

    init(_ style: BandStyle) {
        switch style {
        case .pop: (room, wetness, kit, ducking) = (.plate, 18, .electronic, 0.55)
        case .blues: (room, wetness, highCut, drive) = (.mediumRoom, 14, 9000, 1.5)
        case .swing: (room, wetness, highCut) = (.smallRoom, 22, 7500)
        case .lofi: (room, wetness, highCut, wobble, crackle, drive, kit, ducking) = (.smallRoom, 14, 2200, 0.0025, 1.5, 2, .dusty, 0.35)
        case .waltz: (room, wetness) = (.mediumHall, 24)
        case .bossa: (room, wetness, highCut) = (.smallRoom, 12, 11_000)
        }
    }

    /// Works on a loop: everything goes round with it, so its end still meets its start.
    func finish(_ buffer: AVAudioPCMBuffer, addsCrackle: Bool) {
        guard let channels = buffer.floatChannelData, buffer.frameLength > 1 else { return }
        let count = Int(buffer.frameLength), rate = buffer.format.sampleRate
        for channel in 0..<Int(buffer.format.channelCount) {
            let samples = channels[channel]
            if wobble > 0 { wander(samples, count: count, rate: rate) }
            if drive > 0 {
                var into = drive, back = 1 / drive, length = Int32(count)
                vDSP_vsmul(samples, 1, &into, samples, 1, vDSP_Length(count))
                vvtanhf(samples, samples, &length)
                vDSP_vsmul(samples, 1, &back, samples, 1, vDSP_Length(count))
            }
        }
        if addsCrackle, crackle > 0 { addCrackle(channels, channelCount: Int(buffer.format.channelCount), count: count, rate: rate) }
    }

    /// A slow drift and a faster flutter, each a whole number of times in the loop.
    private func wander(_ samples: UnsafeMutablePointer<Float>, count: Int, rate: Double) {
        // Room to look a little before the start and past the end, where the loop goes on.
        let margin = Int(rate * wobble * 1.1) + 2
        guard count > margin else { return }
        let whole = UnsafeBufferPointer(start: samples, count: count)
        let source = Array(whole.suffix(margin)) + Array(whole) + Array(whole.prefix(margin + 1))
        let seconds = Double(count) / rate, turn = 2 * Double.pi / Double(count)
        let slow = max(1, (seconds * 0.55).rounded()) * turn, fast = max(1, (seconds * 5.3).rounded()) * turn
        func offset(_ frame: Int) -> Double { rate * wobble * (sin(slow * Double(frame)) + 0.04 * sin(fast * Double(frame))) }
        // The speed hardly changes in 64 samples, so a straight line between is enough.
        let step = 64
        var positions = [Float](repeating: 0, count: step)
        source.withUnsafeBufferPointer { source in
            for start in stride(from: 0, to: count, by: step) {
                let length = min(step, count - start)
                var from = Float(Double(margin) + offset(start))
                var advance = Float(1 + (offset(start + step) - offset(start)) / Double(step))
                vDSP_vramp(&from, &advance, &positions, 1, vDSP_Length(length))
                vDSP_vlint(source.baseAddress! + start, positions, 1, samples + start, 1, vDSP_Length(length), vDSP_Length(2 * margin + step))
            }
        }
    }

    /// Hiss, and small ticks now and then. The same every time, from a plain generator of its own.
    private func addCrackle(_ channels: UnsafePointer<UnsafeMutablePointer<Float>>, channelCount: Int, count: Int, rate: Double) {
        var state: UInt32 = 2_463_534_242
        func random() -> Float {
            state ^= state << 13; state ^= state >> 17; state ^= state << 5
            return Float(state >> 8) / Float(1 << 24)
        }
        // Three seconds of hiss, over and over: too soft and even to notice.
        var last: Float = 0
        let hiss = (0..<min(count, Int(rate * 3))).map { _ in
            last += ((random() - 0.5) - last) * 0.3
            return last * 0.008 * crackle
        }
        for start in stride(from: 0, to: count, by: hiss.count) {
            let length = vDSP_Length(min(hiss.count, count - start))
            for channel in 0..<channelCount { vDSP_vadd(channels[channel] + start, 1, hiss, 1, channels[channel] + start, 1, length) }
        }
        for _ in 0..<Int(Double(count) / rate * 9) {
            let start = Int(random() * Float(count - 1)), side = random(), size = random()
            // Most are tiny, a few aren't.
            let level = (0.006 + 0.04 * size * size * size) * crackle, length = 20 + Int(random() * 60)
            for i in 0..<length {
                let value = (random() - 0.5) * 2 * level * (1 - Float(i) / Float(length))
                for channel in 0..<channelCount { channels[channel][(start + i) % count] += value * (channel == 0 ? 1 - side * 0.7 : 0.3 + side * 0.7) }
            }
        }
    }
}
