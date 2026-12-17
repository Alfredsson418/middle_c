import AppKit
import MiddleCCore
import SwiftUI

/// The standard macOS Settings window (⌘,).
struct SettingsView: View {
    var body: some View {
        TabView {
            Tab("Note Identification", systemImage: "music.note") {
                PracticeSettingsForm()
            }
            Tab("Sound", systemImage: "speaker.wave.2") {
                SoundSettingsForm()
            }
            Tab("General", systemImage: "gearshape") {
                GeneralSettingsForm()
            }
        }
        .frame(width: 480)
        .frame(minHeight: 420)
    }
}

private struct PracticeSettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section("Notes") {
                Picker("Staff", selection: $settings.value.clefSetting) {
                    ForEach(ClefSetting.allCases, id: \.self) { Text($0.title) }
                }
                Toggle("Include sharps and flats", isOn: $settings.value.includeAccidentals)
                Toggle("Include E♯, B♯, F♭ and C♭", isOn: $settings.value.includeRareSpellings)
                    .disabled(!settings.value.includeAccidentals)
            }

            ForEach(settings.value.clefSetting.clefs, id: \.self) { clef in
                RangeSection(clef: clef)
            }

            Section {
                Toggle("Accept any octave", isOn: $settings.value.acceptAnyOctave)
            } header: {
                Text("Answers")
            } footer: {
                Text("On: any octave of the right note counts, so F5 and F6 are both correct for F5. Off: the exact key is required. Enharmonics (C♯ for D♭) always count.")
            }
        }
        .formStyle(.grouped)
    }
}

private struct RangeSection: View {
    let clef: Clef
    @Environment(SettingsStore.self) private var settings

    /// Naturals from C1 to C7: plenty of room for custom ranges on either clef.
    private static let choices = NoteRange(low: SpelledPitch(.c, octave: 1), high: SpelledPitch(.c, octave: 7)).naturals

    var body: some View {
        let naming = settings.value.octaveNaming
        let current = settings.value.rangeSetting(for: clef)
        Section("\(clef.title) Range") {
            Picker("Range", selection: binding(\.preset)) {
                ForEach(RangePreset.allCases, id: \.self) { preset in
                    if let range = preset.range(for: clef) {
                        Text("\(preset.title)  (\(range.low.name(naming))–\(range.high.name(naming)))")
                    } else {
                        Text(preset.title)
                    }
                }
            }
            if current.preset == .custom {
                Picker("Lowest note", selection: customBound(low: true)) {
                    ForEach(Self.choices) { Text($0.name(naming)).tag($0) }
                }
                Picker("Highest note", selection: customBound(low: false)) {
                    ForEach(Self.choices) { Text($0.name(naming)).tag($0) }
                }
            }
        }
    }

    private func binding<T>(_ keyPath: WritableKeyPath<RangeSetting, T>) -> Binding<T> {
        Binding {
            settings.value.rangeSetting(for: clef)[keyPath: keyPath]
        } set: { newValue in
            var setting = settings.value.rangeSetting(for: clef)
            setting[keyPath: keyPath] = newValue
            settings.value.setRangeSetting(setting, for: clef)
        }
    }

    /// Picking a low above the high (or vice versa) is allowed: `NoteRange` swaps the bounds.
    private func customBound(low: Bool) -> Binding<SpelledPitch> {
        Binding {
            let range = settings.value.rangeSetting(for: clef).custom
            return low ? range.low : range.high
        } set: { pitch in
            var setting = settings.value.rangeSetting(for: clef)
            setting.custom = low ? NoteRange(low: pitch, high: setting.custom.high)
                                 : NoteRange(low: setting.custom.low, high: pitch)
            settings.value.setRangeSetting(setting, for: clef)
        }
    }
}

private struct GeneralSettingsForm: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(StatsController.self) private var stats
    @State private var confirmingReset = false

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section("Note Names") {
                Picker("Octave numbering", selection: $settings.value.octaveNaming) {
                    ForEach(OctaveNaming.allCases, id: \.self) { Text($0.title) }
                }
            }

            Section {
                LabeledContent("After a correct answer") {
                    DelaySlider(value: $settings.value.delayAfterCorrect, range: 0.2...3)
                }
                LabeledContent("After a wrong answer") {
                    DelaySlider(value: $settings.value.delayAfterWrong, range: 0.5...5)
                }
            } header: {
                Text("Next Note")
            } footer: {
                Text("A longer pause after mistakes gives you time to see the correct note.")
            }

            Section {
                Toggle("Musical Typing", isOn: $settings.value.musicalTypingEnabled)
            } header: {
                Text("Input")
            } footer: {
                Text("Play with the Mac keyboard: A S D F G H J K L ; for white keys, W E T Y U O P for black keys, Z and X to change octave.")
            }

            Section {
                LabeledContent("Notes practised", value: "\(stats.book.entries.count)")
                if let problem = stats.problem {
                    Label(problem, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
                HStack {
                    if let url = stats.fileURL {
                        Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
                    }
                    Spacer()
                    Button("Reset All Statistics…", role: .destructive) { confirmingReset = true }
                        .disabled(stats.book.entries.isEmpty)
                }
            } header: {
                Text("Statistics")
            } footer: {
                Text("Practice adapts to these: notes you miss or answer slowly come up more often.")
            }
        }
        .formStyle(.grouped)
        .confirmationDialog("Reset all statistics?", isPresented: $confirmingReset) {
            Button("Reset All Statistics", role: .destructive) { stats.resetAll() }
        } message: {
            Text("Accuracy and response times for every note will be erased. This can't be undone.")
        }
    }
}

private struct DelaySlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>

    var body: some View {
        HStack {
            Slider(value: $value, in: range, step: 0.1)
                .frame(width: 160)
            Text(value, format: .number.precision(.fractionLength(1)))
                .monospacedDigit()
                .frame(width: 28, alignment: .trailing)
            Text("s").foregroundStyle(.secondary)
        }
    }
}
