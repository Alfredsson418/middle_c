/// Where sound goes.
public enum SoundOutputKind: String, CaseIterable, Codable, Sendable {
    case off
    /// Apple's General MIDI piano (gs_instruments.dls), always available.
    case builtInPiano
    /// An installed Audio Unit instrument (Vital, a piano plugin, …) loaded inside the app.
    case audioUnit
    /// MIDI to Logic (any Logic instrument) or to the digital piano itself.
    case midiOutput

    public var title: String {
        switch self {
        case .off: "Off"
        case .builtInPiano: "Built-in Piano"
        case .audioUnit: "Audio Unit Instrument"
        case .midiOutput: "MIDI Output"
        }
    }
}

/// Identifies an Audio Unit by its component description. The name is kept for display when the plugin is
/// no longer installed.
public struct AudioUnitID: Codable, Sendable, Hashable {
    public var type: UInt32
    public var subtype: UInt32
    public var manufacturer: UInt32
    public var name: String

    public init(type: UInt32, subtype: UInt32, manufacturer: UInt32, name: String) {
        self.type = type
        self.subtype = subtype
        self.manufacturer = manufacturer
        self.name = name
    }

    /// Stable key, e.g. for storing plugin state: "aumu-Vita-Tyte".
    public var key: String {
        [type, subtype, manufacturer].map(Self.fourCC).joined(separator: "-")
    }

    static func fourCC(_ value: UInt32) -> String {
        String(decoding: [24, 16, 8, 0].map { UInt8((value >> $0) & 0xFF) }, as: UTF8.self)
    }
}

/// Where MIDI output goes.
public enum MIDIOutputTarget: Codable, Sendable, Hashable {
    /// A virtual MIDI source named "Middle C" that Logic (or any app) sees as an input. No IAC setup needed.
    case virtualPort
    /// An existing destination, by CoreMIDI unique ID (stable across launches); the name is for display.
    case destination(uniqueID: Int32, name: String)
}

/// When to play the correct note after an answer.
public enum TargetPlayback: String, CaseIterable, Codable, Sendable {
    case always
    /// Default: after a correct answer you've just heard the note (your piano or the echo).
    case afterMistakes
    case never

    public var title: String {
        switch self {
        case .always: "Always"
        case .afterMistakes: "After mistakes"
        case .never: "Never"
        }
    }
}

/// Decisions about what to play, kept pure so they can be tested.
public enum PlaybackPolicy {
    /// Echo an input event? MIDI keyboards make their own sound, so they're echoed only if asked.
    public static func shouldEcho(_ event: NoteEvent, settings: PracticeSettings) -> Bool {
        shouldEcho(from: event.source, settings: settings)
    }

    /// For the pedal too, which belongs to the notes of its keyboard.
    public static func shouldEcho(from source: NoteSource, settings: PracticeSettings) -> Bool {
        guard settings.soundOutput != .off else { return false }
        return source.isMIDI ? settings.echoMIDIInput : settings.echoComputerInput
    }

    /// Sound the drum kit for a hit? Most pad controllers have no sound of their own, but with MIDI output whatever listens
    /// most likely hears the controller already.
    public static func shouldSoundPad(_ event: NoteEvent, settings: PracticeSettings) -> Bool {
        guard event.source.isMIDI, settings.soundOutput != .midiOutput else { return shouldEcho(event, settings: settings) }
        return settings.soundOutput != .off && settings.drums.soundsMIDIPads
    }

    /// Offer to turn on MIDI echo? Once, when a MIDI keyboard is played silently. Not for MIDI output: that
    /// usually goes to the piano itself or to Logic, which already hears the keyboard, so notes would double.
    public static func shouldHintMIDIEcho(_ event: NoteEvent, settings: PracticeSettings) -> Bool {
        event.kind == .on && event.source.isMIDI && !settings.midiEchoHintSeen && canOfferMIDIEcho(settings)
    }

    /// Whether the offer still makes sense: it goes away if echo is turned on or the output changes meanwhile.
    public static func canOfferMIDIEcho(_ settings: PracticeSettings) -> Bool {
        guard !settings.echoMIDIInput else { return false }
        switch settings.soundOutput {
        case .builtInPiano, .audioUnit: return true
        case .off, .midiOutput: return false
        }
    }

    public static func shouldPlayTarget<Item>(after attempt: Quiz<Item>.Attempt, settings: PracticeSettings) -> Bool {
        guard settings.soundOutput != .off else { return false }
        switch settings.targetPlayback {
        case .always: return true
        case .afterMistakes: return !attempt.isCorrect
        case .never: return false
        }
    }
}

/// Encodes MIDI 1.0 channel voice messages as UMP words (message type 0x2), the inverse of `UMPParser`.
public enum UMPEncoder {
    /// `channel` is 0-based (0…15).
    public static func noteOn(note: UInt8, velocity: UInt8, channel: UInt8, group: UInt8 = 0) -> UInt32 {
        word(status: 0x9, note: note, velocity: max(1, velocity), channel: channel, group: group)
    }

    public static func noteOff(note: UInt8, channel: UInt8, group: UInt8 = 0) -> UInt32 {
        word(status: 0x8, note: note, velocity: 0, channel: channel, group: group)
    }

    public static let sustainController: UInt8 = 64

    /// Control change 64: the sustain pedal, 0 (up) to 127.
    public static func sustain(_ value: UInt8, channel: UInt8, group: UInt8 = 0) -> UInt32 {
        word(status: 0xB, note: sustainController, velocity: value, channel: channel, group: group)
    }

    /// Control change 123: All Notes Off.
    public static func allNotesOff(channel: UInt8, group: UInt8 = 0) -> UInt32 {
        word(status: 0xB, note: 123, velocity: 0, channel: channel, group: group)
    }

    private static func word(status: UInt32, note: UInt8, velocity: UInt8, channel: UInt8, group: UInt8) -> UInt32 {
        (0x2 << 28) | (UInt32(group & 0xF) << 24) | (status << 20) | (UInt32(channel & 0xF) << 16)
            | (UInt32(note & 0x7F) << 8) | UInt32(velocity & 0x7F)
    }
}

/// Stops MIDI we send from coming back in as input (Logic MIDI thru, an IAC bus, a device echoing). A MIDI
/// input event that exactly matches a note or pedal position we sent within `window` is dropped, once.
public struct LoopbackGuard: Sendable {
    public var window: Duration = .milliseconds(150)
    private var sent: [(kind: NoteEvent.Kind, note: UInt8, at: ContinuousClock.Instant)] = []
    private var sentPedal: [(value: UInt8, at: ContinuousClock.Instant)] = []

    public init() {}

    public mutating func recordSent(_ kind: NoteEvent.Kind, note: UInt8, at time: ContinuousClock.Instant = .now) {
        sent.append((kind, note, time))
    }

    public mutating func recordSent(pedal value: UInt8, at time: ContinuousClock.Instant = .now) {
        sentPedal.append((value, time))
    }

    /// The same for the pedal, which would otherwise go round for ever.
    public mutating func shouldSuppress(_ event: PedalEvent) -> Bool {
        sentPedal.removeAll { event.timestamp - $0.at > window }
        guard event.source.isMIDI, let index = sentPedal.firstIndex(where: { $0.value == event.value && $0.at <= event.timestamp }) else { return false }
        sentPedal.remove(at: index)
        return true
    }

    /// True if the event is our own output coming back. Only MIDI input is checked.
    public mutating func shouldSuppress(_ event: NoteEvent) -> Bool {
        sent.removeAll { event.timestamp - $0.at > window }
        guard event.source.isMIDI,
              let index = sent.firstIndex(where: { $0.kind == event.kind && $0.note == event.midiNote && $0.at <= event.timestamp })
        else { return false }
        sent.remove(at: index)
        return true
    }
}
