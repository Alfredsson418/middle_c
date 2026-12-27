import Foundation

/// Daily Practice's settings.
public struct DailySettings: Codable, Sendable, Equatable {
    /// One of `DailyPlanner.sessionMinutes`.
    public var minutes = 10
    /// Kept as the ones left out, so a mode that's added later is included.
    public var excludedModes: Set<String> = []
    public var reminder = ReminderSettings()
    /// Sessions start with the next step of the learning path, once the player is on one.
    public var followsPath = true

    public init() {}

    private enum CodingKeys: String, CodingKey { case minutes, excludedModes, reminder, followsPath }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = DailySettings()
        let saved = (try? c.decodeIfPresent(Int.self, forKey: .minutes)) ?? d.minutes
        minutes = DailyPlanner.sessionMinutes.contains(saved) ? saved : d.minutes
        excludedModes = (try? c.decodeIfPresent(Set<String>.self, forKey: .excludedModes)) ?? d.excludedModes
        reminder = (try? c.decodeIfPresent(ReminderSettings.self, forKey: .reminder)) ?? d.reminder
        followsPath = (try? c.decodeIfPresent(Bool.self, forKey: .followsPath)) ?? d.followsPath
    }

    public func includes(_ mode: String) -> Bool { !excludedModes.contains(mode) }

    public mutating func setIncluded(_ included: Bool, _ mode: String) {
        if included { excludedModes.remove(mode) } else { excludedModes.insert(mode) }
    }
}

/// A daily session on its way or finished: its blocks, and how each went.
///
/// A block is never cut off: when its time is up you go on whenever you like, and answers until then still count. The
/// clock stands still while the session is off screen, and after a minute without an answer.
public struct DailySession: Codable, Sendable, Equatable {
    public struct Result: Codable, Sendable, Equatable {
        public var answers = 0
        public var correct = 0
        public var seconds = 0.0
        /// For a lesson: read to the end. Nil in files from before sessions had lessons.
        public var isLessonDone: Bool?

        public init() {}
    }

    /// The day it was started.
    public let day: String
    public let blocks: [DailyBlock]
    /// One per block.
    public private(set) var results: [Result]
    /// The current block; `blocks.count` once finished.
    public private(set) var index = 0
    /// When the clock last started or an answer came; nil while paused. Not saved.
    private var countingFrom: ContinuousClock.Instant?

    /// Nil without blocks.
    public init?(blocks: [DailyBlock], day: PracticeDay) {
        guard !blocks.isEmpty else { return nil }
        self.day = day.id
        self.blocks = blocks
        results = blocks.map { _ in Result() }
    }

    private enum CodingKeys: String, CodingKey { case day, blocks, results, index }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        day = try c.decode(String.self, forKey: .day)
        blocks = try c.decode([DailyBlock].self, forKey: .blocks)
        results = try c.decode([Result].self, forKey: .results)
        index = try c.decode(Int.self, forKey: .index)
        guard !blocks.isEmpty, results.count == blocks.count, (0...blocks.count).contains(index) else {
            throw DecodingError.dataCorrupted(.init(codingPath: c.codingPath, debugDescription: "Blocks and results don't match"))
        }
    }

    public var isFinished: Bool { index == blocks.count }
    public var current: DailyBlock? { isFinished ? nil : blocks[index] }
    public var next: DailyBlock? { index + 1 < blocks.count ? blocks[index + 1] : nil }

    /// Practice time in the current block.
    public func seconds(at now: ContinuousClock.Instant) -> Double {
        guard !isFinished else { return 0 }
        let running = countingFrom.map { min(max(0, ($0.duration(to: now)).seconds), PracticeActivity.maxSecondsPerAnswer) } ?? 0
        return results[index].seconds + running
    }

    /// Seconds left of the current block, never below zero.
    public func remaining(at now: ContinuousClock.Instant) -> Double {
        current.map { max(0, Double($0.minutes) * 60 - seconds(at: now)) } ?? 0
    }

    /// The session is on screen again.
    public mutating func resume(at now: ContinuousClock.Instant) {
        guard !isFinished, countingFrom == nil else { return }
        countingFrom = now
    }

    public mutating func pause(at now: ContinuousClock.Instant) {
        guard !isFinished else { return }
        results[index].seconds = seconds(at: now)
        countingFrom = nil
    }

    /// An answer in `mode`. Only the current block's mode counts, and only while the clock runs.
    public mutating func record(mode: String, isCorrect: Bool, at now: ContinuousClock.Instant) {
        guard countingFrom != nil, let current, current.mode == mode, !current.isLesson else { return }
        results[index].seconds = seconds(at: now)
        countingFrom = now
        results[index].answers += 1
        if isCorrect { results[index].correct += 1 }
    }

    /// The current block's lesson was read to the end.
    public mutating func finishLesson() {
        guard current?.isLesson == true else { return }
        results[index].isLessonDone = true
    }

    /// Whether something was done in a block.
    public func isDone(_ block: Int) -> Bool { results[block].answers > 0 || results[block].isLessonDone == true }

    /// On to the next block, or done after the last one.
    public mutating func advance(at now: ContinuousClock.Instant) {
        guard !isFinished else { return }
        let wasRunning = countingFrom != nil
        pause(at: now)
        index += 1
        if wasRunning { resume(at: now) }
    }
}
