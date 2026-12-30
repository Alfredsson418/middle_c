import Foundation
import MiddleCCore
import Observation

/// Owns the lifetime stats: loads them at launch, records each attempt, saves after every answer.
///
/// The file is small (tens of KB at most) and an answer comes at most every second or so, so a synchronous
/// atomic write on the main actor is cheaper than any batching would be worth.
@MainActor
@Observable
final class StatsController {
    private(set) var book = StatsBook()
    /// Shown in Settings if loading or saving failed.
    private(set) var problem: String?
    @ObservationIgnored private var answerHandlers: [(String, Bool) -> Void] = []

    /// After anything that could have reached a milestone; true when everything was just reset.
    @ObservationIgnored var onProgress: ((Bool) -> Void)?

    @ObservationIgnored private var lastAnswer: ContinuousClock.Instant?
    @ObservationIgnored private let store: JSONStatsStore?
    /// Set when an existing file couldn't be read: saving would overwrite it with an almost-empty book.
    @ObservationIgnored private var savingDisabled = false

    init(bundleID: String = Bundle.main.bundleIdentifier ?? "com.middlec.app") {
        guard let url = try? JSONStatsStore.defaultURL(bundleID: bundleID) else {
            store = nil
            problem = "Stats can't be saved: Application Support is unavailable."
            return
        }
        let store = JSONStatsStore(url: url)
        self.store = store
        do {
            book = try store.load()
            if let old = book.migratedFromVersion {
                // Keep the file as it was, in case the new format ever needs undoing.
                let backup = url.deletingPathExtension().appendingPathExtension("v\(old).json")
                if !FileManager.default.fileExists(atPath: backup.path) {
                    try? FileManager.default.copyItem(at: url, to: backup)
                }
                save()
            }
        } catch JSONStatsStore.LoadError.corrupt(let backup) {
            problem = "The stats file couldn't be read and was moved to \(backup.lastPathComponent). Starting fresh."
        } catch {
            savingDisabled = true
            problem = "Couldn't load stats (\(error.localizedDescription)). Not saving this session, to keep the existing file intact."
        }
        // Also for a week that hasn't had any practice yet. It's saved with the first answer.
        beginWeek()
    }

    /// Called with every answer (its mode, and whether it was right) once it's in the book, before it's saved.
    func addAnswerHandler(_ handler: @escaping (String, Bool) -> Void) {
        answerHandlers.append(handler)
    }

    private func answered(mode: String, isCorrect: Bool) {
        answerHandlers.forEach { $0(mode, isCorrect) }
        onProgress?(false)
    }

    /// Something the statistics don't show.
    func note(_ event: Milestone.Event) {
        guard book.milestoneEvents.insert(event.rawValue).inserted else { return }
        save()
        onProgress?(false)
    }

    func keep(_ milestones: [Milestone], on day: PracticeDay?) {
        book.keep(milestones, on: day)
        save()
    }

    var fileURL: URL? { store?.url }

    func record<Item>(_ attempt: Quiz<Item>.Attempt) {
        beginWeek()
        book.record(attempt.item, isCorrect: attempt.isCorrect, responseTime: attempt.responseTime,
                    onsets: attempt.onsets, played: attempt.playedNotes.map(Int.init), tempo: attempt.tempo, at: .now,
                    sinceLastAnswer: secondsSinceLastAnswer())
        answered(mode: attempt.item.historyMode, isCorrect: attempt.isCorrect)
        save()
    }

    /// Extra results that aren't a whole quiz item, e.g. one degree of a scale. Saved in one go.
    func record(keys results: [(key: String, isCorrect: Bool)], responseTime: Duration) {
        beginWeek()
        for result in results {
            book.entries[result.key, default: NoteStats()].record(isCorrect: result.isCorrect, responseTime: responseTime,
                                                                   at: .now)
        }
        save()
    }

    /// After `record`: moves the level in Endless.
    func recordEndless(_ track: EndlessTrack, step: Int, share: Double) {
        book.recordEndless(track, step: step, share: share)
        save()
        onProgress?(false)
    }

    func moveEndless(_ track: EndlessTrack, by steps: Int) {
        book.moveEndless(track, by: steps)
        save()
    }

    func record(_ run: RhythmRun, mode: String = "rhythm") {
        beginWeek()
        book.record(run, mode: mode, at: .now, sinceLastAnswer: secondsSinceLastAnswer())
        answered(mode: mode, isCorrect: run.isClean)
        save()
    }

    func record(_ run: CrossRun) {
        beginWeek()
        book.record(run, at: .now, sinceLastAnswer: secondsSinceLastAnswer())
        answered(mode: CrossRhythmItem.mode, isCorrect: run.isClean)
        save()
    }

    func record(_ run: KeyRun, of take: GrooveTake) {
        beginWeek()
        book.record(run, of: take, at: .now, sinceLastAnswer: secondsSinceLastAnswer())
        answered(mode: DrumSettings.groovesMode, isCorrect: TempoResult(run).isClean)
        save()
    }

    /// Before anything's recorded, so that the first answers of a week count as its own.
    private func beginWeek() { book.beginWeek(.now, calendar: .current) }

    /// Seconds since the answer before this one, in any mode; nil for the first since launch.
    private func secondsSinceLastAnswer() -> Double? {
        let now = ContinuousClock.now
        defer { lastAnswer = now }
        return lastAnswer.map { $0.duration(to: now).seconds }
    }

    /// Playing that isn't question by question: a song. `isCorrect` is nil when it wasn't finished.
    func recordPlaying(mode: String, isCorrect: Bool?, seconds: Double) {
        book.history.record(mode: mode, isCorrect: isCorrect, playedSeconds: seconds, on: PracticeDay(.now, calendar: .current))
        if let isCorrect { answered(mode: mode, isCorrect: isCorrect) }
        save()
    }

    /// Returns whether it's a new best.
    func recordSong(_ result: SongBest, key: String) -> Bool { book.recordSong(result, key: key) }

    func setDailySession(_ session: DailySession, on instrument: Instrument) {
        book[sessionOn: instrument] = session
        save()
        if session.isFinished { onProgress?(false) }
    }

    /// Returns the previous best for this configuration.
    func recordSprint(_ result: SprintResult, key: String) -> SprintResult? {
        let previous = book.recordSprint(result, key: key)
        save()
        onProgress?(false)
        return previous
    }

    func resetAll() {
        book = StatsBook()
        beginWeek()
        save()
        // The lessons and paths aren't reset, nor what they show.
        onProgress?(true)
    }

    private func save() {
        guard let store, !savingDisabled else { return }
        do {
            try store.save(book)
        } catch {
            problem = "Couldn't save stats: \(error.localizedDescription)"
        }
    }
}
