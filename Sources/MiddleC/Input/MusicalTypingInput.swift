import AppKit
import MiddleCCore
import Observation

/// Mac keyboard as a piano, using Logic's Musical Typing layout (see `MusicalTypingKeyboard`).
///
/// Uses a *local* NSEvent monitor: it only sees events going to this app's windows, needs no
/// accessibility permission, and can consume handled keys so they don't beep.
@MainActor
@Observable
final class MusicalTypingInput: NoteInputSource {
    private(set) var keyboard = MusicalTypingKeyboard()
    var isEnabled = true
    /// Set while a screen has pads: the keys are then a 4×4 block (`PadTypingKeyboard`) instead of a piano.
    var pads: PadLayout? {
        didSet {
            guard pads != oldValue else { return }
            releaseAll()
            padKeyboard = pads.map(PadTypingKeyboard.init)
        }
    }
    @ObservationIgnored private var padKeyboard: PadTypingKeyboard?

    @ObservationIgnored let events: AsyncStream<InputEvent>
    @ObservationIgnored private let continuation: AsyncStream<InputEvent>.Continuation
    @ObservationIgnored private var monitor: Any?
    /// ⇧ is held, as the sustain pedal.
    @ObservationIgnored private var isPedalDown = false
    @ObservationIgnored private var resignObserver: NSObjectProtocol?

    init() {
        (events, continuation) = AsyncStream.makeStream(of: InputEvent.self)
    }

    func start() {
        guard monitor == nil else { return }
        // Local monitors are always called on the main thread, but the SDK doesn't mark the handler
        // @MainActor, so assert it. Only a Bool crosses back: NSEvent isn't Sendable.
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .keyUp, .flagsChanged]) { [weak self] event in
            let consumed = MainActor.assumeIsolated { self?.handle(event) ?? false }
            return consumed ? nil : event
        }
        // Key-ups are lost when the app is deactivated mid-press, so release everything held.
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didResignActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.releaseAll() }
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        if let resignObserver { NotificationCenter.default.removeObserver(resignObserver) }
        monitor = nil
        resignObserver = nil
        releaseAll()
    }

    /// Returns true if the event was handled and should be consumed.
    private func handle(_ event: NSEvent) -> Bool {
        if event.type == .flagsChanged {
            pedal(event)
            return false
        }
        let isOurs = padKeyboard == nil ? MusicalTypingKeyboard.handles(keyCode: event.keyCode) : PadTypingKeyboard.keyPads[event.keyCode] != nil
        guard isEnabled, isOurs else { return false }
        // Let shortcuts (⌘Q, ⌃⌘F, …) through untouched.
        guard event.modifierFlags.intersection([.command, .control, .option]).isEmpty else { return false }
        // Never type notes while editing text. SwiftUI's TextField is backed by an NSText field editor.
        if let responder = event.window?.firstResponder as? NSText, responder.isEditable { return false }

        switch event.type {
        case .keyDown:
            if event.isARepeat { return true }  // swallow repeats so they neither play nor beep
            if let output = padKeyboard == nil ? keyboard.keyDown(event.keyCode) : padKeyboard?.keyDown(event.keyCode) { emit(output, at: event.pressTime) }
        case .keyUp:
            if let output = padKeyboard == nil ? keyboard.keyUp(event.keyCode) : padKeyboard?.keyUp(event.keyCode) { emit(output, at: event.pressTime) }
        default:
            return false
        }
        return true
    }

    /// ⇧ is the sustain pedal, but not in a shortcut or a text field.
    private func pedal(_ event: NSEvent) {
        let isEditing = (event.window?.firstResponder as? NSText)?.isEditable ?? false
        let isDown = isEnabled && padKeyboard == nil && !isEditing
            && event.modifierFlags.intersection([.shift, .command, .control, .option]) == .shift
        setPedal(isDown, at: event.pressTime)
    }

    private func setPedal(_ isDown: Bool, at time: ContinuousClock.Instant = .now) {
        guard isDown != isPedalDown else { return }
        isPedalDown = isDown
        continuation.yield(.pedal(PedalEvent(value: isDown ? 127 : 0, timestamp: time, source: .musicalTyping)))
    }

    private func releaseAll() {
        setPedal(false)
        for output in keyboard.releaseAll() + (padKeyboard?.releaseAll() ?? []) { emit(output) }
    }

    private func emit(_ output: MusicalTypingKeyboard.Output, at time: ContinuousClock.Instant = .now) {
        switch output {
        case .noteOn(let note):
            continuation.yield(.note(NoteEvent(kind: .on, midiNote: note, velocity: 100, timestamp: time, source: .musicalTyping)))
        case .noteOff(let note):
            continuation.yield(.note(NoteEvent(kind: .off, midiNote: note, velocity: 0, timestamp: time, source: .musicalTyping)))
        case .octaveChanged:
            break  // `keyboard` is observable; the UI updates itself
        }
    }
}

extension NSEvent {
    /// When the key or button went down or up, on the clock note events use. (`timestamp` counts from startup, like
    /// `systemUptime`.)
    var pressTime: ContinuousClock.Instant {
        NoteEvent.time(secondsBeforeArrival: ProcessInfo.processInfo.systemUptime - timestamp, arrival: .now)
    }
}
