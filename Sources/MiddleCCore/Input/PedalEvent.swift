/// The sustain pedal moved. Notes and pedal share one stream, as their order matters: a chord is often caught by the pedal only
/// moments after the one before was let go.
public struct PedalEvent: Sendable, Hashable {
    /// 0 (up) to 127 (all the way down). Many pedals only send those two; others everything between, for half-pedalling.
    public let value: UInt8
    public let timestamp: ContinuousClock.Instant
    public let source: NoteSource

    public init(value: UInt8, timestamp: ContinuousClock.Instant = .now, source: NoteSource) {
        self.value = value
        self.timestamp = timestamp
        self.source = source
    }

    public var isDown: Bool { Self.isDown(value) }

    /// From 64, says the MIDI standard.
    public static func isDown(_ value: UInt8) -> Bool { value >= 64 }
}

/// What an input source sends.
public enum InputEvent: Sendable, Hashable {
    case note(NoteEvent)
    case pedal(PedalEvent)

    public var note: NoteEvent? {
        if case .note(let event) = self { event } else { nil }
    }
}

/// How far down the pedal is, over all keyboards: the deepest one counts.
public struct PedalState: Sendable, Equatable {
    private var values: [NoteSource: UInt8] = [:]

    public init() {}

    public var value: UInt8 { values.values.max() ?? 0 }
    public var isDown: Bool { PedalEvent.isDown(value) }

    /// Whether that changed anything.
    @discardableResult
    public mutating func update(_ event: PedalEvent) -> Bool {
        let before = value
        values[event.source] = event.value == 0 ? nil : event.value
        return value != before
    }
}
