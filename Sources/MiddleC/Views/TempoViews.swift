import MiddleCCore
import SwiftUI

/// The switch, in the toolbar of a mode that can be played with the beat.
struct TempoToolbar: ToolbarContent {
    @Binding var tempo: TempoSettings
    /// There's a beat to keep with these settings (a scale in any order has none).
    var isAvailable = true
    @Environment(\.hasFixedSetup) private var hasFixedSetup

    var body: some ToolbarContent {
        if !hasFixedSetup, isAvailable {
            ToolbarItem {
                Toggle("With the Beat", systemImage: "metronome", isOn: $tempo.isOn)
                    .help("Play one note per beat with the click, instead of at your own pace")
            }
        }
    }
}

/// Start and the tempo. Under the music, as the toolbar has no room for them in a small window.
struct TempoButtons: View {
    @Binding var tempo: TempoSettings
    let isRunning: Bool
    let startOrStop: () -> Void
    @State private var showsTempo = false

    var body: some View {
        HStack(spacing: 10) {
            Button(isRunning ? "Stop" : "Start", systemImage: isRunning ? "stop.fill" : "play.fill", action: startOrStop)
                .keyboardShortcut(.space, modifiers: [])
                .help(isRunning ? "Stop (Space)" : "Start the count-in (Space, or any key on the keyboard)")
            Button("\(tempo.bpm) BPM", systemImage: "metronome") { showsTempo = true }
                .monospacedDigit()
                .help("Tempo and click volume")
                .popover(isPresented: $showsTempo, arrowEdge: .bottom) { TempoPopover(tempo: $tempo) }
        }
    }
}

private struct TempoPopover: View {
    @Binding var tempo: TempoSettings
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            TempoRow(bpm: $tempo.bpm)
            LabeledContent("Click volume") { Slider(value: $settings.value.metronome.volume, in: 0...1).labelsHidden() }
            Text("How close counts as on the beat, and the sound delay, are the ones set for Rhythm Reading.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .formStyle(.grouped)
        .scrollDisabled(true)
        .frame(width: 400)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// What to do, the count-in and beats, then how it went.
struct TempoStatus: View {
    @Binding var tempo: TempoSettings
    let session: KeySession
    let result: TempoResult?
    /// Where the mistakes were.
    var detail: String?
    var instruction = "One note per beat."
    /// What a key does after a result, if it isn't the same one again until it's clean.
    var whatsNext: String?
    let startOrStop: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            message.frame(height: 44)
            TempoButtons(tempo: $tempo, isRunning: session.isRunning, startOrStop: startOrStop)
        }
    }

    private var message: some View {
        VStack(spacing: 4) {
            if session.isRunning {
                RhythmBeat(session: session, size: 36)
            } else if let result {
                Text([result.summary, detail].compactMap { $0 }.joined(separator: ", "))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(result.isClean ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
                Text(whatsNext ?? (result.isClean ? "Play any key for the next one" : "Play any key to try again, or press Return for another"))
                    .font(.callout)
                    .foregroundStyle(.tertiary)
            } else if let problem = session.metronome.problem {
                Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            } else {
                Text("\(instruction) Play any key, or press Space, to start the count-in")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

extension TempoResult.Mark {
    /// Under the note, where the staff has room for it.
    var symbol: String? {
        switch self {
        case .right: nil
        case .early: "arrow.left"
        case .late: "arrow.right"
        case .wrongKey, .missed: "xmark"
        }
    }

    /// Off the beat stands apart from a wrong key.
    var color: Color {
        switch self {
        case .right: .green
        case .early, .late: .orange
        case .wrongKey, .missed: .red
        }
    }
}

/// The tempo part of a mode's settings tab.
struct TempoSettingsSection: View {
    @Binding var tempo: TempoSettings

    var body: some View {
        Section {
            Toggle("Play with the beat", isOn: $tempo.isOn)
            if tempo.isOn { TempoRow(bpm: $tempo.bpm) }
        } header: {
            Text("Tempo")
        } footer: {
            Text("A bar is counted in, then you play: one note per beat, or the written rhythm. The music doesn’t wait: a note is right when both the key and the timing are. How close it has to be is set under Rhythm.")
        }
    }
}
