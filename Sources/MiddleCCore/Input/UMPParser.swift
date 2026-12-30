/// Minimal Universal MIDI Packet parsing for the MIDI 1.0 protocol (`MIDIEventList` with `._1_0`).
///
/// CoreMIDI delivers MIDI 1.0 channel voice messages as one 32-bit word with message type 0x2:
/// `[mt:4][group:4][status:4][channel:4][data1:8][data2:8]`. Pure functions here so that they can be tested.
public enum UMPParser {
    public struct NoteMessage: Sendable, Hashable {
        public let kind: NoteEvent.Kind
        public let channel: UInt8
        public let note: UInt8
        public let velocity: UInt8
    }

    /// What the app listens to.
    public enum Message: Sendable, Hashable {
        case note(NoteMessage)
        /// The sustain pedal, 0…127.
        case sustain(UInt8)
    }

    /// Number of 32-bit words in a UMP, from its message type (top nibble of the first word).
    public static func wordCount(forFirstWord word: UInt32) -> Int {
        switch word >> 28 {
        case 0x0, 0x1, 0x2, 0x6, 0x7: 1
        case 0x3, 0x4, 0x8, 0x9, 0xA: 2
        case 0xB, 0xC: 3
        default: 4  // 0x5, 0xD, 0xE, 0xF
        }
    }

    /// Parses a note-on/off from a MIDI 1.0 channel voice word. A note-on with velocity 0 is a note-off.
    public static func noteMessage(from word: UInt32) -> NoteMessage? {
        guard word >> 28 == 0x2 else { return nil }
        let status = UInt8((word >> 20) & 0xF)
        let channel = UInt8((word >> 16) & 0xF)
        let note = UInt8((word >> 8) & 0x7F)
        let velocity = UInt8(word & 0x7F)
        switch status {
        case 0x9 where velocity > 0:
            return NoteMessage(kind: .on, channel: channel, note: note, velocity: velocity)
        case 0x9, 0x8:
            return NoteMessage(kind: .off, channel: channel, note: note, velocity: velocity)
        default:
            return nil
        }
    }

    /// How far down the sustain pedal is, from a MIDI 1.0 control change 64.
    public static func sustainValue(from word: UInt32) -> UInt8? {
        guard word >> 28 == 0x2, (word >> 20) & 0xF == 0xB, (word >> 8) & 0x7F == UInt32(UMPEncoder.sustainController) else { return nil }
        return UInt8(word & 0x7F)
    }

    /// Notes and pedal in a packet's words, in order, skipping other message types by their size.
    public static func messages(in words: some Collection<UInt32>) -> [Message] {
        var result: [Message] = []
        var index = words.startIndex
        while index != words.endIndex {
            let word = words[index]
            if let message = noteMessage(from: word) {
                result.append(.note(message))
            } else if let value = sustainValue(from: word) {
                result.append(.sustain(value))
            }
            let size = wordCount(forFirstWord: word)
            index = words.index(index, offsetBy: size, limitedBy: words.endIndex) ?? words.endIndex
        }
        return result
    }
}
