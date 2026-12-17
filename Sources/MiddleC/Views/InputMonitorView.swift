import MiddleCCore
import SwiftUI

/// Milestone 1 debug view: a live log of incoming notes, with device and Musical Typing status in the inspector.
struct InputMonitorView: View {
    @Environment(InputHub.self) private var input
    @State private var showInspector = true

    var body: some View {
        Table(input.log) {
            TableColumn("Time") { entry in
                Text(entry.receivedAt, format: .dateTime.hour().minute().second().secondFraction(.fractional(3)))
                    .monospacedDigit()
            }
            .width(min: 90, ideal: 100)
            TableColumn("Event") { entry in
                Label(entry.event.isNoteOn ? "Note On" : "Note Off",
                      systemImage: entry.event.isNoteOn ? "arrow.down.circle.fill" : "arrow.up.circle")
                    .foregroundStyle(entry.event.isNoteOn ? .primary : .secondary)
            }
            .width(min: 90, ideal: 100)
            TableColumn("Note") { entry in
                Text("\(DebugNoteName.name(for: entry.event.midiNote))  (\(entry.event.midiNote))")
                    .monospacedDigit()
            }
            .width(min: 80, ideal: 100)
            TableColumn("Velocity") { entry in
                Text("\(entry.event.velocity)").monospacedDigit()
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
        .navigationTitle("Input Monitor")
        .navigationSubtitle(input.heldNotes.isEmpty
                            ? "Nothing held"
                            : "Held: " + input.heldNotes.sorted().map(DebugNoteName.name(for:)).joined(separator: " "))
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
}

private struct InputStatusInspector: View {
    @Environment(InputHub.self) private var input

    var body: some View {
        @Bindable var typing = input.musicalTyping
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
                Toggle("Enabled", isOn: $typing.isEnabled)
                LabeledContent("A key plays") {
                    Text(DebugNoteName.name(for: UInt8(typing.keyboard.lowestNote)))
                        .monospacedDigit()
                }
                LabeledContent("Octave") {
                    Text(typing.keyboard.octaveShift, format: .number.sign(strategy: .always(includingZero: false)))
                        .monospacedDigit()
                }
                MusicalTypingLegend()
            } header: {
                Text("Musical Typing")
            } footer: {
                Text("Z and X shift the octave. Inactive while a text field has focus.")
            }

            if let fake = input.fake {
                Section("Debug Input") {
                    Button("Play Middle C") { fake.tap(60) }
                    Button("Play Random Note") { fake.tap(UInt8.random(in: 36...84)) }
                }
            }
        }
        .formStyle(.grouped)
    }
}

/// Key caps for the Musical Typing layout, black keys offset like on a piano.
private struct MusicalTypingLegend: View {
    private let blackKeys: [String?] = ["W", "E", nil, "T", "Y", "U", nil, "O", "P"]
    private let whiteKeys = ["A", "S", "D", "F", "G", "H", "J", "K", "L", ";"]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Spacer().frame(width: 12)
                ForEach(Array(blackKeys.enumerated()), id: \.offset) { _, key in
                    KeyCap(label: key ?? "", filled: true).opacity(key == nil ? 0 : 1)
                }
            }
            HStack(spacing: 4) {
                ForEach(whiteKeys, id: \.self) { KeyCap(label: $0, filled: false) }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("White keys A to semicolon, black keys W E T Y U O P")
    }
}

private struct KeyCap: View {
    let label: String
    let filled: Bool

    var body: some View {
        Text(label)
            .font(.caption.monospaced())
            .frame(width: 20, height: 20)
            .background(filled ? AnyShapeStyle(.tertiary) : AnyShapeStyle(.background),
                        in: .rect(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(.separator))
    }
}

/// Temporary sharp-only naming (C4 = middle C) until the pitch model lands in milestone 2.
enum DebugNoteName {
    private static let names = ["C", "C♯", "D", "D♯", "E", "F", "F♯", "G", "G♯", "A", "A♯", "B"]

    static func name(for note: UInt8) -> String {
        "\(names[Int(note) % 12])\(Int(note) / 12 - 1)"
    }
}
