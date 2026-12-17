import AppKit
import SwiftUI

/// Entry point. `--snapshot <dir>` renders the custom-drawn views to PNGs and exits, a quick way to check
/// drawing changes from the terminal (and for agents, which can't see the screen).
@main
enum Main {
    @MainActor
    static func main() {
        let args = CommandLine.arguments
        if let flag = args.firstIndex(of: "--snapshot"), args.indices.contains(flag + 1) {
            Snapshots.render(to: URL(fileURLWithPath: args[flag + 1]))
            return
        }
        MiddleCApp.main()
    }
}

struct MiddleCApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var settings: SettingsStore
    @State private var input: InputHub
    @State private var quiz: QuizController

    init() {
        let settings = SettingsStore()
        let input = InputHub(debug: LaunchOptions.isDebug)
        _settings = State(initialValue: settings)
        _input = State(initialValue: input)
        _quiz = State(initialValue: QuizController(settings: settings, input: input))
    }

    var body: some Scene {
        Window("Middle C", id: "main") {
            ContentView()
                .environment(settings)
                .environment(input)
                .environment(quiz)
                .task { input.start() }
                .onChange(of: settings.value.musicalTypingEnabled, initial: true) { _, enabled in
                    input.musicalTyping.isEnabled = enabled
                }
        }
        .defaultSize(width: 960, height: 640)

        Settings {
            SettingsView()
                .environment(settings)
        }
    }
}

enum LaunchOptions {
    /// `make run ARGS=--debug`, or `MIDDLEC_DEBUG=1`.
    static let isDebug = CommandLine.arguments.contains("--debug")
        || ProcessInfo.processInfo.environment["MIDDLEC_DEBUG"] == "1"
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        // When launched from a terminal the app isn't brought to the front automatically.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
