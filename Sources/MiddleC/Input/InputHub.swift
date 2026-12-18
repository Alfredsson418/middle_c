import Foundation
import MiddleCCore
import Observation

/// Owns all input sources, merges them into one stream and tracks what is currently held.
///
/// Practice modes subscribe with `addEventHandler` (each ignores input while its screen is hidden). Handlers get note-offs too: chord answers
/// are judged on release.
@MainActor
@Observable
final class InputHub {
    struct LogEntry: Identifiable {
        let id: Int
        let event: NoteEvent
        let receivedAt: Date
    }

    let midi = CoreMIDIInput()
    let musicalTyping = MusicalTypingInput()
    let onScreen = OnScreenKeyboardInput()
    /// Present only in debug mode (`--debug` or `MIDDLEC_DEBUG=1`).
    let fake: FakeInputSource?

    private(set) var heldNotes: Set<UInt8> = []
    /// The most recent note-on from any source.
    private(set) var lastNoteOn: NoteEvent?
    private(set) var log: [LogEntry] = []
    private(set) var startError: String?

    @ObservationIgnored private var eventHandlers: [(NoteEvent) -> Void] = []
    /// Every event that gets through, note-offs included (for echoing input as sound).
    @ObservationIgnored var onEvent: ((NoteEvent) -> Void)?
    /// Drops an event before anything sees it: our own MIDI output looping back in.
    @ObservationIgnored var shouldDrop: ((NoteEvent) -> Bool)?
    @ObservationIgnored private var consumer: Task<Void, Never>?
    @ObservationIgnored private var nextLogID = 0
    private let logLimit = 200

    init(debug: Bool) {
        fake = debug ? FakeInputSource() : nil
    }

    func start() {
        guard consumer == nil else { return }
        var sources: [any NoteInputSource] = [midi, musicalTyping, onScreen]
        if let fake { sources.append(fake) }
        for source in sources {
            do { try source.start() } catch { startError = String(describing: error) }
        }
        let merged = mergeNoteStreams(sources.map(\.events))
        consumer = Task { [weak self] in
            for await event in merged {
                self?.receive(event)
            }
        }
    }

    /// Every event that gets through, note-ons and note-offs (chord answers are judged on release).
    func addEventHandler(_ handler: @escaping (NoteEvent) -> Void) {
        eventHandlers.append(handler)
    }

    func clearLog() { log.removeAll() }

    func sourceName(for source: NoteSource) -> String {
        switch source {
        case .midi(let endpoint): midi.name(for: endpoint) ?? "MIDI"
        case .musicalTyping: "Musical Typing"
        case .onScreen: "On-Screen Keyboard"
        case .debug: "Debug"
        }
    }

    private func receive(_ event: NoteEvent) {
        if shouldDrop?(event) == true { return }
        switch event.kind {
        case .on:
            heldNotes.insert(event.midiNote)
            lastNoteOn = event
        case .off: heldNotes.remove(event.midiNote)
        }
        log.insert(LogEntry(id: nextLogID, event: event, receivedAt: .now), at: 0)
        nextLogID += 1
        if log.count > logLimit { log.removeLast(log.count - logLimit) }
        onEvent?(event)
        eventHandlers.forEach { $0(event) }
    }
}
