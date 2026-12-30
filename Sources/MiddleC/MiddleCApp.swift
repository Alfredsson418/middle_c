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
            Snapshots.render(to: URL(fileURLWithPath: args[flag + 1]), only: args.dropFirst(flag + 2).first ?? "")
            return
        }
        if let index = args.firstIndex(of: "--band-samples"), args.indices.contains(index + 1) {
            let folder = URL(filePath: args[index + 1])
            Task { @MainActor in
                do { try await SoundCheck.writeBandSamples(to: folder) } catch { print("✘ \(error)"); exit(1) }
                exit(0)
            }
            RunLoop.main.run()
        }
        if args.contains("--sound-check") {
            Task { @MainActor in
                await SoundCheck.run()
                exit(0)
            }
            RunLoop.main.run()
        }
        MiddleCApp.main()
    }
}

struct MiddleCApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var settings: SettingsStore
    @State private var input: InputHub
    @State private var quiz: QuizController
    @State private var geography: GeographyController
    @State private var playBack: PlayBackController
    @State private var intervals: IntervalController
    @State private var scales: ScaleController
    @State private var scaleRuns: ScaleRunController
    @State private var tunes: TuneController
    @State private var backings: BackingController
    @State private var dynamics: DynamicsController
    @State private var connection: ConnectionController
    @State private var ornaments: OrnamentController
    @State private var crossRhythm: CrossRhythmController
    @State private var improvisation: ImprovisationController
    @State private var chords: ChordController
    @State private var keySignatures: KeySignatureController
    @State private var sightReading: SightReadingController
    @State private var endless: EndlessController
    @State private var endlessRhythm: EndlessRhythmController
    @State private var endlessEar: EndlessEarController
    @State private var endlessChords: EndlessChordController
    @State private var rhythm: RhythmController
    @State private var drums: DrumController
    @State private var songs: SongController
    @State private var library: SongLibrary
    @State private var lessons: LessonStore
    @State private var lessonInput: LessonInput
    @State private var stats: StatsController
    @State private var daily: DailyController
    @State private var reminders: ReminderController
    @State private var path: PathController
    @State private var milestones: MilestoneController
    @State private var sound: SoundController
    @State private var metronome = Metronome()
    @State private var drone = Drone()
    @State private var band: Band
    @State private var calls: CallController

    init() {
        let settings = SettingsStore()
        let input = InputHub(debug: LaunchOptions.isDebug)
        _settings = State(initialValue: settings)
        _input = State(initialValue: input)
        // Debug runs (fake answers) keep their own stats file, so they don't skew real practice data.
        let bundleID = Bundle.main.bundleIdentifier ?? "com.middlec.app"
        let stats = StatsController(bundleID: LaunchOptions.isDebug ? bundleID + ".debug" : bundleID)
        _stats = State(initialValue: stats)
        let sound = SoundController(settings: settings, input: input)
        _sound = State(initialValue: sound)
        _quiz = State(initialValue: QuizController(settings: settings, stats: stats, sound: sound, input: input))
        _geography = State(initialValue: .geography(settings: settings, stats: stats, sound: sound, input: input))
        _playBack = State(initialValue: .playBack(settings: settings, stats: stats, sound: sound, input: input))
        _intervals = State(initialValue: .intervals(settings: settings, stats: stats, sound: sound, input: input))
        _scales = State(initialValue: .scales(settings: settings, stats: stats, sound: sound, input: input))
        _scaleRuns = State(initialValue: .scaleRuns(settings: settings, stats: stats, input: input))
        let band = Band()
        _band = State(initialValue: band)
        _tunes = State(initialValue: TuneController(settings: settings, stats: stats, band: band, input: input))
        _backings = State(initialValue: BackingController(settings: settings, stats: stats, band: band, input: input))
        _dynamics = State(initialValue: DynamicsController(settings: settings, stats: stats, input: input))
        _connection = State(initialValue: ConnectionController(settings: settings, stats: stats, sound: sound, input: input))
        _crossRhythm = State(initialValue: CrossRhythmController(settings: settings, stats: stats, sound: sound, input: input))
        _ornaments = State(initialValue: OrnamentController(settings: settings, stats: stats, sound: sound, input: input))
        _calls = State(initialValue: CallController(settings: settings, stats: stats, band: band, input: input))
        _improvisation = State(initialValue: ImprovisationController(input: input, band: band))
        _chords = State(initialValue: .chords(settings: settings, stats: stats, sound: sound, input: input))
        _keySignatures = State(initialValue: .keySignatures(settings: settings, stats: stats, sound: sound, input: input))
        _sightReading = State(initialValue: .sightReading(settings: settings, stats: stats, sound: sound, input: input))
        _endless = State(initialValue: .endless(settings: settings, stats: stats, input: input))
        _endlessRhythm = State(initialValue: EndlessRhythmController(settings: settings, stats: stats, input: input))
        _endlessEar = State(initialValue: .endlessEar(settings: settings, stats: stats, sound: sound, input: input))
        _endlessChords = State(initialValue: .endlessChords(settings: settings, stats: stats, sound: sound, input: input))
        _rhythm = State(initialValue: RhythmController(settings: settings, stats: stats, input: input))
        _drums = State(initialValue: DrumController(settings: settings, stats: stats, sound: sound, input: input))
        _songs = State(initialValue: SongController(settings: settings, stats: stats, sound: sound, input: input))
        _library = State(initialValue: SongLibrary(bundleID: LaunchOptions.isDebug ? bundleID + ".debug" : bundleID))
        _lessonInput = State(initialValue: LessonInput(input: input))
        let path = PathController(settings: settings, stats: stats, sound: sound, band: band, input: input)
        _path = State(initialValue: path)
        let lessons = LessonStore()
        _lessons = State(initialValue: lessons)
        _milestones = State(initialValue: MilestoneController(stats: stats, lessons: lessons, path: path))
        _daily = State(initialValue: DailyController(settings: settings, stats: stats, path: path, lessons: lessons, input: input))
        let reminders = ReminderController(settings: settings, stats: stats)
        _reminders = State(initialValue: reminders)
        appDelegate.onWillFinishLaunching = { reminders.willFinishLaunching() }
        appDelegate.onTerminate = { sound.saveState() }
    }

    private static let mainWindowID = "main"

    var body: some Scene {
        Window("Middle C", id: Self.mainWindowID) {
            ContentView()
                .environment(settings)
                .environment(input)
                .environment(quiz)
                .environment(geography)
                .environment(playBack)
                .environment(intervals)
                .environment(scales)
                .environment(scaleRuns)
                .environment(tunes)
                .environment(backings)
                .environment(dynamics)
                .environment(connection)
                .environment(ornaments)
                .environment(crossRhythm)
                .environment(improvisation)
                .environment(chords)
                .environment(keySignatures)
                .environment(sightReading)
                .environment(endless)
                .environment(endlessRhythm)
                .environment(endlessEar)
                .environment(endlessChords)
                .environment(rhythm)
                .environment(drums)
                .environment(songs)
                .environment(library)
                .environment(daily)
                .environment(path)
                .environment(milestones)
                .environment(reminders)
                .environment(lessons)
                .environment(lessonInput)
                .environment(stats)
                .environment(sound)
                .environment(drone)
                .environment(band)
                .environment(calls)
                .environment(metronome)
                .task { input.start() }
                // Paused from when the monitor comes to the front until this window does, or the monitor closes.
                .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { note in
                    switch (note.object as? NSWindow)?.identifier?.rawValue {
                    case InputMonitorView.windowID: input.setPracticePaused(true)
                    case Self.mainWindowID: input.setPracticePaused(false)
                    default: break
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: NSWindow.willCloseNotification)) { note in
                    if (note.object as? NSWindow)?.identifier?.rawValue == InputMonitorView.windowID { input.setPracticePaused(false) }
                }
                .onChange(of: lessons.progress.completed) { milestones.check() }
                .onChange(of: path.progress) { milestones.check() }
                .onChange(of: settings.value.daily, initial: true) { reminders.update() }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    reminders.update()
                }
                .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: DispatchQueue.main)) { _ in
                    reminders.update()
                }
                .onChange(of: settings.value.metronome, initial: true) { _, value in metronome.apply(value) }
                .task(id: settings.value) { await sound.apply(settings.value) }
                .onChange(of: settings.value.musicalTypingEnabled, initial: true) { _, enabled in
                    input.musicalTyping.isEnabled = enabled
                }
        }
        .defaultSize(width: 960, height: 640)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About Middle C") { AboutPanel.show() }
            }
            CommandGroup(replacing: .importExport) {
                ExportMusicXMLCommand()
                Menu("Export Statistics") { StatsExportButtons(stats: stats) }
            }
            CommandGroup(replacing: .printItem) {
                PrintCheatSheetCommand()
            }
        }

        // Listed in the Window menu by itself.
        Window("Input Monitor", id: InputMonitorView.windowID) {
            InputMonitorView()
                .environment(settings)
                .environment(input)
        }
        .defaultSize(width: 860, height: 520)
        .keyboardShortcut("i", modifiers: [.command, .option])
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)

        Settings {
            SettingsView()
                .environment(settings)
                .environment(stats)
                .environment(sound)
                .environment(reminders)
        }
    }
}

enum LaunchOptions {
    /// `make run ARGS=--debug`, or `MIDDLEC_DEBUG=1`.
    static let isDebug = CommandLine.arguments.contains("--debug")
        || ProcessInfo.processInfo.environment["MIDDLEC_DEBUG"] == "1"

    /// `--open noteID.practice`: the sidebar page to show at launch (for screenshots); a `SidebarItem` raw value,
    /// or `inputMonitor` for that window.
    static let openPage: String? = {
        let args = CommandLine.arguments
        guard let flag = args.firstIndex(of: "--open"), args.indices.contains(flag + 1) else { return nil }
        return args[flag + 1]
    }()
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var onWillFinishLaunching: (@MainActor () -> Void)?
    /// Saves plugin state on quit.
    var onTerminate: (@MainActor () -> Void)?

    func applicationWillFinishLaunching(_ notification: Notification) {
        onWillFinishLaunching?()
    }

    func applicationWillTerminate(_ notification: Notification) {
        MainActor.assumeIsolated { onTerminate?() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // When launched from a terminal the app isn't brought to the front automatically.
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
