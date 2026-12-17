import MiddleCCore
import SwiftUI

/// A regular piano: play freely with MIDI, Musical Typing or the mouse, and see each note on the grand staff
/// as you play it. Nothing is scored.
struct PianoView: View {
    @Environment(InputHub.self) private var input
    @Environment(SettingsStore.self) private var settings

    @AppStorage("piano.range") private var range: PianoRange = .keys61
    @AppStorage("piano.noteNames") private var noteNames: NoteNameLabels = .whiteKeys

    var body: some View {
        let naming = settings.value.octaveNaming
        let typing = input.musicalTyping
        VStack(spacing: 0) {
            HStack(spacing: 24) {
                LastNoteStaff(event: input.lastNoteOn)
                    .frame(maxWidth: 380, maxHeight: .infinity)
                HeldNotes(held: input.heldNotes, last: input.lastNoteOn, naming: naming)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(24)

            Divider()

            PianoKeyboardView(
                range: range.midiRange,
                heldNotes: input.heldNotes,
                keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
                naming: naming,
                noteNames: noteNames,
                input: input.onScreen
            )
            .frame(minHeight: 150, idealHeight: 220, maxHeight: 260)
            .padding(12)
        }
        .navigationTitle("Piano")
        .toolbar {
            if settings.value.soundOutput == .off {
                ToolbarItem {
                    SettingsLink {
                        Label("Sound Is Off", systemImage: "speaker.slash")
                    }
                    .help("Turn on sound in Settings → Sound")
                }
            }
            ToolbarItem {
                Picker("Keys", selection: $range) {
                    ForEach(PianoRange.allCases) { Text($0.title) }
                }
                .fixedSize()
                .help("Keyboard size")
            }
            ToolbarItem {
                Picker("Note Names", selection: $noteNames) {
                    ForEach(NoteNameLabels.allCases) { Text($0.title) }
                }
                .fixedSize()
                .help("Which keys show their note name")
            }
        }
    }
}

/// Keyboard sizes, matching common keyboard models.
enum PianoRange: String, CaseIterable, Identifiable {
    case keys88, keys61, keys49, keys37
    var id: Self { self }

    var midiRange: ClosedRange<Int> {
        switch self {
        case .keys88: 21...108  // A0–C8
        case .keys61: 36...96   // C2–C7
        case .keys49: 36...84   // C2–C6
        case .keys37: 48...84   // C3–C6
        }
    }

    var title: String {
        switch self {
        case .keys88: "88 Keys"
        case .keys61: "61 Keys"
        case .keys49: "49 Keys"
        case .keys37: "37 Keys"
        }
    }
}

/// The last note played, on the grand staff: treble from middle C up, bass below.
private struct LastNoteStaff: View {
    let event: NoteEvent?

    /// Notes further out would need more ledger lines than the staff has room for.
    private static let drawable = 33...88  // A1–E6

    var body: some View {
        if let event, Self.drawable.contains(Int(event.midiNote)) {
            let pitch = SpelledPitch(midi: Int(event.midiNote))
            StaffView(kind: .grand, note: PracticeItem(pitch: pitch, clef: event.midiNote >= 60 ? .treble : .bass))
        } else {
            ZStack {
                StaffView(kind: .grand, note: nil)
                if event != nil {
                    Text("Too far from the staff to show")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(6)
                        .background(.regularMaterial, in: .rect(cornerRadius: 6))
                }
            }
        }
    }
}

/// Big readout of what's held; the last note stays, dimmed, after release.
private struct HeldNotes: View {
    let held: Set<UInt8>
    let last: NoteEvent?
    let naming: OctaveNaming

    var body: some View {
        VStack(spacing: 8) {
            if !held.isEmpty {
                Text(held.sorted().map { SpelledPitch.display(midi: $0, naming: naming) }.joined(separator: "  "))
                    .foregroundStyle(.primary)
            } else if let last {
                Text(SpelledPitch.display(midi: last.midiNote, naming: naming))
                    .foregroundStyle(.tertiary)
            } else {
                Text("Play something")
                    .foregroundStyle(.tertiary)
            }
        }
        .font(.system(size: 44, weight: .semibold, design: .rounded))
        .minimumScaleFactor(0.4)
        .lineLimit(2)
        .multilineTextAlignment(.center)
        .contentTransition(.opacity)
        .animation(.easeOut(duration: 0.1), value: held)
        .accessibilityAddTraits(.updatesFrequently)
    }
}
