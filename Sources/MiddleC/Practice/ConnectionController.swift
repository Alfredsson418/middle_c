import MiddleCCore
import Observation
import SwiftUI

/// Legato and Pedal: a short line and a way to join its notes. What's listened to is when keys and pedal go down and come up. A
/// line stays until it's joined as asked, and the first try goes into the statistics.
@MainActor
@Observable
final class ConnectionController {
    private(set) var session = Quiz<ConnectionItem>()
    private(set) var recorder: ConnectionRecorder?
    /// The last try, and how it sounded; nil once a new one begins.
    private(set) var last: (take: ConnectionTake, reading: ConnectionReading)?
    private(set) var hint: String?
    private(set) var isListening = false

    @ObservationIgnored private var tries = 0
    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private let sound: SoundController
    @ObservationIgnored private var comebacks = Comebacks<ConnectionItem>()
    @ObservationIgnored private var isActive = false
    @ObservationIgnored private var pedalDownAt: ContinuousClock.Instant?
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
        input.addPedalHandler { [weak self] in self?.handle($0) }
    }

    private var own: ConnectionSettings { settings.value.connection }
    var item: ConnectionItem? { session.currentItem }
    /// The line is joined as asked: the next one is on its way.
    var isDone: Bool { last?.reading.isRight == true }
    /// The moment to play now, counted from the first.
    var position: Int { isDone ? item?.steps.count ?? 0 : recorder?.judge.progress ?? 0 }
    var isPedalDown: Bool { recorder?.take.pedal.last.map { $0.up == nil } ?? false }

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
        guard isActive, let item, !own.candidates().contains(where: { $0.joining == item.joining }) else { return }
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
        guard let new = comebacks.next(after: previous, where: { item in value.candidates().contains { $0.joining == item.joining } })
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

    /// How it could sound. With the pedal, notes ring until it comes up.
    func listen() {
        if isListening { return stopListening() }
        guard let item else { return }
        startOver()
        last = nil
        isListening = true
        let take = item.example
        for note in take.notes {
            let off = note.off ?? note.on
            let end = take.pedal.first { $0.down <= off && off <= $0.up ?? .infinity }?.up ?? off
            if let task = sound.play(UInt8(clamping: note.key), after: .seconds(note.on), length: .seconds(end - note.on)) { playing.append(task) }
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

    private func handle(_ event: PedalEvent) {
        pedalDownAt = event.isDown ? event.timestamp : nil
        guard isActive, recorder != nil else { return }
        recorder?.handle(event)
        finishIfOver(at: event.timestamp)
    }

    private func handle(_ event: NoteEvent) {
        guard isActive, let item, !isDone else { return }
        if event.isNoteOn {
            stopListening()
            // Going on without letting the pedal up is an end too.
            if recorder?.hasAllNotes == true { finish(at: event.timestamp) }
            guard !isDone else { return }
            last = nil
        }
        var recorder = recorder ?? ConnectionRecorder(item, pedalDownAt: pedalDownAt)
        switch recorder.handle(event) {
        case .right: hint = nil
        case .wrong:
            hint = item.hint(Miss(notes: recorder.judge.played, count: recorder.judge.missesInARow, position: recorder.judge.progress))
        case .ignored: break
        }
        // Releases and keys that weren't it don't begin a try.
        self.recorder = recorder.hasBegun || self.recorder != nil || event.isNoteOn ? recorder : nil
        finishIfOver(at: event.timestamp)
    }

    private func finishIfOver(at time: ContinuousClock.Instant) {
        if recorder?.isOver == true { finish(at: time) }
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
            // A slip of the finger is something else: this is about how the notes are joined.
            let attempt = Quiz<ConnectionItem>.Attempt(item: item, played: 0, isCorrect: reading.isRight, responseTime: shownAt.duration(to: time), answeredAt: time)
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
