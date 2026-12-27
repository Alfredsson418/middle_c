import MiddleCCore
import Observation

/// Routes sound: echoes input, plays the correct note after an answer, and switches between the built-in
/// piano, an Audio Unit instrument, and MIDI output as settings change.
@MainActor
@Observable
final class SoundController {
    private(set) var isLoading = false
    private(set) var loadProblem: String?
    private var midiEchoHintPending = false

    @ObservationIgnored let audio = AudioEngineSink()
    @ObservationIgnored let midiOut = MIDIOutputSink()
    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private var loopback = LoopbackGuard()
    /// Which sink each echoed note went to, so its note-off follows even if the output changes meanwhile.
    @ObservationIgnored private var echoed: [UInt8: any NoteSink] = [:]
    @ObservationIgnored private var applied: PracticeSettings?

    init(settings: SettingsStore, input: InputHub) {
        self.settings = settings
        input.onEvent = { [weak self] event in self?.echo(event) }
        input.shouldDrop = { [weak self] event in self?.loopback.shouldSuppress(event) ?? false }
        midiOut.onSent = { [weak self] kind, note in self?.loopback.recordSent(kind, note: note) }
        midiOut.onVirtualSourceCreated = { [weak input] endpoint in input?.midi.exclude(endpoint) }
    }

    var problem: String? { loadProblem ?? midiOut.problem }

    /// The one-time offer to play the MIDI keyboard's notes through the app.
    var showsMIDIEchoHint: Bool { midiEchoHintPending && PlaybackPolicy.canOfferMIDIEcho(settings.value) }

    func answerMIDIEchoHint(turnOn: Bool) {
        midiEchoHintPending = false
        if turnOn { settings.value.echoMIDIInput = true }
    }

    private var sink: (any NoteSink)? {
        switch settings.value.soundOutput {
        case .off: nil
        case .builtInPiano, .audioUnit: audio
        case .midiOutput: midiOut
        }
    }

    /// Applies sound settings. Cheap when nothing sound-related changed.
    func apply(_ value: PracticeSettings) async {
        defer { applied = value }
        audio.volume = value.volume
        midiOut.channel = UInt8(value.midiChannel - 1)
        if midiOut.target != value.midiOutputTarget {
            midiOut.allNotesOff()
            midiOut.target = value.midiOutputTarget
            if value.soundOutput == .midiOutput { midiOut.prepare() }
        }
        guard applied?.soundOutput != value.soundOutput || applied?.audioUnit != value.audioUnit || applied == nil
        else { return }

        loadProblem = nil
        switch value.soundOutput {
        case .off:
            audio.suspend()
            midiOut.allNotesOff()
        case .midiOutput:
            audio.suspend()
            midiOut.prepare()
        case .builtInPiano:
            midiOut.allNotesOff()
            do { try audio.loadBuiltInPiano() } catch { loadProblem = "Couldn't load the built-in piano: \(error.localizedDescription)" }
        case .audioUnit:
            midiOut.allNotesOff()
            guard let id = value.audioUnit else {
                loadProblem = "Choose an instrument."
                return
            }
            isLoading = true
            defer { isLoading = false }
            do {
                try await audio.loadAudioUnit(id)
            } catch {
                loadProblem = "Couldn't load \(id.name): \(error.localizedDescription)"
            }
        }
    }

    /// Plays the correct note after an answer, if the settings ask for it. Delayed slightly so it doesn't
    /// collide with the echo of the key just played.
    func playTargetIfNeeded<Item>(after attempt: Quiz<Item>.Attempt) {
        guard PlaybackPolicy.shouldPlayTarget(after: attempt, settings: settings.value),
              let note = attempt.item.pitch.midiNote else { return }
        play(note, after: .milliseconds(attempt.isCorrect ? 0 : 350))
    }

    /// Like `playTargetIfNeeded`, for answers of several notes: plays them together, or one after another
    /// (`gap` apart) for a melodic answer.
    func playTargetIfNeeded<Item>(after attempt: Quiz<Item>.Attempt, notes: [Int], gap: Duration?) {
        guard PlaybackPolicy.shouldPlayTarget(after: attempt, settings: settings.value) else { return }
        let start = Duration.milliseconds(attempt.isCorrect ? 0 : 350)
        for (index, note) in notes.enumerated() {
            guard let midi = UInt8(exactly: note), midi < 128 else { continue }
            play(midi, after: start + (gap ?? .zero) * index)
        }
    }

    func playTestNote() {
        play(60, after: .zero)
    }

    func saveState() {
        audio.saveState()
    }

    /// True when sound is off: modes that depend on hearing a note say so.
    var isSilent: Bool { sink == nil }

    /// Cancel the task to cut the note short, or keep it from starting.
    @discardableResult
    func play(_ note: UInt8, after delay: Duration = .zero, length: Duration = .milliseconds(900)) -> Task<Void, Never>? {
        guard let sink else { return nil }
        return Task {
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            sink.noteOn(note, velocity: 90)
            try? await Task.sleep(for: length)
            sink.noteOff(note)
        }
    }

    private func updateMIDIEchoHint(for event: NoteEvent) {
        if PlaybackPolicy.shouldHintMIDIEcho(event, settings: settings.value) {
            settings.value.midiEchoHintSeen = true
            midiEchoHintPending = true
        } else if event.source.isMIDI, settings.value.echoMIDIInput, !settings.value.midiEchoHintSeen {
            // Already found the setting: don't hint if it's turned off again later.
            settings.value.midiEchoHintSeen = true
        }
    }

    private func echo(_ event: NoteEvent) {
        switch event.kind {
        case .on:
            updateMIDIEchoHint(for: event)
            guard PlaybackPolicy.shouldEcho(event, settings: settings.value), let sink else { return }
            sink.noteOn(event.midiNote, velocity: event.velocity)
            echoed[event.midiNote] = sink
        case .off:
            echoed.removeValue(forKey: event.midiNote)?.noteOff(event.midiNote)
        }
    }
}
