import MiddleCCore
import SwiftUI

/// Sidebar destinations, grouped into sections. Each practice mode is its own section, so new modes
/// (intervals, chords, rhythm, …) slot in as another section without disturbing the others.
enum SidebarItem: String, CaseIterable, Identifiable {
    case noteIDLessons, noteIDPractice, noteIDStatistics
    case geographyLessons, geographyPractice, geographyStatistics
    case playBackLessons, playBackPractice, playBackStatistics
    case piano
    case inputMonitor

    var id: Self { self }

    var title: String {
        switch self {
        case .noteIDLessons: "Lessons"
        case .noteIDPractice: "Practice"
        case .noteIDStatistics: "Statistics"
        case .geographyLessons, .playBackLessons: "Lessons"
        case .geographyPractice: "Practice"
        case .geographyStatistics: "Statistics"
        case .playBackPractice: "Practice"
        case .playBackStatistics: "Statistics"
        case .piano: "Piano"
        case .inputMonitor: "Input Monitor"
        }
    }

    var symbol: String {
        switch self {
        case .noteIDLessons: "book"
        case .noteIDPractice: "music.note"
        case .noteIDStatistics: "chart.bar.xaxis"
        case .geographyLessons, .playBackLessons: "book"
        case .geographyPractice: "hand.point.up.left"
        case .geographyStatistics: "chart.bar.xaxis"
        case .playBackPractice: "ear"
        case .playBackStatistics: "chart.bar.xaxis"
        case .piano: "pianokeys"
        case .inputMonitor: "waveform.badge.magnifyingglass"
        }
    }
}

struct SidebarSection: Identifiable {
    let title: String
    let items: [SidebarItem]
    var id: String { title }

    static let all: [SidebarSection] = [
        SidebarSection(title: "Piano", items: [.piano]),
        SidebarSection(title: "Note Identification", items: [.noteIDLessons, .noteIDPractice, .noteIDStatistics]),
        SidebarSection(title: "Keyboard Geography", items: [.geographyLessons, .geographyPractice, .geographyStatistics]),
        SidebarSection(title: "Play It Back", items: [.playBackLessons, .playBackPractice, .playBackStatistics]),
        SidebarSection(title: "Tools", items: [.inputMonitor]),
    ]
}

struct ContentView: View {
    /// Remembered per window across launches.
    @SceneStorage("sidebarSelection") private var selection: SidebarItem = .noteIDPractice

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
            switch selection {
            case .noteIDLessons:
                LessonsView(section: "Note Identification", lessons: NoteIdentificationLessons.all) { selection = .noteIDPractice }
            case .geographyLessons:
                LessonsView(section: "Keyboard Geography", lessons: KeyboardGeographyLessons.all) { selection = .geographyPractice }
            case .playBackLessons:
                LessonsView(section: "Play It Back", lessons: PlayBackLessons.all) { selection = .playBackPractice }
            case .noteIDPractice: PracticeView()
            case .noteIDStatistics: StatisticsView()
            case .geographyPractice: GeographyPracticeView()
            case .geographyStatistics: GeographyStatisticsView()
            case .playBackPractice: PlayBackPracticeView()
            case .playBackStatistics: PlayBackStatisticsView()
            case .piano: PianoView()
            case .inputMonitor: InputMonitorView()
            }
        }
    }
}
