import SwiftUI

/// Shown once, the first time a MIDI keyboard is played while its notes aren't echoed: a controller with no
/// sound of its own would otherwise just seem broken. A banner, not an alert, so it doesn't interrupt playing.
struct MIDIEchoHint: View {
    @Environment(SoundController.self) private var sound

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "pianokeys")
                    .font(.title2)
                    .foregroundStyle(.tint)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Play your MIDI keyboard’s notes through Middle C?")
                        .font(.headline)
                    Text("Turn this on if your keyboard has no sound of its own. You can change it later in Settings → Sound.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                // Not `fixedSize`: at the narrowest width that wraps to a huge minimum height, and the window grows.
                .lineLimit(2)
                Spacer(minLength: 12)
                Button("No Thanks") { sound.answerMIDIEchoHint(turnOn: false) }
                Button("Turn On") { sound.answerMIDIEchoHint(turnOn: true) }
                    .buttonStyle(.borderedProminent)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            Divider()
        }
        .background(.bar)
    }
}
