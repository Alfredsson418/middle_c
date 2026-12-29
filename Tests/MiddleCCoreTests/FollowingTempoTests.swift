import Foundation
import Testing
@testable import MiddleCCore

@Suite("A tempo that follows the player")
struct FollowingTempoTests {
    @Test("Up after a clean round, down after two hard ones, and otherwise as it was")
    func follows() {
        var tempo = FollowingTempo(bpm: 72, in: 50...120)
        tempo.roundEnded(share: 1, isClean: true)
        #expect(tempo.bpm == 76 && tempo.change == .faster)
        tempo.roundEnded(share: 0.9, isClean: false)
        #expect(tempo.bpm == 76 && tempo.change == nil)
        tempo.roundEnded(share: 0.3, isClean: false)
        #expect(tempo.bpm == 76 && tempo.change == nil)
        tempo.roundEnded(share: 0.3, isClean: false)
        #expect(tempo.bpm == 72 && tempo.change == .slower)
        // It takes two again.
        tempo.roundEnded(share: 0.3, isClean: false)
        #expect(tempo.bpm == 72)
        // A better round in between, and the count starts over.
        tempo.roundEnded(share: 0.8, isClean: false)
        tempo.roundEnded(share: 0.3, isClean: false)
        #expect(tempo.bpm == 72)
    }

    @Test("It stays within its range, and doesn't claim to change there")
    func range() {
        var fast = FollowingTempo(bpm: 118, in: 50...120)
        fast.roundEnded(share: 1, isClean: true)
        #expect(fast.bpm == 120 && fast.change == .faster)
        fast.roundEnded(share: 1, isClean: true)
        #expect(fast.bpm == 120 && fast.change == nil && fast.choices.isEmpty)
        var slow = FollowingTempo(bpm: 50, in: 50...120)
        for _ in 0..<4 { slow.roundEnded(share: 0, isClean: false) }
        #expect(slow.bpm == 50 && slow.change == nil)
        #expect(FollowingTempo(bpm: 300, in: 50...120).bpm == 120)
    }

    @Test("Whatever it goes to was among the choices before")
    func choices() {
        var rng = SeededRandomNumberGenerator(seed: 4)
        var tempo = FollowingTempo(bpm: 60, in: 50...76)
        for _ in 0..<200 {
            let before = tempo.bpm, choices = tempo.choices, share = Double.random(in: 0...1, using: &rng)
            tempo.roundEnded(share: share, isClean: share > 0.7)
            #expect(tempo.bpm == before || choices.contains(tempo.bpm))
        }
    }
}
