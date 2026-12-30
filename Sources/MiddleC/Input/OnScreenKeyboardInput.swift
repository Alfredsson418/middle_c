import AppKit
import MiddleCCore

/// Note input from clicking the on-screen piano (`PianoKeyboardView`). Every visible keyboard shares this one
/// source, so a press on any of them reaches the quiz and the Input Monitor like a MIDI key would.
@MainActor
final class OnScreenKeyboardInput: NoteInputSource {
    let events: AsyncStream<InputEvent>
    private let continuation: AsyncStream<InputEvent>.Continuation
    private var pointer = PointerKeyboard()

    init() {
        (events, continuation) = AsyncStream.makeStream(of: InputEvent.self)
    }

    func start() {}

    func stop() {
        release()
        continuation.finish()
    }

    /// The pointer is down over `note` (nil: off the keys), at `yFraction` down the key.
    func drag(to note: UInt8?, yFraction: Double) {
        emit(pointer.drag(to: note, velocity: PointerKeyboard.velocity(forYFraction: yFraction)))
    }

    func release() {
        emit(pointer.release())
    }

    private func emit(_ outputs: [PointerKeyboard.Output]) {
        // SwiftUI doesn't pass the mouse event on, but it is the one being handled.
        let time = NSApp.currentEvent?.pressTime ?? .now
        for output in outputs {
            switch output {
            case .noteOn(let note, let velocity):
                continuation.yield(.note(NoteEvent(kind: .on, midiNote: note, velocity: velocity, timestamp: time,
                                             source: .onScreen)))
            case .noteOff(let note):
                continuation.yield(.note(NoteEvent(kind: .off, midiNote: note, velocity: 0, timestamp: time, source: .onScreen)))
            }
        }
    }
}
