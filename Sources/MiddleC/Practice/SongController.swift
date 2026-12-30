import MiddleCCore
import Observation
import SwiftUI

/// Practising a song: listening to it, playing it at your own pace, or in time with the click. Whole or in passages, with
/// one hand or both.
@MainActor
@Observable
final class SongController {
    /// How the last time through went.
    struct Result: Equatable {
        /// Share of notes that were right.
        var share: Double
        var summary: String
        var isClean: Bool
        var isNewBest: Bool
        /// How strong it was; nil without a keyboard that has touch.
        var touch: SongTouch?
    }

    private(set) var item: SongLibrary.Item?
    /// Kept, as working out a long piece's layout takes a moment.
    private(set) var engraver: ScoreEngraver?
    private(set) var passage: SongPassage?
    private(set) var walk: SongWalk?
    private(set) var result: Result?
    /// While the app plays: the moment that sounds.
    private(set) var listening: Int?
    /// In the time signature's beats.
    var tempo = TempoSettings()
    let session = KeySession()

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private let sound: SoundController
    @ObservationIgnored private var isActive = false
    @ObservationIgnored private var player: Task<Void, Never>?
    @ObservationIgnored private var sounding: [Task<Void, Never>] = []
    @ObservationIgnored private var again: Task<Void, Never>?
    @ObservationIgnored private var lastKey: ContinuousClock.Instant?
    @ObservationIgnored private var secondsPlayed = 0.0
    /// How hard the right keys were pressed this time through: by moment, then by key.
    @ObservationIgnored private var velocities: [Int: [Int: Int]] = [:]
    /// The same with the click, where it's known only later which moment a key was for: by time and key.
    @ObservationIgnored private var struck: [ContinuousClock.Instant: [Int: Int]] = [:]
    @ObservationIgnored private var acceptsKeysFrom = ContinuousClock.now

    /// A pause at one place counts as practice up to this long.
    private static let longestPause = 20.0
    private static let pauseBeforeAgain: Duration = .seconds(1.5)

    init(settings: SettingsStore, stats: StatsController, sound: SoundController, input: InputHub) {
        self.settings = settings
        self.stats = stats
        self.sound = sound
        input.addEventHandler { [weak self] event in self?.handle(event) }
        input.addPauseHandler { [weak self] paused in if paused { self?.stop() } }
        session.onFinish = { [weak self] in self?.finished($0) }
    }

    private var own: SongSettings { settings.value.songs }

    // MARK: Choosing

    func open(_ item: SongLibrary.Item) {
        close()
        self.item = item
        fit()
        tempo.bpm = item.song.bpm ?? 80
        setPassage(nil)
    }

    /// Fits the music to the player's keyboard.
    private func fit() {
        guard let score = item?.song.score.fitted(to: own.keyboard.range) else { return }
        guard score != engraver?.score || own.showsFingers != engraver?.showsFingers else { return }
        engraver = ScoreEngraver(score: score, fingers: own.showsFingers ? SongFingering(score).shown : nil)
    }

    /// Only the drawing changes, so whatever is being played goes on.
    func fingersChanged() { fit() }

    /// Some notes aren't where they were written.
    var isFitted: Bool { item.map { $0.song.score != engraver?.score } ?? false }

    func close() {
        stop()
        item = nil
        engraver = nil
        passage = nil
        walk = nil
    }

    func activate() {
        isActive = true
        // The hands or the keyboard may have been changed meanwhile.
        fit()
        setPassage(passage?.bars)
    }

    func deactivate() {
        stop()
        isActive = false
    }

    /// Nil for the whole song.
    func setPassage(_ bars: Range<Int>?) {
        guard let score = engraver?.score else { return }
        stop()
        passage = SongPassage(score, hands: own.hands, bars: bars)
        restart()
    }

    /// A bar was clicked: from there on, or up to there when extending.
    func choose(bar: Int, extending: Bool) {
        guard let passage else { return }
        if extending, !passage.isWholeSong {
            setPassage(min(bar, passage.bars.lowerBound)..<max(bar + 1, passage.bars.upperBound))
        } else {
            setPassage(passage.bars == bar..<bar + 1 ? nil : bar..<bar + 1)
        }
    }

    func settingsChanged() {
        guard let passage else { return }
        fit()
        if let score = engraver?.score, SongPassage(score, hands: own.hands, bars: passage.bars) != passage { setPassage(passage.bars) } else { stop(); restart() }
    }

    // MARK: Playing

    var isBusy: Bool { listening != nil || session.isRunning }

    /// Back to the start of the passage.
    func restart() {
        again?.cancel()
        recordPartial()
        session.cancel()
        result = nil
        velocities = [:]
        walk = passage.map(SongWalk.init)
    }

    func stop() {
        again?.cancel()
        stopListening()
        recordPartial()
        if session.isRunning { session.cancel() }
    }

    func startOrStop() {
        if session.isRunning { session.cancel() } else { start() }
    }

    private func start() {
        guard isActive, let passage, !passage.moments.isEmpty else { return }
        stopListening()
        again?.cancel()
        result = nil
        struck = [:]
        let value = settings.value
        session.start(.init(plan: passage.plan, bpm: tempo.bpm, clickVolume: value.metronome.volume, makeRun: { grid in
            KeyRun(moments: passage.keyMoments, beatCount: passage.plan.beatCount, anyOctave: false, grid: grid,
                   tolerance: value.rhythm.strictness.tolerance, calibration: value.calibration)
        }, endsWithLastNote: true))
    }

    private func handle(_ event: NoteEvent) {
        guard isActive, passage != nil, listening == nil else { return }
        if own.inTime {
            if event.isNoteOn, event.source != .musicalTyping { struck[event.timestamp, default: [:]][Int(event.midiNote)] = Int(event.velocity) }
            // Any key starts, so hands can stay on the keyboard.
            if session.handle(event) { start() }
            return
        }
        guard event.isNoteOn, event.timestamp >= acceptsKeysFrom, var walk else { return }
        if walk.isFinished {
            // The first key of the next time through.
            restart()
            guard let fresh = self.walk else { return }
            walk = fresh
        }
        let moment = walk.next, outcome = walk.play(Int(event.midiNote))
        guard outcome != .ignored else { return }
        // The Mac's own keys are always equally strong.
        if outcome == .right, event.source != .musicalTyping { velocities[moment, default: [:]][Int(event.midiNote)] = Int(event.velocity) }
        if let lastKey { secondsPlayed += min(Self.longestPause, lastKey.duration(to: event.timestamp).seconds) }
        lastKey = event.timestamp
        self.walk = walk
        guard walk.isFinished else { return }
        let count = walk.wrongKeys
        finish(share: walk.share, isClean: count == 0,
               summary: count == 0 ? "Every note right" : "\(count) wrong \(count == 1 ? "key" : "keys") along the way", bpm: nil, seconds: secondsPlayed)
    }

    private func finished(_ run: KeyRun) {
        // Nobody played: don't count it.
        guard isActive, let passage, !run.played.isEmpty else { return session.cancel() }
        velocities = [:]
        for note in run.found { if let velocity = struck[note.time]?[note.key] { velocities[note.moment, default: [:]][note.key] = velocity } }
        let result = TempoResult(run)
        let right = result.marks.count { $0 == .right }
        finish(share: Double(right) / Double(max(1, result.marks.count + result.extras)), isClean: result.isClean, summary: result.summary,
               bpm: tempo.bpm, seconds: (run.grid.beatDuration * passage.plan.beatCount).seconds)
    }

    private func finish(share: Double, isClean: Bool, summary: String, bpm: Int?, seconds: Double) {
        guard let item, let passage else { return }
        secondsPlayed = 0
        lastKey = nil
        // The last notes of a chord may still be on their way down.
        acceptsKeysFrom = .now + .milliseconds(600)
        var isNewBest = false
        if passage.isWholeSong {
            isNewBest = stats.recordSong(SongBest(share: share, bpm: bpm, date: .now),
                                         key: SongBest.key(song: item.id, hands: passage.hands, inTime: bpm != nil))
        }
        stats.recordPlaying(mode: SongSettings.mode, isCorrect: isClean, seconds: seconds)
        result = Result(share: share, summary: summary, isClean: isClean, isNewBest: isNewBest,
                        touch: SongTouch(passage, velocities: velocities, range: settings.value.dynamics.touch ?? .usual))
        velocities = [:]
        // Three at least, so that it's more than chance.
        if passage.isWholeSong, let signs = result?.touch?.signs, signs.all >= 3, signs.heard == signs.all { stats.note(.songSigns) }
        AccessibilityNotification.Announcement(summary).post()
        guard own.loops else { return }
        again = Task { [weak self] in
            try? await Task.sleep(for: Self.pauseBeforeAgain)
            guard !Task.isCancelled, let self else { return }
            if self.own.inTime { self.start() } else if self.walk?.isFinished == true { self.restart() }
        }
    }

    /// Time spent on a passage that wasn't finished counts as practice too.
    private func recordPartial() {
        if secondsPlayed >= 5 { stats.recordPlaying(mode: SongSettings.mode, isCorrect: nil, seconds: secondsPlayed) }
        secondsPlayed = 0
        lastKey = nil
    }

    // MARK: Listening

    func listenOrStop() {
        guard listening == nil else { return stopListening() }
        guard let passage, !passage.moments.isEmpty else { return }
        stop()
        restart()
        listening = 0
        let beat = Duration.seconds(60 / Double(tempo.bpm))
        let tick = beat / passage.score.ticksPerBeat
        let first = passage.moments[0].tick
        player = Task { [weak self] in
            let start = ContinuousClock.now + .milliseconds(200)
            for (index, moment) in passage.moments.enumerated() {
                try? await Task.sleep(until: start + tick * (moment.tick - first), tolerance: .zero, clock: .continuous)
                guard !Task.isCancelled, let self else { return }
                self.listening = index
                for strike in moment.strikes {
                    if let task = self.sound.play(UInt8(clamping: strike.key), after: tick * strike.start, length: tick * strike.length * 0.92) { self.sounding.append(task) }
                }
            }
            if let last = passage.moments.last { try? await Task.sleep(for: tick * (last.ticks.max() ?? 0)) }
            if !Task.isCancelled { self?.stopListening() }
        }
    }

    private func stopListening() {
        player?.cancel()
        player = nil
        sounding.forEach { $0.cancel() }
        sounding = []
        listening = nil
        acceptsKeysFrom = .now
    }

    // MARK: Showing

    /// The moment to play next, or that sounds.
    private var currentMoment: Int? {
        guard let passage else { return nil }
        if let listening { return listening }
        if own.inTime {
            guard let run = session.run else { return 0 }
            return run.marks.firstIndex { $0.contains(nil) }
        }
        return walk.flatMap { $0.isFinished ? nil : $0.next } ?? (result == nil && !passage.moments.isEmpty ? 0 : nil)
    }

    var cursor: Int? { currentMoment.flatMap { passage?.moments.indices.contains($0) == true ? passage?.moments[$0].tick : nil } }

    var marks: [SongPassage.NoteRef: TempoResult.Mark] {
        guard let passage, listening == nil else { return [:] }
        if own.inTime { return session.run.map(passage.marks) ?? [:] }
        return walk?.marks ?? [:]
    }

    /// The keys that sound while listening.
    var soundingKeys: [Int] {
        guard let listening, let passage, passage.moments.indices.contains(listening) else { return [] }
        return passage.moments[listening].keys
    }
}
