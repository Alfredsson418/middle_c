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
        let event: InputEvent
        let receivedAt: Date
    }

    let midi = CoreMIDIInput()
    let musicalTyping = MusicalTypingInput()
    let onScreen = OnScreenKeyboardInput()
    /// Present only in debug mode (`--debug` or `MIDDLEC_DEBUG=1`).
    let fake: FakeInputSource?

    private(set) var heldNotes: Set<UInt8> = []
    private(set) var pedal = PedalState()
    /// The most recent note-on from any source.
    private(set) var lastNoteOn: NoteEvent?
    private(set) var log: [LogEntry] = []
    private(set) var startError: String?

    /// True while the Input Monitor's window is in front: keys pressed to test a keyboard aren't answers.
    private(set) var isPracticePaused = false

    @ObservationIgnored private var eventHandlers: [(NoteEvent) -> Void] = []
    @ObservationIgnored private var pedalHandlers: [(PedalEvent) -> Void] = []
    @ObservationIgnored private var pauseHandlers: [(Bool) -> Void] = []
    /// Screens where middle C goes on, the one in front last.
    @ObservationIgnored private var goOnHandlers: [(owner: UUID, handler: (NoteEvent) -> Bool)] = []
    /// Every event that gets through, note-offs included (for echoing input as sound).
    @ObservationIgnored var onEvent: ((NoteEvent) -> Void)?
    /// The sustain pedal moved, with how far down it is now over all keyboards.
    @ObservationIgnored var onPedal: ((PedalEvent, UInt8) -> Void)?
    @ObservationIgnored var shouldDropPedal: ((PedalEvent) -> Bool)?
    /// Drops an event before anything sees it: our own MIDI output looping back in.
    @ObservationIgnored var shouldDrop: ((NoteEvent) -> Bool)?
    @ObservationIgnored private var consumer: Task<Void, Never>?
    @ObservationIgnored private var nextLogID = 0
    @ObservationIgnored private let screenWake = ScreenWake()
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
        let merged = mergeInputStreams(sources.map(\.events))
        consumer = Task { [weak self] in
            for await event in merged {
                switch event {
                case .note(let note): self?.receive(note)
                case .pedal(let pedal): self?.receive(pedal)
                }
            }
        }
    }

    /// Every event that gets through, note-ons and note-offs (chord answers are judged on release).
    func addEventHandler(_ handler: @escaping (NoteEvent) -> Void) {
        eventHandlers.append(handler)
    }

    /// The sustain pedal going down or coming up, for what's about the pedal. Other modes needn't care.
    func addPedalHandler(_ handler: @escaping (PedalEvent) -> Void) {
        pedalHandlers.append(handler)
    }

    /// Called with true when practice is paused, and false when it goes on.
    func addPauseHandler(_ handler: @escaping (Bool) -> Void) {
        pauseHandlers.append(handler)
    }

    /// Middle C works as the screen's Next button while it's in front. The handler returns whether it went on; if not, the key is
    /// played as usual.
    func beginGoingOn(_ owner: UUID, handler: @escaping (NoteEvent) -> Bool) {
        endGoingOn(owner)
        goOnHandlers.append((owner, handler))
    }

    func endGoingOn(_ owner: UUID) { goOnHandlers.removeAll { $0.owner == owner } }

    func setPracticePaused(_ paused: Bool) {
        guard paused != isPracticePaused else { return }
        isPracticePaused = paused
        pauseHandlers.forEach { $0(paused) }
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

    private func addToLog(_ event: InputEvent) {
        log.insert(LogEntry(id: nextLogID, event: event, receivedAt: .now), at: 0)
        nextLogID += 1
        if log.count > logLimit { log.removeLast(log.count - logLimit) }
    }

    /// Answers are the keys, and those are let go as usual while the pedal is down, so few modes listen for it.
    private func receive(_ event: PedalEvent) {
        if shouldDropPedal?(event) == true { return }
        let wasDown = pedal.isDown
        guard pedal.update(event) else { return }
        // Only down and up: a pedal that sends every position would fill the log.
        let hasChanged = pedal.isDown != wasDown
        if hasChanged { addToLog(.pedal(event)) }
        onPedal?(event, pedal.value)
        if hasChanged, !isPracticePaused || !pedal.isDown {
            let overall = PedalEvent(value: pedal.value, timestamp: event.timestamp, source: event.source)
            pedalHandlers.forEach { $0(overall) }
        }
    }

    private func receive(_ event: NoteEvent) {
        if shouldDrop?(event) == true { return }
        switch event.kind {
        case .on:
            heldNotes.insert(event.midiNote)
            lastNoteOn = event
            screenWake.notePlayed()
        case .off: heldNotes.remove(event.midiNote)
        }
        addToLog(.note(event))
        onEvent?(event)
        // Releases still get through, for keys that were held down when it paused.
        if isPracticePaused, event.isNoteOn { return }
        if event.isNoteOn, Int(event.midiNote) == SpelledPitch.middleC.midiNumber, goOnHandlers.last?.handler(event) == true { return }
        eventHandlers.forEach { $0(event) }
    }
}
