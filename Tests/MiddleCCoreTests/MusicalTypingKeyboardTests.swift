import Testing
@testable import MiddleCCore

@Suite("Musical Typing")
struct MusicalTypingKeyboardTests {
    // Hardware key codes (kVK_ANSI_*)
    let a: UInt16 = 0x00, w: UInt16 = 0x0D, s: UInt16 = 0x01, j: UInt16 = 0x26
    let k: UInt16 = 0x28, semicolon: UInt16 = 0x29, z: UInt16 = 0x06, x: UInt16 = 0x07

    @Test("Layout matches Logic: A = C, W = C#, J = B, K = next C, ; = E")
    func layout() {
        let kb = MusicalTypingKeyboard()
        #expect(kb.note(forKeyCode: a) == 60)
        #expect(kb.note(forKeyCode: w) == 61)
        #expect(kb.note(forKeyCode: s) == 62)
        #expect(kb.note(forKeyCode: j) == 71)
        #expect(kb.note(forKeyCode: k) == 72)
        #expect(kb.note(forKeyCode: semicolon) == 76)
    }

    @Test("All 17 note keys map to distinct consecutive semitones")
    func chromaticAndComplete() {
        let offsets = MusicalTypingKeyboard.noteKeys.values.sorted()
        #expect(offsets == Array(0...16))
    }

    @Test("Z and X shift octave, notes follow")
    func octaveShift() {
        var kb = MusicalTypingKeyboard()
        #expect(kb.keyDown(z) == .octaveChanged(-1))
        #expect(kb.note(forKeyCode: a) == 48)
        #expect(kb.keyDown(x) == .octaveChanged(0))
        #expect(kb.keyDown(x) == .octaveChanged(1))
        #expect(kb.keyDown(a) == .noteOn(72))
    }

    @Test("Octave shift is clamped at the range ends")
    func octaveClamp() {
        var kb = MusicalTypingKeyboard()
        for _ in 0..<10 { _ = kb.keyDown(z) }
        #expect(kb.octaveShift == MusicalTypingKeyboard.octaveShiftRange.lowerBound)
        #expect(kb.keyDown(z) == nil)
        for _ in 0..<20 { _ = kb.keyDown(x) }
        #expect(kb.octaveShift == MusicalTypingKeyboard.octaveShiftRange.upperBound)
        #expect(kb.keyDown(x) == nil)
    }

    @Test("Key-up releases the note that was started, even after an octave shift")
    func releaseAfterShift() {
        var kb = MusicalTypingKeyboard()
        #expect(kb.keyDown(a) == .noteOn(60))
        _ = kb.keyDown(x)
        #expect(kb.keyUp(a) == .noteOff(60))
        #expect(kb.keyDown(a) == .noteOn(72))
    }

    @Test("A second key-down without key-up doesn't retrigger")
    func noDoubleTrigger() {
        var kb = MusicalTypingKeyboard()
        #expect(kb.keyDown(a) == .noteOn(60))
        #expect(kb.keyDown(a) == nil)
        #expect(kb.keyUp(a) == .noteOff(60))
        #expect(kb.keyUp(a) == nil)
    }

    @Test("Unmapped keys do nothing")
    func unmapped() {
        var kb = MusicalTypingKeyboard()
        let r: UInt16 = 0x0F  // R: a gap in the black keys, as in Logic
        #expect(!MusicalTypingKeyboard.handles(keyCode: r))
        #expect(kb.keyDown(r) == nil)
    }

    @Test("releaseAll turns off every held note")
    func releaseAll() {
        var kb = MusicalTypingKeyboard()
        _ = kb.keyDown(a)
        _ = kb.keyDown(s)
        #expect(kb.releaseAll() == [.noteOff(60), .noteOff(62)])
        #expect(kb.keyUp(a) == nil)
    }
}
