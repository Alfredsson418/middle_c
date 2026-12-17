import SwiftUI

/// The standard macOS Settings window (⌘,). Practice settings are filled in from milestone 4 on.
struct SettingsView: View {
    var body: some View {
        TabView {
            Tab("Practice", systemImage: "music.note") {
                Form {
                    Text("Clef, range and accidental settings arrive with the quiz.")
                        .foregroundStyle(.secondary)
                }
                .formStyle(.grouped)
            }
        }
        .frame(width: 460, height: 300)
    }
}
