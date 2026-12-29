import MiddleCCore
import Observation
import SwiftUI

/// Notices milestones as they're reached, keeps them in the stats file and shows each for a moment.
@MainActor
@Observable
final class MilestoneController {
    /// The one on show; others wait their turn.
    private(set) var notice: Milestone?

    @ObservationIgnored private var waiting: [Milestone] = []
    @ObservationIgnored private var showing: Task<Void, Never>?
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private let lessons: LessonStore
    @ObservationIgnored private let path: PathController

    private static let time: Duration = .seconds(6)

    init(stats: StatsController, lessons: LessonStore, path: PathController) {
        self.stats = stats
        self.lessons = lessons
        self.path = path
        // From before there were milestones, or before there was this one: kept, without a notice for each.
        check(quietly: true)
        stats.onProgress = { [weak self] isReset in self?.check(quietly: isReset) }
    }

    func check(quietly: Bool = false) {
        let new = Milestone.new(.init(book: stats.book, lessons: lessons.progress.completed, path: path.progress))
        guard !new.isEmpty else { return }
        stats.keep(new, on: quietly ? nil : PracticeDay(.now, calendar: .current))
        guard !quietly else { return }
        waiting += new
        if showing == nil { showing = Task { [weak self] in await self?.show() } }
    }

    private func show() async {
        while !waiting.isEmpty {
            let next = waiting.removeFirst()
            withAnimation { notice = next }
            AccessibilityNotification.Announcement("Milestone: \(next.title)").post()
            try? await Task.sleep(for: Self.time)
            withAnimation { notice = nil }
            try? await Task.sleep(for: .milliseconds(500))
        }
        showing = nil
    }
}
