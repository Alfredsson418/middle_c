/// Logic Pro-style Musical Typing as a pure state machine.
///
/// Keys are identified by hardware `keyCode` (physical position, as `kVK_ANSI_*` names them), not by
/// characters, so the layout works the same on every keyboard layout, as in Logic. White keys
/// `A S D F G H J K L ;` start at C, black keys are `W E  T Y U  O P`, `Z`/`X` shift the octave.
///
/// It remembers which note each held key produced, so a key released after an octave shift turns off the
/// note it actually started.
public struct MusicalTypingKeyboard: Sendable, Equatable {
    public enum Output: Sendable, Equatable {
        case noteOn(UInt8)
        case noteOff(UInt8)
        case octaveChanged(Int)
    }

    /// Lowest key (A) plays MIDI 60 at shift 0, the same default as Logic.
    public static let baseNote = 60
    public static let octaveShiftRange = -4...3

    /// Semitone offset from the A key's C, keyed by hardware keyCode.
    public static let noteKeys: [UInt16: Int] = [
        0x00: 0,   // A  C
        0x0D: 1,   // W  C#
        0x01: 2,   // S  D
        0x0E: 3,   // E  D#
        0x02: 4,   // D  E
        0x03: 5,   // F  F
        0x11: 6,   // T  F#
        0x05: 7,   // G  G
        0x10: 8,   // Y  G#
        0x04: 9,   // H  A
        0x20: 10,  // U  A#
        0x26: 11,  // J  B
        0x28: 12,  // K  C
        0x1F: 13,  // O  C#
        0x25: 14,  // L  D
        0x23: 15,  // P  D#
        0x29: 16,  // ;  E
    ]
    public static let octaveDownKey: UInt16 = 0x06  // Z
    public static let octaveUpKey: UInt16 = 0x07    // X

    /// Key-cap text for the note keys, for drawing on the on-screen piano. US-layout legends: Logic shows
    /// the same letters whatever the layout, because the mapping is by position.
    public static let keyCapLabels: [UInt16: String] = [
        0x00: "A", 0x0D: "W", 0x01: "S", 0x0E: "E", 0x02: "D", 0x03: "F", 0x11: "T", 0x05: "G",
        0x10: "Y", 0x04: "H", 0x20: "U", 0x26: "J", 0x28: "K", 0x1F: "O", 0x25: "L", 0x23: "P", 0x29: ";",
    ]

    /// MIDI note → key-cap label at the current octave, for the notes Musical Typing can play right now.
    public var noteLabels: [UInt8: String] {
        var labels: [UInt8: String] = [:]
        for (keyCode, label) in Self.keyCapLabels {
            if let note = note(forKeyCode: keyCode) { labels[note] = label }
        }
        return labels
    }

    /// The MIDI notes Musical Typing currently covers.
    public var playableRange: ClosedRange<Int> {
        lowestNote...(lowestNote + (Self.noteKeys.values.max() ?? 0))
    }

    public private(set) var octaveShift: Int
    private var held: [UInt16: UInt8] = [:]

    public init(octaveShift: Int = 0) {
        self.octaveShift = octaveShift.clamped(to: Self.octaveShiftRange)
    }

    /// MIDI note the A key plays at the current octave.
    public var lowestNote: Int { Self.baseNote + 12 * octaveShift }

    /// Whether the key code means anything to Musical Typing (used to decide whether to consume the event).
    public static func handles(keyCode: UInt16) -> Bool {
        noteKeys[keyCode] != nil || keyCode == octaveDownKey || keyCode == octaveUpKey
    }

    /// The note a key would play right now, ignoring held state.
    public func note(forKeyCode keyCode: UInt16) -> UInt8? {
        guard let offset = Self.noteKeys[keyCode] else { return nil }
        let note = lowestNote + offset
        return (0...127).contains(note) ? UInt8(note) : nil
    }

    public mutating func keyDown(_ keyCode: UInt16) -> Output? {
        switch keyCode {
        case Self.octaveDownKey: return shiftOctave(by: -1)
        case Self.octaveUpKey: return shiftOctave(by: 1)
        default:
            guard held[keyCode] == nil, let note = note(forKeyCode: keyCode) else { return nil }
            held[keyCode] = note
            return .noteOn(note)
        }
    }

    public mutating func keyUp(_ keyCode: UInt16) -> Output? {
        guard let note = held.removeValue(forKey: keyCode) else { return nil }
        return .noteOff(note)
    }

    /// Releases all held notes, e.g. when the window loses focus and key-ups would be missed.
    public mutating func releaseAll() -> [Output] {
        defer { held.removeAll() }
        return held.values.sorted().map { .noteOff($0) }
    }

    private mutating func shiftOctave(by delta: Int) -> Output? {
        let next = (octaveShift + delta).clamped(to: Self.octaveShiftRange)
        guard next != octaveShift else { return nil }
        octaveShift = next
        return .octaveChanged(next)
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
