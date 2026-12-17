import CoreMIDI
import Foundation
import MiddleCCore

/// `MiddleC --sound-check`: exercises the real sound classes without playing anything. Loads the built-in
/// piano and every installed Audio Unit instrument, creates the MIDI virtual port and lists destinations.
@MainActor
enum SoundCheck {
    static func run() async {
        let sink = AudioEngineSink()
        sink.volume = 0
        do {
            try sink.loadBuiltInPiano()
            print("✔ Built-in piano loaded")
        } catch {
            print("✘ Built-in piano: \(error)")
        }
        for id in AudioUnitID.installedInstruments() {
            do {
                try await sink.loadAudioUnit(id)
                print("✔ Audio Unit loaded: \(id.name) [\(id.key)]")
            } catch {
                print("✘ Audio Unit \(id.name): \(error.localizedDescription)")
            }
        }
        sink.suspend()

        let midi = MIDIOutputSink()
        var created: MIDIEndpointRef = 0
        midi.onVirtualSourceCreated = { created = $0 }
        midi.prepare()
        print(created != 0 ? "✔ Virtual MIDI source “\(MIDIOutputSink.virtualSourceName)” created" : "✘ Virtual source: \(midi.problem ?? "?")")
        print("  MIDI destinations: \(MIDIOutputSink.destinations().map(\.name))")
    }
}
