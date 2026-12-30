import MiddleCCore
import SwiftUI

/// The player's own chord, while the band goes along with it.
struct FollowedChord: View {
    let chord: Chord?
    var showsNotes = true

    var body: some View {
        VStack(spacing: 4) {
            Text(chord?.symbol ?? "Play a chord").font(.system(size: 40, weight: .semibold, design: .rounded))
            if chord == nil || showsNotes {
                Text(chord.map { $0.tones.map(\.description).joined(separator: " ") } ?? "Three notes or more, any time. The bass goes along.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// A menu for each bar, with the scale's chords.
struct OwnChordsEditor: View {
    @Binding var band: BandSettings
    let scale: MiddleCCore.Scale

    var body: some View {
        let choices = BandTune.choices(in: scale, style: band.style)
        VStack(alignment: .leading, spacing: 10) {
            Stepper("\(band.ownLength) bars", value: $band.ownLength, in: BandSettings.ownLengths)
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                ForEach(Array(stride(from: 0, to: band.ownLength, by: 4)), id: \.self) { row in
                    GridRow {
                        ForEach(row..<row + 4, id: \.self) { bar in
                            if bar < band.ownLength {
                                Picker("Bar \(bar + 1)", selection: Binding { band.ownChords[min(bar, band.ownLength - 1)] } set: { band.setChord($0, inBar: bar) }) {
                                    ForEach(choices.indices, id: \.self) { Text(choices[$0].symbol).tag($0 + 1) }
                                }
                                .labelsHidden()
                                .frame(width: 96)
                            } else {
                                Color.clear.frame(width: 96, height: 1)
                            }
                        }
                    }
                }
            }
            Text("These are the chords of \(scale.name). In another scale they move along.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }
}

/// The band's tempo, whether it follows the player, and its volume.
struct BandTempoMenu: View {
    @Binding var bpm: Int
    let range: ClosedRange<Int>
    /// Nil where it can't.
    let follows: Binding<Bool>?
    @Binding var volume: Double
    @Environment(Band.self) private var band
    @State private var isShown = false

    var body: some View {
        Button("\(band.isRunning && band.bpm > 0 ? band.bpm : bpm) BPM") { isShown = true }
            .monospacedDigit()
            .help("The band’s tempo and volume")
            .popover(isPresented: $isShown, arrowEdge: .bottom) {
                Form {
                    TempoRow(bpm: $bpm, range: range)
                    if let follows {
                        Toggle(isOn: follows) {
                            Text("Follow my playing")
                            Text("Starts at this tempo. A little faster after each round with nothing missing, and slower if it gets hard.")
                        }
                    }
                    LabeledContent("Volume") { Slider(value: $volume, in: 0...1).labelsHidden() }
                }
                .formStyle(.grouped)
                .scrollDisabled(true)
                .frame(width: 400)
                .fixedSize(horizontal: false, vertical: true)
            }
    }
}

/// The band's chords, four bars to a line, with the one being heard lit. A form with sections shows the one being played.
struct BandChart: View {
    let tune: BandTune
    let bar: Int?

    private var current: Int { bar.map(tune.section) ?? 0 }

    var body: some View {
        VStack(spacing: 10) {
            if tune.sections.count > 1 {
                HStack(spacing: 16) {
                    ForEach(tune.sections.indices, id: \.self) { index in
                        Text(tune.sections[index].title ?? "")
                            .fontWeight(index == current ? .semibold : .regular)
                            .foregroundStyle(index == current ? .primary : .tertiary)
                    }
                }
            }
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(104), spacing: 6), count: 4), spacing: 6) {
                ForEach(Array(tune.sections[current].bars), id: \.self) { index in
                    Text(tune.chords[index].symbol)
                        .font(.title3.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .foregroundStyle(index == bar ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                        .background(index == bar ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary.opacity(0.5)), in: .rect(cornerRadius: 6))
                }
            }
        }
        .fixedSize()
        .accessibilityElement()
        .accessibilityLabel("The band’s chords")
        .accessibilityValue(bar.map(description) ?? "Counting in")
    }

    private func description(_ bar: Int) -> String {
        let section = tune.sections[current]
        return (section.title.map { "\($0), " } ?? "") + "\(tune.chords[bar].name), bar \(bar - section.bars.lowerBound + 1) of \(section.bars.count)"
    }
}
