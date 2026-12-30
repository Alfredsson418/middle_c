import CoreAudio
import CoreMIDI
import MiddleCCore
import Observation

/// Listens to every MIDI source in the system using the MIDI 1.0 protocol (`MIDIEventList`).
///
/// Threading: the receive block runs on CoreMIDI's own high-priority thread. It only parses and yields to
/// the `Sendable` continuation. Device-list state lives on the main actor.
@MainActor
@Observable
final class CoreMIDIInput: NoteInputSource {
    struct Device: Identifiable, Hashable {
        let id: MIDIEndpointRef
        let name: String
    }

    private(set) var devices: [Device] = []
    private(set) var errorMessage: String?

    @ObservationIgnored let events: AsyncStream<InputEvent>
    @ObservationIgnored private let continuation: AsyncStream<InputEvent>.Continuation
    @ObservationIgnored private var client = MIDIClientRef()
    @ObservationIgnored private var port = MIDIPortRef()
    @ObservationIgnored private var connected: Set<MIDIEndpointRef> = []
    /// Sources never listened to: our own virtual output port (it would feed every note we play back in).
    @ObservationIgnored private var excluded: Set<MIDIEndpointRef> = []

    init() {
        (events, continuation) = AsyncStream.makeStream(of: InputEvent.self)
    }

    func name(for endpoint: MIDIEndpointRef) -> String? {
        devices.first { $0.id == endpoint }?.name
    }

    func exclude(_ endpoint: MIDIEndpointRef) {
        excluded.insert(endpoint)
        refreshSources()
    }

    func start() throws {
        guard client == 0 else { return }

        let onSetupChange: @Sendable () -> Void = { [weak self] in
            Task { @MainActor in self?.refreshSources() }
        }
        var status = MIDIClientCreateWithBlock("Middle C" as CFString, &client, Self.makeNotifyBlock(onSetupChange))
        guard status == noErr else { throw fail("Could not create MIDI client", status) }

        status = MIDIInputPortCreateWithProtocol(
            client, "Middle C Input" as CFString, ._1_0, &port, Self.makeReceiveBlock(continuation)
        )
        guard status == noErr else { throw fail("Could not create MIDI input port", status) }

        refreshSources()
    }

    func stop() {
        if port != 0 { MIDIPortDispose(port); port = 0 }
        if client != 0 { MIDIClientDispose(client); client = 0 }
        connected.removeAll()
        devices.removeAll()
    }

    /// Reconcile connections with the current set of online sources. Idempotent, so it is safe that
    /// CoreMIDI sends several notifications (object added + setup changed) for one plug-in.
    private func refreshSources() {
        guard port != 0 else { return }
        var current: [Device] = []
        for index in 0..<MIDIGetNumberOfSources() {
            let source = MIDIGetSource(index)
            guard source != 0, !excluded.contains(source), !Self.isOffline(source) else { continue }
            if !connected.contains(source) {
                // refCon carries the endpoint so the receive block can tag events with their device.
                let refCon = UnsafeMutableRawPointer(bitPattern: UInt(source))
                MIDIPortConnectSource(port, source, refCon)
            }
            current.append(Device(id: source, name: Self.displayName(of: source)))
        }
        let currentIDs = Set(current.map(\.id))
        for gone in connected.subtracting(currentIDs) {
            MIDIPortDisconnectSource(port, gone)
            // Unplugged with the pedal down, it would never come up.
            continuation.yield(.pedal(PedalEvent(value: 0, source: .midi(endpoint: gone))))
        }
        connected = currentIDs
        devices = current
    }

    private func fail(_ message: String, _ status: OSStatus) -> MIDIError {
        errorMessage = "\(message) (OSStatus \(status))"
        return MIDIError(message: message, status: status)
    }

    // MARK: - Off-main-actor callbacks
    //
    // These are built in `nonisolated` functions on purpose: a closure written inside a @MainActor method
    // would itself be @MainActor-isolated, and Swift 6 traps when CoreMIDI calls it from its own thread.

    private nonisolated static func makeNotifyBlock(_ onSetupChange: @escaping @Sendable () -> Void) -> MIDINotifyBlock {
        { notification in
            switch notification.pointee.messageID {
            case .msgSetupChanged, .msgObjectAdded, .msgObjectRemoved, .msgPropertyChanged:
                onSetupChange()
            default:
                break
            }
        }
    }

    private nonisolated static func makeReceiveBlock(
        _ continuation: AsyncStream<InputEvent>.Continuation
    ) -> MIDIReceiveBlock {
        { eventList, refCon in
            let now = ContinuousClock.now
            let hostNow = AudioGetCurrentHostTime()
            let endpoint = MIDIEndpointRef(truncatingIfNeeded: UInt(bitPattern: refCon))
            for packet in eventList.unsafeSequence() {
                // Packets are variable-length: read only `wordCount` words. Copying `pointee` would read
                // the full 256-word declared size, past the end of the buffer.
                // 0 means "now". Signed, as a stamp can be slightly in the future.
                let stamp = packet.pointee.timeStamp
                let age = stamp == 0 ? 0 : Double(Int64(bitPattern: hostNow &- stamp)) / AudioGetHostClockFrequency()
                let time = NoteEvent.time(secondsBeforeArrival: age, arrival: now)
                let wordCount = Int(packet.pointee.wordCount)
                let wordsOffset = MemoryLayout<MIDIEventPacket>.offset(of: \.words)!
                let base = UnsafeRawPointer(packet).advanced(by: wordsOffset).assumingMemoryBound(to: UInt32.self)
                let words = UnsafeBufferPointer(start: base, count: wordCount)
                for message in UMPParser.messages(in: words) {
                    switch message {
                    case .note(let note):
                        continuation.yield(.note(NoteEvent(
                            kind: note.kind,
                            midiNote: note.note,
                            velocity: note.velocity,
                            timestamp: time,
                            source: .midi(endpoint: endpoint)
                        )))
                    case .sustain(let value):
                        continuation.yield(.pedal(PedalEvent(value: value, timestamp: time, source: .midi(endpoint: endpoint))))
                    }
                }
            }
        }
    }

    private static func isOffline(_ object: MIDIObjectRef) -> Bool {
        var offline: Int32 = 0
        return MIDIObjectGetIntegerProperty(object, kMIDIPropertyOffline, &offline) == noErr && offline != 0
    }

    private static func displayName(of object: MIDIObjectRef) -> String {
        var name: Unmanaged<CFString>?
        guard MIDIObjectGetStringProperty(object, kMIDIPropertyDisplayName, &name) == noErr,
              let name else { return "Unknown MIDI device" }
        return name.takeRetainedValue() as String
    }
}

struct MIDIError: Error, CustomStringConvertible {
    let message: String
    let status: OSStatus
    var description: String { "\(message) (OSStatus \(status))" }
}
