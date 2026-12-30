import MiddleCCore
import Observation
import SwiftUI

/// Ornaments: a short line with one decorated note. What's listened to is how quick the ornament is, and that the tune goes on in time. A
/// line stays until it's right, and the first try goes into the statistics.
@MainActor
@Observable
final class OrnamentController {
    private(set) var session = Quiz<OrnamentItem>()
    private(set) var recorder: OrnamentRecorder?
    /// The last try, and how it sounded; nil once a new one begins.
    private(set) var last: (take: ConnectionTake, reading: OrnamentReading)?
    private(set) var hint: String?
    private(set) var isListening = false

    @ObservationIgnored private var tries = 0
    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private let sound: SoundController
    @ObservationIgnored private var comebacks = Comebacks<OrnamentItem>()
    @ObservationIgnored private var isActive = false
    @ObservationIgnored private var advanceTask: Task<Void, Never>?
    @ObservationIgnored private var playing: [Task<Void, Never>] = []
    @ObservationIgnored private var shownAt = ContinuousClock.now

    /// Long enough to look at the bars.
    private static let pause: Duration = .milliseconds(2200)

    init(settings: SettingsStore, stats: StatsController, sound: SoundController, input: InputHub) {
        self.settings = settings
        self.stats = stats
        self.sound = sound
        input.addEventHandler { [weak self] in self?.handle($0) }
    }

    private var own: OrnamentSettings { settings.value.ornaments }
    var item: OrnamentItem? { session.currentItem }
    /// The line is right: the next one is on its way.
    var isDone: Bool { last?.reading.isRight == true }
    /// The written note to play now.
    var position: Int { isDone ? item?.steps.count ?? 0 : recorder?.position ?? 0 }
    /// In a trill there can be two of them: back and forth, and on.
    var nextKeys: [Int] { isDone ? [] : (recorder ?? item.map { OrnamentRecorder($0) })?.nextKeys ?? [] }

    func activate() {
        isActive = true
        if item == nil || isDone { next() } else { startOver() }
        settingsChanged()
    }

    func deactivate() {
        isActive = false
        advanceTask?.cancel()
        stopListening()
    }

    func settingsChanged() {
        guard isActive, let item, !own.candidates().contains(where: { $0.kind == item.kind }) else { return }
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
        stopListening()
        let value = own, previous = item
        var rng = SystemRandomNumberGenerator()
        guard let new = comebacks.next(after: previous, where: { item in value.candidates().contains { $0.kind == item.kind } })
                ?? value.next(stats: stats.book, excluding: previous, using: &rng) else { return }
        session.present(new)
        tries = 0
        shownAt = .now
        last = nil
        startOver()
    }

    /// The same line from its first note.
    func startOver() {
        recorder = nil
        hint = nil
    }

    // MARK: Listening

    func listen() {
        if isListening { return stopListening() }
        guard let item else { return }
        startOver()
        last = nil
        isListening = true
        let take = item.example
        for note in take.notes {
            if let task = sound.play(UInt8(clamping: note.key), after: .seconds(note.on), length: .seconds((note.off ?? note.on) - note.on)) { playing.append(task) }
        }
        playing.append(Task { [weak self] in
            try? await Task.sleep(for: .seconds(take.end))
            if !Task.isCancelled { self?.stopListening() }
        })
    }

    private func stopListening() {
        playing.forEach { $0.cancel() }
        playing = []
        isListening = false
    }

    // MARK: Playing

    private func handle(_ event: NoteEvent) {
        guard isActive, let item, !isDone else { return }
        if event.isNoteOn {
            stopListening()
            // Beginning again with the last key still held is an end too.
            if recorder?.hasAllNotes == true { finish(at: event.timestamp) }
            guard !isDone else { return }
            last = nil
        }
        // Releases don't begin a try.
        guard var recorder = recorder ?? (event.isNoteOn ? OrnamentRecorder(item) : nil) else { return }
        switch recorder.handle(event) {
        case .right: hint = nil
        case .wrong: hint = item.hint(Miss(notes: recorder.played, count: recorder.missesInARow, position: recorder.position))
        case .ignored: break
        }
        self.recorder = recorder
        if recorder.isOver { finish(at: event.timestamp) }
    }

    private func finish(at time: ContinuousClock.Instant) {
        guard let item, let recorder else { return }
        let reading = recorder.reading
        last = (recorder.take, reading)
        self.recorder = nil
        hint = nil
        tries += 1
        AccessibilityNotification.Announcement(reading.text).post()
        if tries == 1 {
            let attempt = Quiz<OrnamentItem>.Attempt(item: item, played: 0, isCorrect: reading.isRight, responseTime: shownAt.duration(to: time), answeredAt: time)
            session.reveal(attempt)
            stats.record(attempt)
            comebacks.record(item, isCorrect: reading.isRight)
        }
        guard reading.isRight else { return }
        advanceTask = Task { [weak self] in
            try? await Task.sleep(for: Self.pause)
            if !Task.isCancelled { self?.next() }
        }
    }
}
