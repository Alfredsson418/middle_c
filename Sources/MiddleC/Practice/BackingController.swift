import MiddleCCore
import Observation
import SwiftUI

/// Chord Backing: the chords by yourself, where the app waits for each of them, and then with the band, which plays everything
/// but the chords. Only consumes input while its screen is visible.
@MainActor
@Observable
final class BackingController {
    private(set) var session = Quiz<BackingItem>()
    private(set) var isWithBand = false
    /// How each chord of this round went; empty during the count-in.
    private(set) var marks: [BackingRun.Mark?] = []
    /// The bar to play now, with the band.
    private(set) var bar = 0
    private(set) var lastRound: BackingRun?
    /// The band's tempo when it follows the player.
    private(set) var tempo: FollowingTempo?

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private let band: Band
    @ObservationIgnored private var isActive = false
    @ObservationIgnored private var follower: Task<Void, Never>?
    @ObservationIgnored private var run: BackingRun?
    @ObservationIgnored private var roundIndex = 0
    @ObservationIgnored private var take: Int?

    /// Middle C is in many last chords, so it only goes on after a moment.
    private static let pause: Duration = .milliseconds(1200)

    init(settings: SettingsStore, stats: StatsController, band: Band, input: InputHub) {
        self.settings = settings
        self.stats = stats
        self.band = band
        input.addEventHandler { [weak self] in self?.handle($0) }
    }

    var item: BackingItem? { session.currentItem }

    var lastAttempt: Quiz<BackingItem>.Attempt? {
        if case .revealed(let attempt) = session.phase { attempt } else { nil }
    }

    var bandIsReady: Bool { item.map { $0.isReadyForBand(stats.book[$0]) } ?? false }

    func activate() {
        isActive = true
        settingsChanged()
        if item == nil, let first = candidates.min(by: { correct($0) < correct($1) }) { choose(first) }
        if lastAttempt != nil { playAgain() }
    }

    func deactivate() {
        isActive = false
        stopBand()
    }

    func settingsChanged() {
        guard isActive, let item, !candidates.contains(item), let first = candidates.first else { return }
        choose(first)
    }

    func choose(_ item: BackingItem) {
        stopBand()
        session.present(item)
    }

    func playAgain() {
        if let item { choose(item) }
    }

    func move(by step: Int) {
        let all = candidates
        guard let item, let index = all.firstIndex(of: item) else { return }
        choose(all[(index + step + all.count) % all.count])
    }

    /// The button at the end, for middle C to press.
    func goOn(_ event: NoteEvent) -> Bool {
        guard isActive, !isWithBand, let attempt = lastAttempt, event.timestamp > attempt.answeredAt + Self.pause else { return false }
        if bandIsReady { startBand() } else { playAgain() }
        return true
    }

    private var candidates: [BackingItem] { settings.value.backing.candidates() }
    private func correct(_ item: BackingItem) -> Int { stats.book[item]?.correct ?? 0 }

    // MARK: By yourself

    private func handle(_ event: NoteEvent) {
        guard isActive else { return }
        if isWithBand { return playAlong(event) }
        guard let attempt = session.handle(event, acceptAnyOctave: true) else {
            if event.isNoteOn, let hint { AccessibilityNotification.Announcement(hint).post() }
            return
        }
        stats.record(attempt)
        AccessibilityNotification.Announcement(attempt.isCorrect ? "Every chord" : "You found every chord").post()
    }

    private var judge: AnswerJudge? { session.judge }

    var hint: String? {
        guard !isWithBand, lastAttempt == nil, let item, let judge, judge.missesInARow > 0 else { return nil }
        return item.hint(Miss(notes: judge.played, count: judge.missesInARow, position: judge.progress))
    }

    /// The bar to play now; nil once it's all been played.
    var current: Int? {
        if isWithBand { return bar }
        return lastAttempt == nil ? judge?.progress ?? 0 : nil
    }

    /// The keys to light, when that's wanted: without the lights only once the chord has been missed twice.
    var litKeys: [Int] {
        let own = settings.value.backing
        guard let item, let current, own.lightsKeys || !isWithBand && (judge?.missesInARow ?? 0) > 1 else { return [] }
        return item.backing.chords[current].keys(own.shape)
    }

    /// How each chord went: green, or orange when it took another try or wasn't all there; nothing before it's played.
    var colors: [Color?] {
        guard let item else { return [] }
        if isWithBand { return marks.map { $0.map { $0.isFull ? .green : .orange } } }
        let done = lastAttempt == nil ? judge?.progress ?? 0 : item.backing.chords.count, missed = judge?.missedAt ?? []
        return item.backing.chords.indices.map { $0 >= done ? nil : missed.contains($0) ? .orange : .green }
    }

    // MARK: With the band

    func startBand() {
        guard let item, !isWithBand else { return }
        session.present(item)
        isWithBand = true
        lastRound = nil
        bar = 0
        band.volume = settings.value.backing.bandVolume
        band.start(item.backing.bandTune, bpm: settings.value.backing.bpm)
        followTempo()
        follower = Task { [weak self] in
            while !Task.isCancelled {
                self?.follow()
                try? await Task.sleep(for: .milliseconds(20))
            }
        }
    }

    func stopBand() {
        guard isWithBand else { return }
        follower?.cancel()
        follower = nil
        isWithBand = false
        band.stop()
        take = nil
        run = nil
        marks = []
        tempo = nil
        if let item { session.present(item) }
    }

    /// The player set another tempo: it starts over at that one.
    func tempoChanged() {
        guard isWithBand, let item else { return }
        band.change(to: item.backing.bandTune, bpm: settings.value.backing.bpm)
        followTempo()
    }

    /// Following was turned on or off. Off, the band stays at the tempo it has.
    func followTempo() {
        guard isWithBand else { return }
        let own = settings.value.backing
        tempo = own.tempoFollows ? FollowingTempo(bpm: own.bpm, in: BackingSettings.tempoRange) : nil
    }

    private func follow() {
        guard isWithBand, let item else { return }
        // It couldn't start, or something else stopped it.
        guard band.isRunning else { return stopBand() }
        guard let grid = band.grid else { return }
        run?.advance(to: .now)
        if band.take != take {
            take = band.take
            roundIndex = 0
            begin(item, on: grid)
            if let tempo { band.getReady(tempo.choices) }
        } else if let run, !run.marks.contains(nil) {
            let beats = item.backing.bandTune.beats
            finish(run, of: item, seconds: Double(beats) * grid.beatDuration.seconds)
            if let tempo, tempo.bpm != Int(grid.bpm), band.goOver(to: tempo.bpm, afterRounds: roundIndex + 1), let new = band.grid {
                take = band.take
                roundIndex = 0
                begin(item, on: new)
            } else {
                roundIndex += 1
                begin(item, on: grid)
            }
            if let tempo { band.getReady(tempo.choices + [tempo.bpm]) }
        }
        publish()
    }

    private func begin(_ item: BackingItem, on grid: BeatGrid) {
        let start = BeatGrid(start: grid.time(ofBeat: Double(roundIndex * item.backing.bandTune.beats)), bpm: grid.bpm)
        run = BackingRun(item.backing, grid: start, tolerance: settings.value.rhythm.strictness.tolerance, calibration: settings.value.calibration,
                         held: run?.heldKeys ?? [])
        run?.advance(to: .now)
    }

    private func playAlong(_ event: NoteEvent) {
        follow()
        run?.handle(event)
        publish()
    }

    /// Only when it changes, so views aren't redrawn for nothing.
    private func publish() {
        let now = run?.shown ?? [], at = run?.current ?? 0
        if now != marks { marks = now }
        if at != bar { bar = at }
    }

    /// Every chord there counts like a clean try by yourself. Anything else is only practice time.
    private func finish(_ run: BackingRun, of item: BackingItem, seconds: Double) {
        guard run.hasPlayed else { return lastRound = nil }
        lastRound = run
        tempo?.roundEnded(share: run.share, isClean: run.isClean)
        if run.isClean {
            stats.note(.backedBand)
            stats.record(.init(item: item, played: 0, playedNotes: [], isCorrect: true, responseTime: .seconds(seconds), answeredAt: .now))
        } else {
            stats.recordPlaying(mode: BackingItem.mode, isCorrect: false, seconds: seconds)
        }
    }
}
