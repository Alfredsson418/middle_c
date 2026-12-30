import MiddleCCore
import Observation
import SwiftUI

/// Loud and Soft: a short line and a way to shape it. The keys only have to be the right ones; what's listened to is how hard
/// they're pressed. A line stays until it has its shape, and the first try goes into the statistics.
@MainActor
@Observable
final class DynamicsController {
    /// Finding out what soft and strong are on this keyboard, in these hands.
    enum Setup: Equatable {
        case softly([Int])
        case strongly(soft: [Int], [Int])
        /// They were nearly the same.
        case tooClose
    }

    private(set) var session = Quiz<DynamicsItem>()
    /// Of the notes played so far in this try, by their place among the item's pitches.
    private(set) var velocities: [Int: Int] = [:]
    /// How the last try sounded; nil once a new one begins.
    private(set) var reading: ShapeReading?
    private(set) var tries = 0
    /// Something was played that has no touch: the Mac's own keys.
    private(set) var needsTouch = false
    private(set) var setup: Setup?

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private var judge: AnswerJudge?
    private(set) var hint: String?
    @ObservationIgnored private var comebacks = Comebacks<DynamicsItem>()
    @ObservationIgnored private var isActive = false
    @ObservationIgnored private var advanceTask: Task<Void, Never>?
    @ObservationIgnored private var shownAt = ContinuousClock.now

    static let setupNotes = 5
    /// Long enough to look at the bars.
    private static let pause: Duration = .milliseconds(2200)

    init(settings: SettingsStore, stats: StatsController, input: InputHub) {
        self.settings = settings
        self.stats = stats
        input.addEventHandler { [weak self] in self?.handle($0) }
    }

    private var own: DynamicsSettings { settings.value.dynamics }
    var range: TouchRange { own.touch ?? .usual }
    var item: DynamicsItem? { session.currentItem }
    /// The line has its shape: the next one is on its way.
    var isDone: Bool { reading?.hasShape == true }

    func activate() {
        isActive = true
        needsTouch = false
        if item == nil || isDone { next() } else { startOver() }
        settingsChanged()
    }

    func deactivate() {
        isActive = false
        setup = nil
        advanceTask?.cancel()
    }

    func settingsChanged() {
        guard isActive, let item, !own.candidates().contains(where: { $0.shaping == item.shaping }) else { return }
        next()
    }

    func skip() { next() }

    func resetSession() {
        session.reset()
        comebacks = Comebacks()
        next()
    }

    private func next() {
        advanceTask?.cancel()
        let value = own, previous = item
        var rng = SystemRandomNumberGenerator()
        guard let new = comebacks.next(after: previous, where: { item in value.candidates().contains { $0.shaping == item.shaping } })
                ?? value.next(stats: stats.book, excluding: previous, using: &rng) else { return }
        session.present(new)
        tries = 0
        shownAt = .now
        startOver()
        reading = nil
    }

    /// The same line from its first note.
    private func startOver() {
        velocities = [:]
        judge = nil
        hint = nil
    }

    // MARK: Setting up the touch

    func beginSetup() {
        advanceTask?.cancel()
        startOver()
        reading = nil
        setup = .softly([])
    }

    func endSetup() {
        setup = nil
        if isActive { next() }
    }

    func useUsualTouch() {
        settings.value.dynamics.touch = nil
        endSetup()
    }

    private func setUp(_ velocity: Int) {
        switch setup {
        case .softly(let soft):
            let soft = soft + [velocity]
            setup = soft.count < Self.setupNotes ? .softly(soft) : .strongly(soft: soft, [])
        case .strongly(let soft, let strong):
            let strong = strong + [velocity]
            guard strong.count == Self.setupNotes else { return setup = .strongly(soft: soft, strong) }
            guard let range = TouchRange(soft: soft, strong: strong) else { return setup = .tooClose }
            settings.value.dynamics.touch = range
            endSetup()
        case .tooClose, nil: break
        }
    }

    // MARK: Playing

    private func handle(_ event: NoteEvent) {
        guard isActive, event.isNoteOn else { return }
        // Always equally strong, whatever the finger does.
        guard event.source != .musicalTyping else { return needsTouch = true }
        needsTouch = false
        let velocity = Int(event.velocity)
        if setup != nil { return setUp(velocity) }
        guard let item, !isDone else { return }
        reading = nil
        var judge = judge ?? AnswerJudge(item.expectation(acceptAnyOctave: true))
        let before = judge.progress
        _ = judge.handle(noteOn: Int(event.midiNote))
        self.judge = judge
        // Notes together come in any order; a line's one after another, in whichever octave.
        let place = item.shaping.isBalance
            ? item.pitches.indices.first { item.momentOfNote[$0] == before && item.pitches[$0].midiNumber == Int(event.midiNote) }
            : judge.progress > before ? before : nil
        if let place {
            if velocities[place] == nil { velocities[place] = velocity }
            hint = nil
        } else {
            hint = item.hint(Miss(notes: judge.played, count: judge.missesInARow, position: judge.progress))
        }
        if judge.isFinished { finish(item, at: event.timestamp) }
    }

    private func finish(_ item: DynamicsItem, at time: ContinuousClock.Instant) {
        let reading = ShapeReading(item, velocities: item.pitches.indices.map { velocities[$0] ?? 0 }, range: range)
        self.reading = reading
        tries += 1
        judge = nil
        AccessibilityNotification.Announcement(reading.text).post()
        if tries == 1 {
            // A slip of the finger is something else: this is about the touch.
            let attempt = Quiz<DynamicsItem>.Attempt(item: item, played: 0, isCorrect: reading.hasShape, responseTime: shownAt.duration(to: time), answeredAt: time)
            session.reveal(attempt)
            stats.record(attempt)
            comebacks.record(item, isCorrect: reading.hasShape)
        }
        if reading.hasShape {
            advanceTask = Task { [weak self] in
                try? await Task.sleep(for: Self.pause)
                if !Task.isCancelled { self?.next() }
            }
        } else {
            // Its bars stay until the next try begins.
            velocities = [:]
        }
    }

    /// How loud each note was, in this try or the last one, by its place among the item's pitches.
    var levels: [Int: Double] {
        velocities.isEmpty ? Dictionary(uniqueKeysWithValues: (reading?.levels ?? []).enumerated().map { ($0, $1) }) : velocities.mapValues(range.level)
    }

    /// The moment to play now, counted from the first.
    var position: Int { isDone ? item?.moments.count ?? 0 : judge?.progress ?? 0 }

    /// The keys to play now that haven't been.
    var nextPitches: [SpelledPitch] {
        guard setup == nil, let item, !isDone else { return [] }
        return item.pitches.indices.filter { item.momentOfNote[$0] == position && velocities[$0] == nil }.map { item.pitches[$0] }
    }
}
