import Foundation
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
    @ObservationIgnored private var echoed: [UInt8: (sink: any NoteSink, note: UInt8)] = [:]
    /// The sink that has the pedal down, so it comes up there whatever changes meanwhile.
    @ObservationIgnored private var pedalled: (any NoteSink)?
    @ObservationIgnored private let drumKit = DrumKitSink()
    @ObservationIgnored private let drumChannel: DrumChannelSink
    @ObservationIgnored private weak var input: InputHub?
    /// The pads on screen, latest last: a new screen appears before the old one is gone.
    @ObservationIgnored private var pads: [(owner: UUID, layout: PadLayout)] = []
    private(set) var drumProblem: String?
    @ObservationIgnored private var applied: PracticeSettings?

    init(settings: SettingsStore, input: InputHub) {
        self.settings = settings
        self.input = input
        drumChannel = DrumChannelSink(midiOut)
        input.onEvent = { [weak self] event in self?.echo(event) }
        input.onPedal = { [weak self] event, value in self?.echoPedal(value, from: event.source) }
        input.shouldDropPedal = { [weak self] event in self?.loopback.shouldSuppress(event) ?? false }
        input.shouldDrop = { [weak self] event in self?.loopback.shouldSuppress(event) ?? false }
        midiOut.onSent = { [weak self] kind, note in self?.loopback.recordSent(kind, note: note) }
        midiOut.onSentPedal = { [weak self] value in self?.loopback.recordSent(pedal: value) }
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
        drumKit.volume = value.volume
        prepareDrums()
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

    // MARK: Drums

    /// While a screen has pads, the Mac's keys are pads and hits sound the kit. Nil when it's gone.
    func usePads(_ layout: PadLayout?, owner: UUID) {
        let index = pads.firstIndex { $0.owner == owner }
        switch (index, layout) {
        case (let index?, let layout?): pads[index].layout = layout
        case (let index?, nil): pads.remove(at: index)
        case (nil, let layout?): pads.append((owner, layout))
        case (nil, nil): return
        }
        input?.musicalTyping.pads = pads.last?.layout
        prepareDrums()
    }

    private func prepareDrums() {
        let output = settings.value.soundOutput
        if pads.isEmpty || output == .off || output == .midiOutput { drumKit.stop() } else { drumKit.start() }
        if drumProblem != drumKit.problem { drumProblem = drumKit.problem }
    }

    private var drumSink: (any NoteSink)? {
        switch settings.value.soundOutput {
        case .off: nil
        case .builtInPiano, .audioUnit: drumKit
        case .midiOutput: drumChannel
        }
    }

    func playDrum(_ piece: DrumPiece) {
        guard let sink = drumSink else { return }
        let note = UInt8(piece.note)
        sink.noteOn(note, velocity: 90)
        Task {
            try? await Task.sleep(for: .milliseconds(80))
            sink.noteOff(note)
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

    private func echoPedal(_ value: UInt8, from source: NoteSource) {
        let wanted = value > 0 && pads.isEmpty && PlaybackPolicy.shouldEcho(from: source, settings: settings.value) ? sink : nil
        if let pedalled, pedalled !== wanted { pedalled.sustain(0) }
        wanted?.sustain(value)
        pedalled = wanted
    }

    private func echo(_ event: NoteEvent) {
        switch event.kind {
        case .on:
            if let layout = pads.last?.layout {
                guard PlaybackPolicy.shouldSoundPad(event, settings: settings.value), let sink = drumSink,
                      let note = layout.piece(for: Int(event.midiNote))?.note else { return }
                sink.noteOn(UInt8(note), velocity: event.velocity)
                echoed[event.midiNote] = (sink, UInt8(note))
                return
            }
            updateMIDIEchoHint(for: event)
            guard PlaybackPolicy.shouldEcho(event, settings: settings.value), let sink else { return }
            sink.noteOn(event.midiNote, velocity: event.velocity)
            echoed[event.midiNote] = (sink, event.midiNote)
        case .off:
            if let (sink, note) = echoed.removeValue(forKey: event.midiNote) { sink.noteOff(note) }
        }
    }
}
