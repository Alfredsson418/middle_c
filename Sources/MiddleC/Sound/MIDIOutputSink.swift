import CoreMIDI
import MiddleCCore

/// Sends notes as MIDI 1.0 (MIDIEventList): to a virtual source named "Middle C" that Logic sees as an input,
/// or to an existing destination such as "Logic Pro Virtual In" or the digital piano.
@MainActor
final class MIDIOutputSink: NoteSink {
    struct Destination: Identifiable, Hashable {
        let uniqueID: Int32
        let name: String
        var id: Int32 { uniqueID }
    }

    var target: MIDIOutputTarget = .virtualPort
    /// 0-based MIDI channel.
    var channel: UInt8 = 0 {
        // The old channel would never hear the pedal come up.
        willSet { if newValue != channel, pedal > 0 { sustain(0) } }
    }
    /// Every note sent, so the input side can recognise it if it loops back.
    var onSent: ((NoteEvent.Kind, UInt8) -> Void)?
    var onSentPedal: ((UInt8) -> Void)?
    /// The virtual source was created: input must never listen to it.
    var onVirtualSourceCreated: ((MIDIEndpointRef) -> Void)?
    private(set) var problem: String?

    private var client = MIDIClientRef()
    private var port = MIDIPortRef()
    private var virtualSource = MIDIEndpointRef()
    private var sounding: Set<UInt8> = []
    private var pedal: UInt8 = 0

    static let virtualSourceName = "Middle C"

    /// Current MIDI destinations, for the settings picker.
    static func destinations() -> [Destination] {
        (0..<MIDIGetNumberOfDestinations()).compactMap { index in
            let endpoint = MIDIGetDestination(index)
            var uniqueID: Int32 = 0
            guard endpoint != 0, MIDIObjectGetIntegerProperty(endpoint, kMIDIPropertyUniqueID, &uniqueID) == noErr
            else { return nil }
            var name: Unmanaged<CFString>?
            MIDIObjectGetStringProperty(endpoint, kMIDIPropertyDisplayName, &name)
            return Destination(uniqueID: uniqueID, name: (name?.takeRetainedValue() as String?) ?? "MIDI Destination")
        }
    }

    /// Creates the client and, for the virtual port, the "Middle C" source. Called when MIDI output is chosen,
    /// so Logic only sees the port once it's wanted.
    func prepare() {
        problem = nil
        if client == 0 {
            let status = MIDIClientCreateWithBlock("Middle C Output" as CFString, &client, nil)
            guard status == noErr else { problem = "Couldn't create MIDI client (\(status))"; return }
            MIDIOutputPortCreate(client, "Middle C Output" as CFString, &port)
        }
        if case .virtualPort = target, virtualSource == 0 {
            let status = MIDISourceCreateWithProtocol(client, Self.virtualSourceName as CFString, ._1_0, &virtualSource)
            if status == noErr {
                onVirtualSourceCreated?(virtualSource)
            } else {
                problem = "Couldn't create the Middle C MIDI port (\(status))"
            }
        }
    }

    func noteOn(_ note: UInt8, velocity: UInt8) {
        // Reported before it's sent: if it loops back, its timestamp must not be earlier than this.
        onSent?(.on, note)
        send(UMPEncoder.noteOn(note: note, velocity: velocity, channel: channel))
        sounding.insert(note)
    }

    func noteOff(_ note: UInt8) {
        onSent?(.off, note)
        send(UMPEncoder.noteOff(note: note, channel: channel))
        sounding.remove(note)
    }

    /// On a channel of its own, for drums.
    func send(_ kind: NoteEvent.Kind, note: UInt8, velocity: UInt8, channel: UInt8) {
        onSent?(kind, note)
        send(kind == .on ? UMPEncoder.noteOn(note: note, velocity: velocity, channel: channel) : UMPEncoder.noteOff(note: note, channel: channel))
    }

    func sustain(_ value: UInt8) {
        onSentPedal?(value)
        send(UMPEncoder.sustain(value, channel: channel))
        pedal = value
    }

    func allNotesOff() {
        if pedal > 0 { sustain(0) }
        for note in sounding { noteOff(note) }
        send(UMPEncoder.allNotesOff(channel: channel))
    }

    private func send(_ word: UInt32) {
        guard client != 0 else { return }
        var list = MIDIEventList()
        let packet = MIDIEventListInit(&list, ._1_0)
        var word = word
        _ = MIDIEventListAdd(&list, MemoryLayout<MIDIEventList>.size, packet, 0, 1, &word)

        switch target {
        case .virtualPort:
            guard virtualSource != 0 else { return }
            MIDIReceivedEventList(virtualSource, &list)  // "received" from the source's point of view: it emits
        case .destination(let uniqueID, let name):
            var object = MIDIObjectRef()
            var type = MIDIObjectType.other
            guard MIDIObjectFindByUniqueID(uniqueID, &object, &type) == noErr, type == .destination else {
                problem = "\(name) isn't connected."
                return
            }
            problem = nil
            MIDISendEventList(port, object, &list)
        }
    }
}
