import MiddleCCore
import SwiftUI

/// Toolbar items for the band: start/stop, and a popover with style, tempo and volume.
struct BandControl: View {
    let start: () -> Void
    @Environment(Band.self) private var band
    @Environment(SettingsStore.self) private var settings
    @State private var showsOptions = false

    var body: some View {
        ControlGroup {
            Button(band.isRunning ? "Stop Band" : "Start Band", systemImage: band.isRunning ? "stop.fill" : "music.quarternote.3") {
                if band.isRunning { band.stop() } else { start() }
            }
            .keyboardShortcut("b", modifiers: .command)
            .help(band.isRunning ? "Stop the band (⌘B)" : "Play with drums, bass and chords (⌘B)")
            Button(settings.value.scalePractice.band.style.title) { showsOptions = true }
                .help("The band’s style, tempo and volume")
                .popover(isPresented: $showsOptions, arrowEdge: .bottom) { BandOptions() }
        }
    }
}

private struct BandOptions: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Picker("Style", selection: Binding { settings.value.scalePractice.band.style } set: { settings.value.scalePractice.band.choose($0) }) {
                ForEach(BandStyle.allCases, id: \.self) { Text($0.title) }
            }
            .pickerStyle(.segmented)
            TempoRow(bpm: $settings.value.scalePractice.band.bpm, range: BandSettings.tempoRange)
            LabeledContent("Volume") { Slider(value: $settings.value.scalePractice.band.volume, in: 0...1).labelsHidden() }
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 400)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// The band's chords, four bars to a line, with the one being heard lit.
struct BandChart: View {
    let tune: BandTune
    let bar: Int?

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(104), spacing: 6), count: 4), spacing: 6) {
            ForEach(tune.chords.indices, id: \.self) { index in
                Text(tune.chords[index].symbol)
                    .font(.title3.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 34)
                    .foregroundStyle(index == bar ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                    .background(index == bar ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary.opacity(0.5)), in: .rect(cornerRadius: 6))
            }
        }
        .fixedSize()
        .accessibilityElement()
        .accessibilityLabel("The band’s chords")
        .accessibilityValue(bar.map { "\(tune.chords[$0].name), bar \($0 + 1) of \(tune.chords.count)" } ?? "Counting in")
    }
}
