/// Judges played notes against the moments they were due: on time, early, late, missed, or extra. Only *when* counts,
/// not which key. Pure state machine: feed it note-ons and the current time, read the results.
///
/// Every due note owns the stretch around it, up to `window` away and never past the midpoint to its neighbours, so a
/// played note belongs to at most one due note however fast the rhythm.
public struct RhythmJudge: Sendable, Equatable {
    public enum Timing: Sendable, Equatable { case early, onTime, late }

    public struct Hit: Sendable, Equatable {
        /// How far off: negative is early.
        public let offset: Duration
        public let timing: Timing
    }

    public enum Result: Sendable, Equatable {
        case pending
        case hit(Hit)
        case missed
    }

    public enum Outcome: Sendable, Equatable {
        case hit(index: Int, Hit)
        /// Not near a due note, or a second note for the same one.
        case extra
    }

    /// This close counts as on time.
    public static let defaultTolerance: Duration = .milliseconds(60)
    /// Further off than this isn't that note at all.
    public static let defaultWindow: Duration = .milliseconds(200)

    public let due: [ContinuousClock.Instant]
    public let tolerance: Duration
    public let window: Duration
    public private(set) var results: [Result]
    /// Notes that didn't belong to any due note.
    public private(set) var extraTimes: [ContinuousClock.Instant] = []
    public var extras: Int { extraTimes.count }

    /// `due` must be in ascending order.
    public init(due: [ContinuousClock.Instant], tolerance: Duration = defaultTolerance, window: Duration = defaultWindow) {
        precondition(zip(due, due.dropFirst()).allSatisfy { $0 < $1 }, "due times must ascend")
        self.due = due
        self.tolerance = tolerance
        self.window = window
        results = Array(repeating: .pending, count: due.count)
    }

    /// A rhythm given in beats, on a grid.
    public init(beats: [Double], grid: BeatGrid, tolerance: Duration = defaultTolerance, window: Duration = defaultWindow) {
        self.init(due: beats.map(grid.time(ofBeat:)), tolerance: tolerance, window: window)
    }

    /// A note was played.
    public mutating func handle(noteOnAt time: ContinuousClock.Instant) -> Outcome {
        advance(to: time)
        guard let index = index(at: time), results[index] == .pending else {
            extraTimes.append(time)
            return .extra
        }
        let offset = due[index].duration(to: time)
        let hit = Hit(offset: offset, timing: timing(offset))
        results[index] = .hit(hit)
        return .hit(index: index, hit)
    }

    /// Time has passed: due notes that can't be played any more are missed.
    public mutating func advance(to time: ContinuousClock.Instant) {
        for index in due.indices where results[index] == .pending && closes(index) <= time { results[index] = .missed }
    }

    public var isFinished: Bool { !results.contains(.pending) }

    /// Every note on time and nothing extra.
    public var isClean: Bool {
        extras == 0 && results.allSatisfy { if case .hit(let hit) = $0 { hit.timing == .onTime } else { false } }
    }

    /// Average offset of the notes played: negative means rushing, positive dragging. Nil before the first.
    public var averageOffset: Duration? {
        let offsets = results.compactMap { if case .hit(let hit) = $0 { hit.offset } else { nil } }
        return offsets.isEmpty ? nil : offsets.reduce(.zero, +) / offsets.count
    }

    func timing(_ offset: Duration) -> Timing { offset < .zero - tolerance ? .early : offset > tolerance ? .late : .onTime }

    /// The due note this moment belongs to.
    func index(at time: ContinuousClock.Instant) -> Int? {
        due.indices.first { opens($0) <= time && time < closes($0) }
    }

    /// Whether it's too late for this one.
    func hasPassed(_ index: Int, at time: ContinuousClock.Instant) -> Bool { closes(index) <= time }

    private func opens(_ index: Int) -> ContinuousClock.Instant {
        let earliest = due[index] - window
        return index == 0 ? earliest : max(earliest, midpoint(index - 1))
    }

    private func closes(_ index: Int) -> ContinuousClock.Instant {
        let latest = due[index] + window
        return index == due.count - 1 ? latest : min(latest, midpoint(index))
    }

    /// Halfway between a due note and the next.
    private func midpoint(_ index: Int) -> ContinuousClock.Instant {
        due[index] + due[index].duration(to: due[index + 1]) / 2
    }
}
