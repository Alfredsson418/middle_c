import Testing
@testable import MiddleCCore

@Suite("UMP parsing (MIDI 1.0 protocol)")
struct UMPParserTests {
    /// Builds a MIDI 1.0 channel voice UMP word (message type 0x2, group 0).
    func word(status: UInt32, channel: UInt32 = 0, data1: UInt32, data2: UInt32) -> UInt32 {
        (0x2 << 28) | (status << 20) | (channel << 16) | (data1 << 8) | data2
    }

    @Test func noteOn() {
        let m = UMPParser.noteMessage(from: word(status: 0x9, channel: 3, data1: 60, data2: 100))
        #expect(m == .init(kind: .on, channel: 3, note: 60, velocity: 100))
    }

    @Test("Note-on with velocity 0 is a note-off")
    func noteOnZeroVelocity() {
        #expect(UMPParser.noteMessage(from: word(status: 0x9, data1: 60, data2: 0))?.kind == .off)
    }

    @Test func noteOff() {
        #expect(UMPParser.noteMessage(from: word(status: 0x8, data1: 64, data2: 40))?.kind == .off)
    }

    @Test("A pedal is not a note")
    func ignoresControlChange() {
        #expect(UMPParser.noteMessage(from: word(status: 0xB, data1: 64, data2: 127)) == nil)  // sustain pedal
    }

    @Test("Multi-word messages are skipped by size, not misread as notes")
    func skipsMultiWord() {
        // A 2-word SysEx7 UMP whose second word happens to look like a note-on.
        let sysex: UInt32 = 0x3000_0000
        let fakeNote = word(status: 0x9, data1: 1, data2: 1)
        let realNote = word(status: 0x9, data1: 67, data2: 80)
        let messages = UMPParser.messages(in: [sysex, fakeNote, realNote])
        #expect(messages == [.note(.init(kind: .on, channel: 0, note: 67, velocity: 80))])
    }

    @Test func truncatedPacketDoesNotCrash() {
        #expect(UMPParser.messages(in: [UInt32(0x5000_0000)]).isEmpty)
    }
}
