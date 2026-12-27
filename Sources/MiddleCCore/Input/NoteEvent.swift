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
/// `timestamp` is when the key was pressed, on `ContinuousClock` whatever the source: sources convert the system's own
/// timestamp (CoreMIDI's or NSEvent's) with `time(secondsBeforeArrival:arrival:)`. Rhythm is judged against it, so a
/// busy main thread mustn't make a note look late.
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

    /// When an event happened, from how long before its arrival the system stamped it. Stamps in the future or more
    /// than a second old aren't believable (some devices send none, or their own clock): those count as on arrival.
    public static func time(secondsBeforeArrival age: Double, arrival: ContinuousClock.Instant) -> ContinuousClock.Instant {
        (0...1).contains(age) ? arrival - .seconds(age) : arrival
    }
}
