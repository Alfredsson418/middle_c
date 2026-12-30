/// Fake input for debug mode and tests: lets you drive the app without hardware.
@MainActor
public final class FakeInputSource: NoteInputSource {
    public let events: AsyncStream<InputEvent>
    private let continuation: AsyncStream<InputEvent>.Continuation

    public init() {
        (events, continuation) = AsyncStream.makeStream(of: InputEvent.self)
    }

    public func start() {}

    public func stop() {
        continuation.finish()
    }

    public func send(_ event: NoteEvent) {
        continuation.yield(.note(event))
    }

    public func pedal(_ value: UInt8) {
        continuation.yield(.pedal(PedalEvent(value: value, source: .debug)))
    }

    /// A note-on immediately followed by its note-off.
    public func tap(_ note: UInt8, velocity: UInt8 = 100) {
        send(NoteEvent(kind: .on, midiNote: note, velocity: velocity, source: .debug))
        send(NoteEvent(kind: .off, midiNote: note, velocity: 0, source: .debug))
    }

    /// Several notes pressed together, then released together.
    public func chord(_ notes: [UInt8], velocity: UInt8 = 100) {
        for note in notes { send(NoteEvent(kind: .on, midiNote: note, velocity: velocity, source: .debug)) }
        for note in notes { send(NoteEvent(kind: .off, midiNote: note, velocity: 0, source: .debug)) }
    }
}
