import MiddleCCore
import SwiftUI

/// Toolbar items for the metronome: start/stop, and a popover with tempo, accents and volume.
struct MetronomeControl: View {
    @Environment(Metronome.self) private var metronome
    @Environment(SettingsStore.self) private var settings
    @State private var showsOptions = false

    var body: some View {
        ControlGroup {
            Button(metronome.isRunning ? "Stop Metronome" : "Start Metronome",
                   systemImage: metronome.isRunning ? "stop.fill" : "metronome") { metronome.toggle() }
                .keyboardShortcut("k", modifiers: .command)
                .help(metronome.isRunning ? "Stop the metronome (⌘K)" : "Start the metronome (⌘K)")
            Button("\(settings.value.metronome.bpm) BPM") { showsOptions = true }
                .monospacedDigit()
                .help("Tempo, beats and volume")
                .popover(isPresented: $showsOptions, arrowEdge: .bottom) { MetronomeOptions() }
        }
    }
}

struct MetronomeOptions: View {
    @Environment(Metronome.self) private var metronome
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        let tempo = Binding { Double(settings.value.metronome.bpm) } set: { settings.value.metronome.bpm = Int($0.rounded()) }
        Form {
            LabeledContent("Tempo") {
                HStack {
                    Slider(value: tempo, in: Double(MetronomeSettings.tempoRange.lowerBound)...Double(MetronomeSettings.tempoRange.upperBound))
                        .labelsHidden()
                    Stepper("\(settings.value.metronome.bpm) BPM", value: $settings.value.metronome.bpm,
                            in: MetronomeSettings.tempoRange)
                        .monospacedDigit()
                        .fixedSize()
                }
            }
            Picker("Accent", selection: $settings.value.metronome.beatsPerBar) {
                ForEach(MetronomeSettings.beatsPerBarChoices, id: \.self) { beats in
                    Text(beats == 1 ? "None" : "Every \(beats) beats").tag(beats)
                }
            }
            LabeledContent("Volume") { Slider(value: $settings.value.metronome.volume, in: 0...1).labelsHidden() }
            LabeledContent("Beat") { BeatLights() }
            if let problem = metronome.problem {
                Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 400)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// One dot per beat of the bar, the current one lit in time with the click.
struct BeatLights: View {
    @Environment(Metronome.self) private var metronome

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !metronome.isRunning)) { _ in
            let count = metronome.settings.beatsPerBar
            let current = metronome.grid.map { Int($0.beat(at: .now).rounded(.down)) }.flatMap { $0 < 0 ? nil : $0 % count }
            HStack(spacing: 8) {
                ForEach(0..<count, id: \.self) { beat in
                    Circle()
                        .fill(beat == current ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary))
                        .frame(width: 12, height: 12)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
