import AppKit
import SwiftUI

@main
struct MiddleCApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var input = InputHub(debug: LaunchOptions.isDebug)

    var body: some Scene {
        Window("Middle C", id: "main") {
            ContentView()
                .environment(input)
                .task { input.start() }
        }
        .defaultSize(width: 960, height: 620)

        Settings {
            SettingsView()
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
