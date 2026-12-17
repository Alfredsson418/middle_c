import SwiftUI

enum SidebarItem: String, CaseIterable, Identifiable {
    case practice, statistics, inputMonitor

    var id: Self { self }

    var title: String {
        switch self {
        case .practice: "Practice"
        case .statistics: "Statistics"
        case .inputMonitor: "Input Monitor"
        }
    }

    var symbol: String {
        switch self {
        case .practice: "music.note"
        case .statistics: "chart.bar.xaxis"
        case .inputMonitor: "pianokeys"
        }
    }
}

struct ContentView: View {
    @State private var selection: SidebarItem? = .inputMonitor

    var body: some View {
        NavigationSplitView {
            List(SidebarItem.allCases, selection: $selection) { item in
                Label(item.title, systemImage: item.symbol)
            }
            .navigationSplitViewColumnWidth(min: 170, ideal: 190)
        } detail: {
            switch selection ?? .practice {
            case .practice:
                ContentUnavailableView("Practice", systemImage: "music.note",
                                       description: Text("The quiz arrives in a later milestone."))
            case .statistics:
                ContentUnavailableView("Statistics", systemImage: "chart.bar.xaxis",
                                       description: Text("Progress tracking arrives in a later milestone."))
            case .inputMonitor:
                InputMonitorView()
            }
        }
    }
}
