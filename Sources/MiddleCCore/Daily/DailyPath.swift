import Foundation

extension DailyBlock {
    /// A step of a learning path.
    public init(step: PathStep, minutes: Int) {
        switch step {
        case .lesson(let id, let stage):
            self.init(mode: String(id.prefix { $0 != "." }), minutes: minutes, stage: stage, lesson: id)
        case .practice(let stage):
            self.init(mode: LearningPath.stage(id: stage)?.practice.mode ?? "", minutes: minutes, stage: stage)
        }
    }

    public var isLesson: Bool { lesson != nil }
}

extension DailyPlanner {
    /// A session for someone on a learning path: the path's next step first, then what they've already met. Modes they
    /// haven't come to yet stay out, so the session never gets ahead of the path.
    ///
    /// - Parameter stages: The path's stages in order, with the shared first steps before them.
    public func plan(minutes: Int, modes: [String], following step: PathStep, stages: [PathStage], progress: PathProgress,
                     book: StatsBook, today: Date, calendar: Calendar, using rng: inout some RandomNumberGenerator) -> [DailyBlock] {
        let first = DailyBlock(step: step, minutes: 0)
        // A mode the player left out stays out, also when the path has come to it.
        guard first.isLesson || modes.contains(first.mode) else {
            return plan(minutes: minutes, modes: modes, book: book, today: today, calendar: calendar, using: &rng)
        }
        var setups: [String: Setup] = [:]
        for mode in modes where first.isLesson || mode != first.mode {
            setups[mode] = Self.setup(for: mode, stages: stages, progress: progress, book: book)
        }
        var rest = pick(count(minutes: minutes) - 1, from: modes.filter { setups[$0] != nil }, book: book, today: today,
                        calendar: calendar, using: &rng)
            .map { mode in
                if case .stage(let stage) = setups[mode] { DailyBlock(step: .practice(stage: stage), minutes: 0) } else { DailyBlock(mode: mode, minutes: 0) }
            }
        // The very first lesson: nothing to go back to yet, so try out what it's about.
        if rest.isEmpty, first.isLesson, let stage = stages.first(where: { $0.id == step.stage }), modes.contains(stage.practice.mode) {
            rest = [DailyBlock(step: .practice(stage: stage.id), minutes: 0)]
        }
        return Self.share(minutes, among: [first] + rest)
    }

    enum Setup: Equatable {
        /// The player's own settings.
        case own
        case stage(String)
    }

    /// How to practise a mode the player has met: with the setup of the last stage they finished in it, or their own
    /// settings if they've practised more in it than the paths ask. Nil when they haven't met it.
    static func setup(for mode: String, stages: [PathStage], progress: PathProgress, book: StatsBook) -> Setup? {
        let practised = book.entries.keys.filter { PracticeHistory.modeID(ofKey: $0) == mode }
        let own = stages.filter { $0.practice.mode == mode }
        let finished = own.last { progress.reached.contains($0.id) || progress.known.contains($0.id) }
        guard !practised.isEmpty else { return finished.map { .stage($0.id) } }
        let asked = own.reduce(into: Set<String>()) { $0.formUnion($1.practice.statsKeys) }
        // Scales also keep a key per degree, after their own.
        let isBeyond = practised.contains { key in !asked.contains(key) && !asked.contains { key.hasPrefix($0 + ":") } }
        guard !isBeyond, let stage = finished ?? own.first else { return .own }
        return .stage(stage.id)
    }
}
