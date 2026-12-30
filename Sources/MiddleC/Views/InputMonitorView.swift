import MiddleCCore
import SwiftUI

/// A window of its own, for checking that a keyboard works: a live log of incoming notes, with device and Musical Typing
/// status in the inspector. Practice is paused while it's in front.
struct InputMonitorView: View {
    static let windowID = "inputMonitor"

    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings
    @State private var showInspector = true

    var body: some View {
        VStack(spacing: 0) {
            logTable
            Divider()
            MonitorKeyboard()
                .frame(height: 120)
                .padding(12)
        }
        .navigationTitle("Input Monitor")
        .navigationSubtitle(heldSummary)
        .toolbar {
            ToolbarItem {
                Button("Clear Log", systemImage: "trash") { input.clearLog() }
                    .disabled(input.log.isEmpty)
            }
            ToolbarItem {
                Button("Inspector", systemImage: "sidebar.trailing") { showInspector.toggle() }
            }
        }
        .inspector(isPresented: $showInspector) {
            InputStatusInspector()
                .inspectorColumnWidth(min: 260, ideal: 300)
        }
    }

    private var heldSummary: String {
        input.pedal.isDown ? "\(keysSummary) · Pedal down" : keysSummary
    }

    private var keysSummary: String {
        guard !input.heldNotes.isEmpty else { return "Nothing held" }
        let naming = settings.value.octaveNaming
        let names = input.heldNotes.sorted().map { SpelledPitch.display(midi: $0, naming: naming) }.joined(separator: " ")
        guard input.heldNotes.count > 1, let summary = ChordAnalyzer.analyze(input.heldNotes).summary(naming) else {
            return "Held: \(names)"
        }
        return "Held: \(names) — \(summary)"
    }

    private var logTable: some View {
        Table(input.log) {
            TableColumn("Time") { entry in
                Text(entry.receivedAt, format: .dateTime.hour().minute().second().secondFraction(.fractional(3)))
                    .monospacedDigit()
            }
            .width(min: 90, ideal: 100)
            TableColumn("Event") { entry in
                Label(entry.event.title, systemImage: entry.event.isPress ? "arrow.down.circle.fill" : "arrow.up.circle")
                    .foregroundStyle(entry.event.isPress ? .primary : .secondary)
            }
            .width(min: 90, ideal: 110)
            TableColumn("Note") { entry in
                if let note = entry.event.note {
                    Text("\(SpelledPitch.display(midi: note.midiNote, naming: settings.value.octaveNaming))  (\(note.midiNote))")
                        .monospacedDigit()
                }
            }
            .width(min: 80, ideal: 100)
            TableColumn("Velocity") { entry in
                if let note = entry.event.note { Text("\(note.velocity)").monospacedDigit() }
            }
            .width(min: 60, ideal: 70)
            TableColumn("Source") { entry in
                Text(input.sourceName(for: entry.event.source))
            }
        }
        .overlay {
            if input.log.isEmpty {
                ContentUnavailableView("No Notes Yet", systemImage: "pianokeys",
                                       description: Text("Play your MIDI keyboard, or use Musical Typing: A S D F G H J K L ;"))
            }
        }
    }
}

private extension InputEvent {
    var title: String {
        switch self {
        case .note(let note): note.isNoteOn ? "Note On" : "Note Off"
        case .pedal(let pedal): pedal.isDown ? "Pedal Down" : "Pedal Up"
        }
    }

    /// A key or the pedal going down, rather than up.
    var isPress: Bool {
        switch self {
        case .note(let note): note.isNoteOn
        case .pedal(let pedal): pedal.isDown
        }
    }

    var source: NoteSource {
        switch self {
        case .note(let note): note.source
        case .pedal(let pedal): pedal.source
        }
    }
}

/// The on-screen piano under the log: held notes, plus Musical Typing key caps while it's enabled.
struct MonitorKeyboard: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        let typing = input.musicalTyping
        let held = input.heldNotes.map(Int.init)
        let covering = [typing.keyboard.playableRange] + held.map { $0...$0 }
        PianoKeyboardView(
            range: PianoLayout.displayRange(covering: covering, minimumOctaves: 4),
            heldNotes: input.heldNotes,
            keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
            naming: settings.value.octaveNaming,
            input: input.onScreen
        )
    }
}

private struct InputStatusInspector: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        let typing = input.musicalTyping
        let naming = settings.value.octaveNaming
        Form {
            Section("MIDI Devices") {
                if input.midi.devices.isEmpty {
                    Label("No devices connected", systemImage: "cable.connector.slash")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(input.midi.devices) { device in
                        Label(device.name, systemImage: "pianokeys")
                    }
                }
                if let error = input.midi.errorMessage ?? input.startError {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
            }

            Section {
                Toggle("Enabled", isOn: $settings.value.musicalTypingEnabled)
                LabeledContent("A key plays") {
                    Text(SpelledPitch(midi: typing.keyboard.lowestNote).name(naming))
                        .monospacedDigit()
                }
                LabeledContent("Octave") {
                    Text(typing.keyboard.octaveShift, format: .number.sign(strategy: .always(includingZero: false)))
                        .monospacedDigit()
                }
            } header: {
                Text("Musical Typing")
            } footer: {
                Text("Key caps are shown on the piano below. Z and X shift the octave, and ⇧ is the sustain pedal. Inactive while a text field has focus.")
            }

            if let fake = input.fake {
                Section("Debug Input") {
                    Button("Play Middle C") { fake.tap(60) }
                    Button(input.pedal.isDown ? "Release Pedal" : "Press Pedal") { fake.pedal(input.pedal.isDown ? 0 : 127) }
                    Button("Play Random Note") { fake.tap(UInt8.random(in: 36...84)) }
                }
            }
        }
        .formStyle(.grouped)
    }
}

extension SpelledPitch {
    /// Sharp spelling of an incoming MIDI note, for logs and labels where no spelling is known.
    static func display(midi: UInt8, naming: OctaveNaming = .scientific) -> String {
        SpelledPitch(midi: Int(midi)).name(naming)
    }
}
