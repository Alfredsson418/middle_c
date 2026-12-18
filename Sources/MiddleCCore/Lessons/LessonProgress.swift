/// Which lessons are done and where each unfinished one was left. Stored by the app as JSON in UserDefaults.
public struct LessonProgress: Codable, Sendable, Equatable {
    public var completed: Set<String> = []
    /// Step index to resume at, for lessons started but not finished.
    public var resumeStep: [String: Int] = [:]

    public init() {}

    public mutating func reached(step: Int, of lesson: Lesson) {
        resumeStep[lesson.id] = step > 0 ? min(step, lesson.steps.count - 1) : nil
    }

    public mutating func complete(_ lesson: Lesson) {
        completed.insert(lesson.id)
        resumeStep[lesson.id] = nil
    }

    /// Where to open a lesson: the saved step, or the start (also when re-reading a finished lesson).
    public func startStep(for lesson: Lesson) -> Int {
        min(resumeStep[lesson.id] ?? 0, max(0, lesson.steps.count - 1))
    }

    private enum CodingKeys: String, CodingKey { case completed, resumeStep }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        completed = try c.decodeIfPresent(Set<String>.self, forKey: .completed) ?? []
        resumeStep = try c.decodeIfPresent([String: Int].self, forKey: .resumeStep) ?? [:]
    }
}
