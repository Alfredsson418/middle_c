/// Something that produces notes, and maybe pedal events: CoreMIDI, Musical Typing, or a fake source.
///
/// Each source owns a single-consumer `AsyncStream`. Use `mergeInputStreams(_:)` to combine sources.
/// Sources are `@MainActor` because they own UI-facing state (device list, octave). Producers that run on
/// other threads (CoreMIDI) yield to the `Sendable` continuation directly and never touch that state.
@MainActor
public protocol NoteInputSource: AnyObject {
    var events: AsyncStream<InputEvent> { get }
    func start() throws
    func stop()
}
