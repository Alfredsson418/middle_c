import MiddleCCore
import SwiftUI

/// One practice mode: a row in the sidebar, with Lessons, Practice and Statistics as pages.
/// Adding a mode means adding an entry to `PracticeMode.all`; the sidebar and detail view follow.
struct PracticeMode: Identifiable {
    /// The sidebar's headings, in order.
    enum Group: String, CaseIterable {
        case reading = "Reading", theory = "Theory", keyboard = "Keyboard & Ear"
    }

    /// Stable id, used in the saved sidebar selection (and matching the mode's stats prefix).
    let id: String
    let title: String
    let group: Group
    let symbol: String
    let lessons: [Lesson]
    let practice: @MainActor () -> AnyView
    /// Nil while the mode has no statistics page yet.
    let statistics: (@MainActor () -> AnyView)?

    /// The pages it has: lessons and statistics only once the mode has them.
    var pages: [SidebarItem.Page] {
        SidebarItem.Page.allCases.filter { page in
            switch page {
            case .lessons: !lessons.isEmpty
            case .practice: true
            case .statistics: statistics != nil
            }
        }
    }

    /// In sidebar order.
    static let all: [PracticeMode] = [
        PracticeMode(id: "noteID", title: "Note Identification", group: .reading,
                     symbol: "music.note",
                     lessons: NoteIdentificationLessons.all,
                     practice: { AnyView(PracticeView()) }, statistics: { AnyView(StatisticsView()) }),
        PracticeMode(id: "intervals", title: "Interval Reading", group: .reading,
                     symbol: "arrow.up.and.down",
                     lessons: IntervalLessons.all,
                     practice: { AnyView(IntervalPracticeView()) }, statistics: { AnyView(IntervalStatisticsView()) }),
        PracticeMode(id: "sightReading", title: "Sight-Reading Phrases", group: .reading,
                     symbol: "music.quarternote.3",
                     lessons: SightReadingLessons.all,
                     practice: { AnyView(SightReadingPracticeView()) }, statistics: { AnyView(SightReadingStatisticsView()) }),
        PracticeMode(id: "rhythm", title: "Rhythm Reading", group: .reading,
                     symbol: "metronome",
                     lessons: RhythmLessons.all,
                     practice: { AnyView(RhythmPracticeView()) }, statistics: { AnyView(RhythmStatisticsView()) }),
        PracticeMode(id: "scales", title: "Scale Identification", group: .theory,
                     symbol: "stairs",
                     lessons: ScaleLessons.all,
                     practice: { AnyView(ScalePracticeView()) }, statistics: { AnyView(ScaleStatisticsView()) }),
        PracticeMode(id: "chords", title: "Chord Identification", group: .theory,
                     symbol: "pianokeys.inverse",
                     lessons: ChordLessons.all,
                     practice: { AnyView(ChordPracticeView()) }, statistics: { AnyView(ChordStatisticsView()) }),
        PracticeMode(id: "keySignatures", title: "Key Signatures", group: .theory,
                     symbol: "music.note.list",
                     lessons: KeySignatureLessons.all,
                     practice: { AnyView(KeySignaturePracticeView()) }, statistics: { AnyView(KeySignatureStatisticsView()) }),
        PracticeMode(id: "geography", title: "Keyboard Geography", group: .keyboard,
                     symbol: "hand.point.up.left",
                     lessons: KeyboardGeographyLessons.all,
                     practice: { AnyView(GeographyPracticeView()) }, statistics: { AnyView(GeographyStatisticsView()) }),
        PracticeMode(id: ScaleRunItem.mode, title: "Scale Practice", group: .keyboard,
                     symbol: "waveform.path",
                     lessons: ScalePracticeLessons.all,
                     practice: { AnyView(ScaleRunView()) }, statistics: { AnyView(ScaleRunStatisticsView()) }),
        PracticeMode(id: "playBack", title: "Play It Back", group: .keyboard,
                     symbol: "ear",
                     lessons: PlayBackLessons.all,
                     practice: { AnyView(PlayBackPracticeView()) }, statistics: { AnyView(PlayBackStatisticsView()) }),
    ]

    static func mode(id: String) -> PracticeMode? { all.first { $0.id == id } }
    static func title(of id: String) -> String { mode(id: id)?.title ?? (id == SongSettings.mode ? "Songs" : id) }
}

/// What the window shows: a page of a practice mode, or a page of its own.
enum SidebarItem: Hashable, RawRepresentable {
    enum Page: String, CaseIterable {
        case lessons, practice, statistics
        var title: String { rawValue.capitalized }
    }

    case today
    case path, progress
    case piano, songs
    case mode(String, Page)

    static let defaultItem = SidebarItem.mode("noteID", .practice)

    /// "noteID.practice", "piano", … (kept in `@SceneStorage`).
    var rawValue: String {
        switch self {
        case .mode(let id, let page): "\(id).\(page.rawValue)"
        case .piano: "piano"
        case .songs: "songs"
        case .today: "today"
        case .path: "path"
        case .progress: "progress"
        }
    }

    init?(rawValue: String) {
        switch rawValue {
        case "piano": self = .piano
        case "songs": self = .songs
        case "today": self = .today
        case "path": self = .path
        case "progress": self = .progress
        default:
            let parts = rawValue.split(separator: ".", maxSplits: 1).map(String.init)
            guard parts.count == 2, let mode = PracticeMode.mode(id: parts[0]),
                  let page = Page(rawValue: parts[1]), mode.pages.contains(page) else { return nil }
            self = .mode(parts[0], page)
        }
    }
}

/// The page each mode was last on, so its row in the sidebar goes back there. Practice until then.
struct LastPages: RawRepresentable {
    private var pages: [String: SidebarItem.Page] = [:]

    init() {}

    /// "chords.statistics rhythm.lessons"
    init?(rawValue: String) {
        for word in rawValue.split(separator: " ") {
            if case .mode(let id, let page) = SidebarItem(rawValue: String(word)) { pages[id] = page }
        }
    }

    var rawValue: String {
        pages.map { SidebarItem.mode($0.key, $0.value).rawValue }.sorted().joined(separator: " ")
    }

    subscript(id: String) -> SidebarItem.Page {
        get { pages[id] ?? .practice }
        set { pages[id] = newValue }
    }
}

struct ContentView: View {
    /// Remembered per window across launches.
    @SceneStorage("sidebarSelection") private var selection: SidebarItem = .defaultItem
    @SceneStorage("lastPages") private var lastPages = LastPages()
    @Environment(SoundController.self) private var sound
    @Environment(DailyController.self) private var daily
    @Environment(PathController.self) private var path
    @Environment(InputHub.self) private var input
    @Environment(ReminderController.self) private var reminders
    @Environment(\.openWindow) private var openWindow

    /// A row is Today, Learning Path, Progress, Piano, Songs or a mode, whichever of its pages is showing.
    private enum Row: Hashable { case today, path, progress, piano, songs, mode(String) }

    private var row: Binding<Row?> {
        Binding {
            switch selection {
            case .today: .today
            case .path: .path
            case .progress: .progress
            case .piano: .piano
            case .songs: .songs
            case .mode(let id, _): .mode(id)
            }
        } set: { row in
            switch row {
            case .today: selection = .today
            case .path: selection = .path
            case .progress: selection = .progress
            case .piano: selection = .piano
            case .songs: selection = .songs
            case .mode(let id): selection = .mode(id, lastPages[id])
            case nil: break
            }
        }
    }

    /// Whether the page listens to what you play, beyond showing it.
    private var takesAnswers: Bool {
        switch selection {
        case .mode(_, let page): page != .statistics
        case .today: daily.isRunning
        case .path: !path.route.isEmpty
        case .songs: true
        case .piano, .progress: false
        }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: row) {
                Label("Today", systemImage: "calendar").tag(Row.today)
                Label("Learning Path", systemImage: "signpost.right").tag(Row.path)
                Label("Progress", systemImage: "chart.bar.xaxis").tag(Row.progress)
                Label("Piano", systemImage: "pianokeys").tag(Row.piano)
                Label("Songs", systemImage: "music.pages").tag(Row.songs)
                ForEach(PracticeMode.Group.allCases, id: \.self) { group in
                    Section(group.rawValue) {
                        ForEach(PracticeMode.all.filter { $0.group == group }) { mode in
                            Label(mode.title, systemImage: mode.symbol).tag(Row.mode(mode.id))
                        }
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 210)
        } detail: {
            detail
                .overlay(alignment: .top) {
                    if input.isPracticePaused, takesAnswers { PracticePausedNote() }
                }
                .safeAreaInset(edge: .top, spacing: 0) {
                    VStack(spacing: 0) {
                        if sound.showsMIDIEchoHint { MIDIEchoHint() }
                        if case .mode(let id, let page) = selection, let mode = PracticeMode.mode(id: id) {
                            PageBar(mode: mode, page: Binding { page } set: { selection = .mode(id, $0) })
                        }
                    }
                }
        }
        .onChange(of: selection) {
            if case .mode(let id, let page) = selection { lastPages[id] = page }
        }
        .onAppear {
            if LaunchOptions.openPage == InputMonitorView.windowID { openWindow(id: InputMonitorView.windowID) }
            if let page = LaunchOptions.openPage.flatMap(SidebarItem.init(rawValue:)) { selection = page }
        }
        // A reminder was clicked, perhaps to open the app.
        .onChange(of: reminders.opensToday, initial: true) {
            guard reminders.opensToday else { return }
            selection = .today
            reminders.opensToday = false
        }
    }

    @ViewBuilder private var detail: some View {
        switch selection {
        case .mode(let id, let page):
            if let mode = PracticeMode.mode(id: id) {
                switch page {
                case .lessons:
                    LessonsView(section: mode.title, lessons: mode.lessons) { selection = .mode(id, .practice) }
                        .id(id)
                case .practice: mode.practice()
                case .statistics: mode.statistics?()
                }
            }
        case .piano: PianoView()
        case .songs: SongsView()
        case .path: PathView()
        case .progress: ProgressPage()
        case .today:
            if daily.isRunning, let session = daily.session { DailySessionView(session: session) } else { TodayView() }
        }
    }
}

/// Switches between a mode's lessons, practice and statistics. Below the toolbar, which the modes' own controls fill.
private struct PageBar: View {
    let mode: PracticeMode
    @Binding var page: SidebarItem.Page

    var body: some View {
        VStack(spacing: 0) {
            Picker("Page", selection: $page) {
                ForEach(mode.pages, id: \.self) { Text($0.title) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity)
            Divider()
        }
        .background(.bar)
    }
}

/// Why nothing happens here while you play into the Input Monitor. Floats, so the page doesn't jump.
private struct PracticePausedNote: View {
    var body: some View {
        Label("Practice is paused while you use the Input Monitor", systemImage: "pause.circle.fill")
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(.regularMaterial, in: .capsule)
            .padding(.top, 10)
            .allowsHitTesting(false)
    }
}
