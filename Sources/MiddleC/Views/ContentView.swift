import MiddleCCore
import SwiftUI

/// One practice mode: a row in the sidebar, with Lessons, Practice and Statistics as pages.
/// Adding a mode means adding an entry to `PracticeMode.all`; the sidebar and detail view follow.
struct PracticeMode: Identifiable {
    /// The sidebar's headings, in order.
    enum Group: String, CaseIterable {
        case reading = "Reading", theory = "Theory", keyboard = "Keyboard & Ear", drums = "Practice"
    }

    /// Stable id, used in the saved sidebar selection (and matching the mode's stats prefix).
    let id: String
    let title: String
    /// Nil for one with a row of its own, above the headings.
    let group: Group?
    let symbol: String
    let lessons: [Lesson]
    /// Nil for one with only lessons, about what the app can't judge.
    let practice: (@MainActor () -> AnyView)?
    /// Nil while the mode has no statistics page yet.
    let statistics: (@MainActor () -> AnyView)?

    var instrument: Instrument { Instrument(mode: id) }

    /// The pages it has: lessons and statistics only once the mode has them.
    var pages: [SidebarItem.Page] {
        SidebarItem.Page.allCases.filter { page in
            switch page {
            case .lessons: !lessons.isEmpty
            case .practice: practice != nil
            case .statistics: statistics != nil
            }
        }
    }

    /// The page to open first.
    var firstPage: SidebarItem.Page { practice == nil ? .lessons : .practice }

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
        PracticeMode(id: CrossRhythmItem.mode, title: "Two Against Three", group: .keyboard,
                     symbol: "point.3.connected.trianglepath.dotted",
                     lessons: CrossRhythmLessons.all,
                     practice: { AnyView(CrossRhythmPracticeView()) }, statistics: { AnyView(CrossRhythmStatisticsView()) }),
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
        PracticeMode(id: TuneItem.mode, title: "First Tunes", group: .keyboard,
                     symbol: "hand.raised.fingers.spread",
                     lessons: FirstTunesLessons.all,
                     practice: { AnyView(FirstTunesView()) }, statistics: { AnyView(FirstTunesStatisticsView()) }),
        PracticeMode(id: BackingItem.mode, title: "Chord Backing", group: .keyboard,
                     symbol: "music.mic",
                     lessons: BackingLessons.all,
                     practice: { AnyView(BackingPracticeView()) }, statistics: { AnyView(BackingStatisticsView()) }),
        PracticeMode(id: "geography", title: "Keyboard Geography", group: .keyboard,
                     symbol: "hand.point.up.left",
                     lessons: KeyboardGeographyLessons.all,
                     practice: { AnyView(GeographyPracticeView()) }, statistics: { AnyView(GeographyStatisticsView()) }),
        PracticeMode(id: ScaleRunItem.mode, title: "Scale Practice", group: .keyboard,
                     symbol: "waveform.path",
                     lessons: ScalePracticeLessons.all,
                     practice: { AnyView(ScaleRunView()) }, statistics: { AnyView(ScaleRunStatisticsView()) }),
        PracticeMode(id: DynamicsItem.mode, title: "Loud and Soft", group: .keyboard,
                     symbol: "speaker.wave.3",
                     lessons: DynamicsLessons.all,
                     practice: { AnyView(DynamicsPracticeView()) }, statistics: { AnyView(DynamicsStatisticsView()) }),
        PracticeMode(id: ConnectionItem.mode, title: "Legato and Pedal", group: .keyboard,
                     symbol: "link",
                     lessons: ConnectionLessons.all,
                     practice: { AnyView(ConnectionPracticeView()) }, statistics: { AnyView(ConnectionStatisticsView()) }),
        PracticeMode(id: OrnamentItem.mode, title: "Ornaments", group: .keyboard,
                     symbol: "sparkle",
                     lessons: OrnamentLessons.all,
                     practice: { AnyView(OrnamentPracticeView()) }, statistics: { AnyView(OrnamentStatisticsView()) }),
        PracticeMode(id: "playBack", title: "Play It Back", group: .keyboard,
                     symbol: "ear",
                     lessons: PlayBackLessons.all,
                     practice: { AnyView(PlayBackPracticeView()) }, statistics: { AnyView(PlayBackStatisticsView()) }),
        PracticeMode(id: TechniqueLessons.mode, title: "Technique", group: .keyboard, symbol: "figure.seated.side.right",
                     lessons: TechniqueLessons.all, practice: nil, statistics: nil),
        // Its results also show under Sight-Reading Phrases, and its level on the page itself.
        PracticeMode(id: EndlessSettings.mode, title: "Endless", group: nil, symbol: "infinity", lessons: [],
                     practice: { AnyView(EndlessView()) }, statistics: nil),
        PracticeMode(id: DrumSettings.padsMode, title: "Pads", group: .drums,
                     symbol: "square.grid.3x3.fill",
                     lessons: DrumLessons.forPads,
                     practice: { AnyView(DrumPracticeView(exercise: .pads)) }, statistics: { AnyView(PadStatisticsView()) }),
        PracticeMode(id: DrumSettings.groovesMode, title: "Grooves", group: .drums,
                     symbol: "metronome",
                     lessons: DrumLessons.forGrooves,
                     practice: { AnyView(DrumPracticeView(exercise: .grooves)) }, statistics: { AnyView(GrooveStatisticsView()) }),
    ]

    static func modes(of instrument: Instrument) -> [PracticeMode] { all.filter { $0.instrument == instrument } }
    /// Those that can be practised: for daily sessions and statistics.
    static func practised(on instrument: Instrument) -> [PracticeMode] { modes(of: instrument).filter { $0.practice != nil } }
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
    case piano, jam, songs
    case mode(String, Page)

    static let defaultItem = SidebarItem.mode("noteID", .practice)

    /// Where an instrument starts.
    static func first(of instrument: Instrument) -> SidebarItem {
        PracticeMode.modes(of: instrument).first.map { .mode($0.id, $0.firstPage) } ?? .today
    }

    /// The instrument it belongs to; nil for pages every instrument has.
    var instrument: Instrument? {
        switch self {
        case .today, .progress: nil
        case .path, .piano, .jam, .songs: .piano
        case .mode(let id, _): Instrument(mode: id)
        }
    }

    /// "noteID.practice", "piano", … (kept in `@SceneStorage`).
    var rawValue: String {
        switch self {
        case .mode(let id, let page): "\(id).\(page.rawValue)"
        case .piano: "piano"
        case .jam: "jam"
        case .songs: "songs"
        case .today: "today"
        case .path: "path"
        case .progress: "progress"
        }
    }

    init?(rawValue: String) {
        switch rawValue {
        case "piano": self = .piano
        case "jam": self = .jam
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
        get { pages[id] ?? PracticeMode.mode(id: id)?.firstPage ?? .practice }
        set { pages[id] = newValue }
    }
}

/// The last page of each instrument, to go back to when it's chosen again.
struct LastPlaces: RawRepresentable {
    private var places: [Instrument: SidebarItem] = [:]

    init() {}

    /// "piano=rhythm.lessons drums=drumGrooves.practice"
    init?(rawValue: String) {
        for word in rawValue.split(separator: " ") {
            let parts = word.split(separator: "=").map(String.init)
            if parts.count == 2, let instrument = Instrument(rawValue: parts[0]) { places[instrument] = SidebarItem(rawValue: parts[1]) }
        }
    }

    var rawValue: String { places.map { "\($0.key.rawValue)=\($0.value.rawValue)" }.sorted().joined(separator: " ") }

    subscript(instrument: Instrument) -> SidebarItem {
        get { places[instrument] ?? .first(of: instrument) }
        set { places[instrument] = newValue }
    }
}

struct ContentView: View {
    /// Remembered per window across launches.
    @SceneStorage("sidebarSelection") private var selection: SidebarItem = .defaultItem
    @SceneStorage("lastPages") private var lastPages = LastPages()
    @SceneStorage("lastPlaces") private var lastPlaces = LastPlaces()
    @Environment(SettingsStore.self) private var settings
    @Environment(SoundController.self) private var sound
    @Environment(DailyController.self) private var daily
    @Environment(PathController.self) private var path
    @Environment(InputHub.self) private var input
    @Environment(ReminderController.self) private var reminders
    @Environment(\.openWindow) private var openWindow
    @State private var columns = NavigationSplitViewVisibility.automatic

    /// A row is Today, Learning Path, Progress, Piano, Jam, Songs or a mode, whichever of its pages is showing.
    private enum Row: Hashable { case today, path, progress, piano, jam, songs, mode(String) }

    private var row: Binding<Row?> {
        Binding {
            switch selection {
            case .today: .today
            case .path: .path
            case .progress: .progress
            case .piano: .piano
            case .jam: .jam
            case .songs: .songs
            case .mode(let id, _): .mode(id)
            }
        } set: { row in
            switch row {
            case .today: selection = .today
            case .path: selection = .path
            case .progress: selection = .progress
            case .piano: selection = .piano
            case .jam: selection = .jam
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
        case .jam, .songs: true
        case .piano, .progress: false
        }
    }

    private var instrument: Binding<Instrument> {
        Binding { settings.value.instrument } set: { chosen in
            guard chosen != settings.value.instrument else { return }
            daily.change(to: chosen)
            // Today and Progress stay, showing the new instrument.
            if selection.instrument != nil { selection = lastPlaces[chosen] }
        }
    }

    /// Pages opened from elsewhere, or restored, bring their instrument along.
    private func selected() {
        if case .mode(let id, let page) = selection { lastPages[id] = page }
        guard let owner = selection.instrument else { return }
        lastPlaces[owner] = selection
        daily.change(to: owner)
    }

    var body: some View {
        NavigationSplitView(columnVisibility: $columns) {
            List(selection: row) {
                Label("Today", systemImage: "calendar").tag(Row.today)
                let instrument = settings.value.instrument, modes = PracticeMode.modes(of: instrument)
                if instrument == .piano { Label("Learning Path", systemImage: "signpost.right").tag(Row.path) }
                ForEach(modes.filter { $0.group == nil }) { Label($0.title, systemImage: $0.symbol).tag(Row.mode($0.id)) }
                Label("Progress", systemImage: "chart.bar.xaxis").tag(Row.progress)
                if instrument == .piano {
                    Label("Play Freely", systemImage: "pianokeys").tag(Row.piano)
                    Label("Jam", systemImage: "guitars").tag(Row.jam)
                    Label("Songs", systemImage: "music.pages").tag(Row.songs)
                }
                ForEach(PracticeMode.Group.allCases.filter { group in modes.contains { $0.group == group } }, id: \.self) { group in
                    Section(group.rawValue) {
                        ForEach(modes.filter { $0.group == group }) { mode in
                            Label(mode.title, systemImage: mode.symbol).tag(Row.mode(mode.id))
                        }
                    }
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) { InstrumentPicker(instrument: instrument) }
            // Here it's out of the way of what's being played.
            .safeAreaInset(edge: .bottom, spacing: 0) { MilestoneNotice() }
            .navigationSplitViewColumnWidth(min: 190, ideal: 210)
        } detail: {
            detail
                .overlay(alignment: .top) {
                    if input.isPracticePaused, takesAnswers { PracticePausedNote() }
                }
                .overlay(alignment: .topTrailing) { if columns == .detailOnly { MilestoneNotice() } }
                .safeAreaInset(edge: .top, spacing: 0) {
                    VStack(spacing: 0) {
                        if sound.showsMIDIEchoHint { MIDIEchoHint() }
                        if case .mode(let id, let page) = selection, let mode = PracticeMode.mode(id: id), mode.pages.count > 1 {
                            PageBar(mode: mode, page: Binding { page } set: { selection = .mode(id, $0) })
                        }
                    }
                }
        }
        .onChange(of: selection) { selected() }
        .onAppear {
            if LaunchOptions.openPage == InputMonitorView.windowID { openWindow(id: InputMonitorView.windowID) }
            if let page = LaunchOptions.openPage.flatMap(SidebarItem.init(rawValue:)) { selection = page }
            selected()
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
                    LessonsView(section: mode.title, lessons: mode.lessons,
                                onPractise: mode.practice == nil ? nil : { selection = .mode(id, .practice) })
                        .id(id)
                case .practice: mode.practice?().environment(\.openPage) { selection = $0 }
                case .statistics: mode.statistics?()
                }
            }
        case .piano: PianoView()
        case .jam: JamView()
        case .songs: SongsView()
        case .path: PathView { selection = $0 }
        case .progress: ProgressPage()
        case .today:
            if daily.isRunning, let session = daily.session { DailySessionView(session: session) } else { TodayView { selection = $0 } }
        }
    }
}

/// Opens another page. Nil where leaving would interrupt something: a daily session, a learning path.
private struct OpenPageKey: EnvironmentKey {
    static let defaultValue: (@MainActor @Sendable (SidebarItem) -> Void)? = nil
}

extension EnvironmentValues {
    var openPage: (@MainActor @Sendable (SidebarItem) -> Void)? {
        get { self[OpenPageKey.self] }
        set { self[OpenPageKey.self] = newValue }
    }
}

/// What the app is for right now, above everything it decides.
private struct InstrumentPicker: View {
    @Binding var instrument: Instrument

    var body: some View {
        Picker("Instrument", selection: $instrument) {
            ForEach(Instrument.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) }
        }
        .pickerStyle(.menu)
        .labelStyle(.titleAndIcon)
        .labelsHidden()
        .controlSize(.large)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .help("Choose what to practise on")
    }
}

extension Instrument {
    var symbol: String {
        switch self {
        case .piano: "pianokeys"
        case .drums: "square.grid.3x3.fill"
        }
    }
}

/// Switches between a mode's lessons, practice and statistics. Below the toolbar, which the modes' own controls fill.
private struct PageBar: View {
    let mode: PracticeMode
    @Binding var page: SidebarItem.Page

    var body: some View {
        ChoiceBar(title: "Page", choices: mode.pages, selection: $page) { $0.title }
    }
}

/// Parts of a page, right under the toolbar.
struct ChoiceBar<Choice: Hashable>: View {
    let title: String
    let choices: [Choice]
    @Binding var selection: Choice
    let name: (Choice) -> String

    var body: some View {
        VStack(spacing: 0) {
            Picker(title, selection: $selection) {
                ForEach(choices, id: \.self) { Text(name($0)) }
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
