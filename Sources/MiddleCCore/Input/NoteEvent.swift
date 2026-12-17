/// Where a note event came from.
public enum NoteSource: Sendable, Hashable {
    /// A CoreMIDI source endpoint (`MIDIEndpointRef`, which is a `UInt32`).
    case midi(endpoint: UInt32)
    case musicalTyping
    /// Clicking the on-screen piano.
    case onScreen
    /// Fake input for debug mode and tests.
    case debug

    public var isMIDI: Bool {
        if case .midi = self { true } else { false }
    }
}

/// One note-on or note-off, normalised across all input sources.
///
/// `timestamp` is taken on arrival from `ContinuousClock`. MIDI host timestamps would be a few hundred
/// microseconds more accurate, which doesn't matter for human response times, and one clock for every
/// source keeps the comparison simple.
public struct NoteEvent: Sendable, Hashable {
    public enum Kind: Sendable, Hashable { case on, off }

    public let kind: Kind
    public let midiNote: UInt8
    public let velocity: UInt8
    public let timestamp: ContinuousClock.Instant
    public let source: NoteSource

    public init(
        kind: Kind,
        midiNote: UInt8,
        velocity: UInt8,
        timestamp: ContinuousClock.Instant = .now,
        source: NoteSource
    ) {
        self.kind = kind
        self.midiNote = midiNote
        self.velocity = velocity
        self.timestamp = timestamp
        self.source = source
    }

    public var isNoteOn: Bool { kind == .on }
}
