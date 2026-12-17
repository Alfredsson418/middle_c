import Testing
@testable import MiddleCCore

@Suite("On-screen keyboard (pointer)")
struct PointerKeyboardTests {
    @Test("Press plays, release stops")
    func pressRelease() {
        var kb = PointerKeyboard()
        #expect(kb.drag(to: 60, velocity: 90) == [.noteOn(60, velocity: 90)])
        #expect(kb.release() == [.noteOff(60)])
        #expect(kb.current == nil)
    }

    @Test("Moving within the same key does nothing")
    func sameKey() {
        var kb = PointerKeyboard()
        _ = kb.drag(to: 60, velocity: 90)
        #expect(kb.drag(to: 60, velocity: 50).isEmpty)
    }

    @Test("Dragging to another key: off for the old one, then on for the new one")
    func glissando() {
        var kb = PointerKeyboard()
        _ = kb.drag(to: 60, velocity: 90)
        #expect(kb.drag(to: 62, velocity: 80) == [.noteOff(60), .noteOn(62, velocity: 80)])
        #expect(kb.current == 62)
    }

    @Test("Dragging off the keyboard releases; back on plays again")
    func offAndBack() {
        var kb = PointerKeyboard()
        _ = kb.drag(to: 60, velocity: 90)
        #expect(kb.drag(to: nil, velocity: 0) == [.noteOff(60)])
        #expect(kb.drag(to: 64, velocity: 70) == [.noteOn(64, velocity: 70)])
    }

    @Test("Release with nothing pressed does nothing")
    func idleRelease() {
        var kb = PointerKeyboard()
        #expect(kb.release().isEmpty)
    }

    @Test("Velocity: softer at the top of the key, loudest at the front, clamped")
    func velocity() {
        #expect(PointerKeyboard.velocity(forYFraction: 0) == 30)
        #expect(PointerKeyboard.velocity(forYFraction: 1) == 127)
        #expect(PointerKeyboard.velocity(forYFraction: 0.5) > 30)
        #expect(PointerKeyboard.velocity(forYFraction: -1) == 30)
        #expect(PointerKeyboard.velocity(forYFraction: 2) == 127)
    }
}
