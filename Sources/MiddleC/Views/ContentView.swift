import MiddleCCore
import SwiftUI

/// One practice mode as the sidebar sees it: a section with Lessons, Practice and Statistics.
/// Adding a mode means adding an entry to `PracticeMode.all`; the sidebar and detail view follow.
struct PracticeMode: Identifiable {
    /// Stable id, used in the saved sidebar selection (and matching the mode's stats prefix).
    let id: String
    let title: String
    let practiceSymbol: String
    let lessons: [Lesson]
    let practice: @MainActor () -> AnyView
    /// Nil while the mode has no statistics page yet.
    let statistics: (@MainActor () -> AnyView)?

    /// The pages in the sidebar: lessons and statistics only once the mode has them.
    var pages: [SidebarItem.Page] {
        SidebarItem.Page.allCases.filter { page in
            switch page {
            case .lessons: !lessons.isEmpty
            case .practice: true
            case .statistics: statistics != nil
            }
        }
    }

    static let all: [PracticeMode] = [
        PracticeMode(id: "noteID", title: "Note Identification", practiceSymbol: "music.note",
                     lessons: NoteIdentificationLessons.all,
                     practice: { AnyView(PracticeView()) }, statistics: { AnyView(StatisticsView()) }),
        PracticeMode(id: "geography", title: "Keyboard Geography", practiceSymbol: "hand.point.up.left",
                     lessons: KeyboardGeographyLessons.all,
                     practice: { AnyView(GeographyPracticeView()) }, statistics: { AnyView(GeographyStatisticsView()) }),
        PracticeMode(id: "playBack", title: "Play It Back", practiceSymbol: "ear",
                     lessons: PlayBackLessons.all,
                     practice: { AnyView(PlayBackPracticeView()) }, statistics: { AnyView(PlayBackStatisticsView()) }),
        PracticeMode(id: "intervals", title: "Interval Reading", practiceSymbol: "arrow.up.and.down",
                     lessons: IntervalLessons.all,
                     practice: { AnyView(IntervalPracticeView()) }, statistics: { AnyView(IntervalStatisticsView()) }),
        PracticeMode(id: "scales", title: "Scale Identification", practiceSymbol: "stairs",
                     lessons: ScaleLessons.all,
                     practice: { AnyView(ScalePracticeView()) }, statistics: { AnyView(ScaleStatisticsView()) }),
        PracticeMode(id: "chords", title: "Chord Identification", practiceSymbol: "pianokeys.inverse",
                     lessons: ChordLessons.all,
                     practice: { AnyView(ChordPracticeView()) }, statistics: { AnyView(ChordStatisticsView()) }),
        PracticeMode(id: "keySignatures", title: "Key Signatures", practiceSymbol: "music.note.list",
                     lessons: KeySignatureLessons.all,
                     practice: { AnyView(KeySignaturePracticeView()) }, statistics: { AnyView(KeySignatureStatisticsView()) }),
        PracticeMode(id: "sightReading", title: "Sight-Reading Phrases", practiceSymbol: "music.quarternote.3",
                     lessons: SightReadingLessons.all,
                     practice: { AnyView(SightReadingPracticeView()) }, statistics: { AnyView(SightReadingStatisticsView()) }),
        PracticeMode(id: "rhythm", title: "Rhythm Reading", practiceSymbol: "metronome",
                     lessons: RhythmLessons.all,
                     practice: { AnyView(RhythmPracticeView()) }, statistics: { AnyView(RhythmStatisticsView()) }),
    ]

    static func mode(id: String) -> PracticeMode? { all.first { $0.id == id } }
    static func title(of id: String) -> String { mode(id: id)?.title ?? id }
}

/// A sidebar destination: one of a mode's pages, or a standalone tool.
enum SidebarItem: Hashable, Identifiable, RawRepresentable {
    enum Page: String, CaseIterable { case lessons, practice, statistics }

    case mode(String, Page)
    case piano
    case today
    case inputMonitor

    static let defaultItem = SidebarItem.mode("noteID", .practice)

    var id: Self { self }

    /// "noteID.practice", "piano", … (kept in `@SceneStorage`).
    var rawValue: String {
        switch self {
        case .mode(let id, let page): "\(id).\(page.rawValue)"
        case .piano: "piano"
        case .today: "today"
        case .inputMonitor: "inputMonitor"
        }
    }

    init?(rawValue: String) {
        switch rawValue {
        case "piano": self = .piano
        case "today": self = .today
        case "inputMonitor": self = .inputMonitor
        default:
            let parts = rawValue.split(separator: ".", maxSplits: 1).map(String.init)
            guard parts.count == 2, let mode = PracticeMode.mode(id: parts[0]),
                  let page = Page(rawValue: parts[1]), mode.pages.contains(page) else { return nil }
            self = .mode(parts[0], page)
        }
    }

    var title: String {
        switch self {
        case .mode(_, .lessons): "Lessons"
        case .mode(_, .practice): "Practice"
        case .mode(_, .statistics): "Statistics"
        case .piano: "Piano"
        case .today: "Today"
        case .inputMonitor: "Input Monitor"
        }
    }

    var symbol: String {
        switch self {
        case .mode(_, .lessons): "book"
        case .mode(let id, .practice): PracticeMode.mode(id: id)?.practiceSymbol ?? "music.note"
        case .mode(_, .statistics): "chart.bar.xaxis"
        case .piano: "pianokeys"
        case .today: "calendar"
        case .inputMonitor: "waveform.badge.magnifyingglass"
        }
    }
}

struct SidebarSection: Identifiable {
    let title: String
    let items: [SidebarItem]
    var id: String { title }

    /// Piano first, then Daily Practice, then one section per practice mode, then Tools.
    static var all: [SidebarSection] {
        [SidebarSection(title: "Piano", items: [.piano]), SidebarSection(title: "Daily Practice", items: [.today])]
            + PracticeMode.all.map { mode in
                SidebarSection(title: mode.title, items: mode.pages.map { .mode(mode.id, $0) })
            }
            + [SidebarSection(title: "Tools", items: [.inputMonitor])]
    }
}

struct ContentView: View {
    /// Remembered per window across launches.
    @SceneStorage("sidebarSelection") private var selection: SidebarItem = .defaultItem
    @Environment(SoundController.self) private var sound
    @Environment(DailyController.self) private var daily

    var body: some View {
        NavigationSplitView {
            List(selection: Binding<SidebarItem?>(get: { selection }, set: { if let item = $0 { selection = item } })) {
                ForEach(SidebarSection.all) { section in
                    Section(section.title) {
                        ForEach(section.items) { item in
                            Label(item.title, systemImage: item.symbol).tag(item)
                        }
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 200)
        } detail: {
            detail
                .safeAreaInset(edge: .top, spacing: 0) {
                    if sound.showsMIDIEchoHint { MIDIEchoHint() }
                }
        }
        .onAppear {
            if let page = LaunchOptions.openPage.flatMap(SidebarItem.init(rawValue:)) { selection = page }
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
        case .today:
            if daily.isRunning, let session = daily.session { DailySessionView(session: session) } else { TodayView() }
        case .inputMonitor: InputMonitorView()
        }
    }
}
