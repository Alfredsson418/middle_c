import MiddleCCore
import SwiftUI

/// Settings → Sound: where sound goes (built-in piano, an Audio Unit plugin, MIDI out) and when it plays.
struct SoundSettingsForm: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(SoundController.self) private var sound

    @State private var instruments: [AudioUnitID] = []
    @State private var destinations: [MIDIOutputSink.Destination] = []
    @State private var noEditor = false

    var body: some View {
        @Bindable var settings = settings
        let output = settings.value.soundOutput
        Form {
            Section {
                Picker("Sound", selection: $settings.value.soundOutput) {
                    ForEach(SoundOutputKind.allCases, id: \.self) { Text($0.title) }
                }

                switch output {
                case .off, .builtInPiano:
                    EmptyView()
                case .audioUnit:
                    audioUnitRows
                case .midiOutput:
                    midiOutputRows
                }

                if output == .builtInPiano || output == .audioUnit {
                    LabeledContent("Volume") {
                        Slider(value: $settings.value.volume, in: 0...1)
                            .frame(width: 200)
                    }
                }

                if sound.isLoading {
                    LabeledContent("Loading instrument…") { ProgressView().controlSize(.small) }
                }
                if let problem = sound.problem {
                    Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                }

                HStack {
                    Spacer()
                    Button("Play Test Note") { sound.playTestNote() }
                        .disabled(output == .off || sound.isLoading)
                }
            } header: {
                Text("Output")
            } footer: {
                footer(for: output)
            }

            Section {
                Picker("Play the correct note", selection: $settings.value.targetPlayback) {
                    ForEach(TargetPlayback.allCases, id: \.self) { Text($0.title) }
                }
                Toggle("Echo Musical Typing and on-screen keys", isOn: $settings.value.echoComputerInput)
                Toggle("Echo MIDI keyboard", isOn: $settings.value.echoMIDIInput)
            } header: {
                Text("Playback")
            } footer: {
                Text("MIDI echo is off by default because your piano already makes a sound. Turn it on to hear a plugin while you play, with the piano's local sound turned down. The sustain pedal then works too.")
            }
            .disabled(output == .off)
        }
        .formStyle(.grouped)
        .onAppear(perform: refreshLists)
        .alert("No Plugin Window", isPresented: $noEditor) {
            Button("OK") {}
        } message: {
            Text("This instrument doesn't provide its own editor.")
        }
    }

    @ViewBuilder
    private var audioUnitRows: some View {
        @Bindable var settings = settings
        Picker("Instrument", selection: $settings.value.audioUnit) {
            Text("Choose…").tag(AudioUnitID?.none)
            // Keep a saved choice selectable even if the plugin has since been uninstalled.
            if let saved = settings.value.audioUnit, !instruments.contains(saved) {
                Text("\(saved.name) (not installed)").tag(AudioUnitID?.some(saved))
            }
            ForEach(instruments, id: \.self) { Text($0.name).tag(AudioUnitID?.some($0)) }
        }
        HStack {
            Spacer()
            Button("Show Plugin Window…") {
                Task { noEditor = !(await sound.audio.showPluginWindow()) }
            }
            .disabled(!sound.audio.hasPlugin || sound.isLoading)
        }
    }

    @ViewBuilder
    private var midiOutputRows: some View {
        @Bindable var settings = settings
        Picker("Send to", selection: $settings.value.midiOutputTarget) {
            Text("“\(MIDIOutputSink.virtualSourceName)” virtual port").tag(MIDIOutputTarget.virtualPort)
            if case .destination(let id, let name) = settings.value.midiOutputTarget,
               !destinations.contains(where: { $0.uniqueID == id }) {
                Text("\(name) (not connected)").tag(settings.value.midiOutputTarget)
            }
            ForEach(destinations) { destination in
                Text(destination.name)
                    .tag(MIDIOutputTarget.destination(uniqueID: destination.uniqueID, name: destination.name))
            }
        }
        Picker("Channel", selection: $settings.value.midiChannel) {
            ForEach(1...16, id: \.self) { Text("\($0)") }
        }
        HStack {
            Spacer()
            Button("Refresh Destinations", systemImage: "arrow.clockwise", action: refreshLists)
        }
    }

    @ViewBuilder
    private func footer(for output: SoundOutputKind) -> some View {
        switch output {
        case .off:
            Text("No sound.")
        case .builtInPiano:
            Text("Apple’s General MIDI piano, built into macOS.")
        case .audioUnit:
            Text("Any installed Audio Unit instrument, loaded inside Middle C. Use the plugin window to choose a preset; it’s remembered. Logic’s own instruments only run inside Logic: use MIDI Output for those.")
        case .midiOutput:
            Text("To use a Logic instrument, create a Software Instrument track in Logic and select it: Middle C appears as a MIDI input there. You can also send to your digital piano to hear notes on its own sound.")
        }
    }

    private func refreshLists() {
        instruments = AudioUnitID.installedInstruments()
        destinations = MIDIOutputSink.destinations()
    }
}
