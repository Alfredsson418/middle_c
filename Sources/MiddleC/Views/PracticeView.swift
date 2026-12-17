import MiddleCCore
import SwiftUI

/// Milestone 3 preview: browse random notes on the staff to check the rendering. Becomes the quiz in milestone 4.
struct PracticeView: View {
    @Environment(InputHub.self) private var input

    @State private var clefSetting: ClefSetting = .treble
    @State private var preset: RangePreset = .oneLedgerLine
    @State private var accidentals = false
    @State private var note: StaffNote?

    private var staffKind: StaffKind {
        switch clefSetting {
        case .treble: .single(.treble)
        case .bass: .single(.bass)
        case .grand: .grand
        }
    }

    /// Sounding range of the practice notes, for sizing the keyboard.
    private var practiceMIDIRanges: [ClosedRange<Int>] {
        clefSetting.clefs.compactMap { preset.range(for: $0) }.map { range in
            let pitches = range.pitches(includeAccidentals: accidentals)
            return (pitches.map(\.midiNumber).min() ?? 60)...(pitches.map(\.midiNumber).max() ?? 60)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            StaffView(kind: staffKind, note: note)
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            Text(note.map { $0.pitch.name() } ?? " ")
                .font(.title2.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.bottom, 12)

            Divider()

            PianoKeyboardView(
                range: PianoLayout.displayRange(
                    covering: practiceMIDIRanges + (input.musicalTyping.isEnabled ? [input.musicalTyping.keyboard.playableRange] : [])
                ),
                heldNotes: input.heldNotes,
                keyLabels: input.musicalTyping.isEnabled ? input.musicalTyping.keyboard.noteLabels : [:]
            )
            .frame(height: 120)
            .padding(12)
        }
        .navigationTitle("Practice")
        .navigationSubtitle("Preview: the quiz arrives in milestone 4")
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Staff", selection: $clefSetting) {
                    ForEach(ClefSetting.allCases, id: \.self) { Text($0.title) }
                }
                .pickerStyle(.segmented)
                .fixedSize()
            }
            ToolbarItem {
                Picker("Range", selection: $preset) {
                    ForEach(RangePreset.allCases.filter { $0 != .custom }, id: \.self) { Text($0.title) }
                }
                .fixedSize()
            }
            ToolbarItem {
                Toggle("Accidentals", systemImage: "number", isOn: $accidentals)
                    .help("Include sharps and flats")
            }
            ToolbarItem {
                Button("Next Note", systemImage: "arrow.forward") { nextNote() }
                    .keyboardShortcut(.return, modifiers: [])
                    .help("Next note (Return)")
            }
        }
        .onAppear { if note == nil { nextNote() } }
        .onChange(of: clefSetting) { nextNote() }
        .onChange(of: preset) { nextNote() }
        .onChange(of: accidentals) { nextNote() }
    }

    /// Uniform random for now; milestone 5 replaces this with weighted selection.
    private func nextNote() {
        guard let clef = clefSetting.clefs.randomElement(),
              let range = preset.range(for: clef) else { return }
        let candidates = range.pitches(includeAccidentals: accidentals).filter { $0 != note?.pitch }
        guard let pitch = candidates.randomElement() else { return }
        note = StaffNote(pitch: pitch, clef: clef)
    }
}
