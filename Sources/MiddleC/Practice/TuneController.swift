import MiddleCCore
import Observation
import SwiftUI

/// First Tunes: a tune by yourself, where the app waits for every note, and then the same tune with the band, where the beat
/// goes on. Only consumes input while its screen is visible.
@MainActor
@Observable
final class TuneController {
    private(set) var session = Quiz<TuneItem>()
    /// The tune is played with the band, round after round, until it's stopped.
    private(set) var isWithBand = false
    /// How this round is going; nil during the count-in and by yourself.
    private(set) var round: TempoResult?
    /// The round before it.
    private(set) var lastRound: TempoResult?
    /// The band's tempo when it follows the player.
    private(set) var tempo: FollowingTempo?

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private let band: Band
    @ObservationIgnored private var isActive = false
    @ObservationIgnored private var follower: Task<Void, Never>?
    @ObservationIgnored private var run: KeyRun?
    @ObservationIgnored private var roundIndex = 0
    @ObservationIgnored private var take: Int?

    /// A new round begins this long before its first beat, for those who come in early.
    private static let earlyBeats = 0.5
    /// Middle C ends many tunes, so it only goes on after a moment.
    private static let pause: Duration = .milliseconds(700)

    init(settings: SettingsStore, stats: StatsController, band: Band, input: InputHub) {
        self.settings = settings
        self.stats = stats
        self.band = band
        input.addEventHandler { [weak self] in self?.handle($0) }
    }

    var item: TuneItem? { session.currentItem }

    var lastAttempt: Quiz<TuneItem>.Attempt? {
        if case .revealed(let attempt) = session.phase { attempt } else { nil }
    }

    var bandIsReady: Bool { item.map { $0.isReadyForBand(stats.book[$0]) } ?? false }

    func activate() {
        isActive = true
        settingsChanged()
        // The one played least, from the easiest.
        if item == nil, let first = candidates.min(by: { correct($0) < correct($1) }) { choose(first) }
        if lastAttempt != nil { playAgain() }
    }

    func deactivate() {
        isActive = false
        stopBand()
    }

    /// The same tune with a little more to it, once it goes well: the left hand's long notes, and then its chords.
    var nextHands: TuneHands? { lastAttempt?.isCorrect == true ? item?.hand.next : nil }

    /// Another hand or level: the same tune if it's still there.
    func settingsChanged() {
        guard isActive, let item, !candidates.contains(item) else { return }
        if let new = candidates.first(where: { $0.tune == item.tune }) ?? candidates.first { choose(new) }
    }

    func choose(_ item: TuneItem) {
        stopBand()
        session.present(item)
    }

    func playAgain() {
        if let item { choose(item) }
    }

    /// The next one in the list, or the one before it, going round.
    func move(by step: Int) {
        let all = candidates
        guard let item, let index = all.firstIndex(of: item) else { return }
        choose(all[(index + step + all.count) % all.count])
    }

    /// The button at the end of a tune, for middle C to press.
    func goOn(_ event: NoteEvent) -> Bool {
        guard isActive, !isWithBand, let attempt = lastAttempt, event.timestamp > attempt.answeredAt + Self.pause else { return false }
        if bandIsReady { startBand() } else { playAgain() }
        return true
    }

    // MARK: By yourself

    private var candidates: [TuneItem] { settings.value.firstTunes.candidates() }

    private func correct(_ item: TuneItem) -> Int { stats.book[item]?.correct ?? 0 }

    private func handle(_ event: NoteEvent) {
        guard isActive else { return }
        if isWithBand { return playAlong(event) }
        guard let attempt = session.handle(event, acceptAnyOctave: false) else {
            if event.isNoteOn, let hint { AccessibilityNotification.Announcement(hint).post() }
            return
        }
        stats.record(attempt)
        AccessibilityNotification.Announcement(attempt.isCorrect ? "Every note" : "You found every note, after \(attempt.slips)").post()
    }

    private var judge: AnswerJudge? { lastAttempt == nil ? session.judge : nil }

    var hint: String? {
        guard !isWithBand, let item, let judge, judge.missesInARow > 0 else { return nil }
        return item.hint(Miss(notes: judge.played, count: judge.missesInARow, position: item.position(in: judge)))
    }

    /// The notes to play now, counted among the tune's: more than one with both hands, none once they've all been played.
    var next: [Int] {
        guard let item else { return [] }
        if isWithBand {
            guard let round else { return item.together[0] }
            guard let first = round.next else { return [] }
            return item.together.first { $0.contains(first) }?.filter { round.marks[$0] == nil } ?? []
        }
        return lastAttempt == nil ? item.walk(judge?.played ?? []).open : []
    }

    /// The keys to light, when that's wanted: without the lights only once they've been missed twice.
    var litKeys: [Int] {
        guard let item, settings.value.firstTunes.lightsNextKey || (judge?.missesInARow ?? 0) > 1 else { return [] }
        let pitches = item.pitches
        return next.map { pitches[$0].midiNumber }
    }

    /// Keys that were just found, for as long as they're held: what else starts with them, and the last one played, so that the
    /// same note twice in a row can be told apart.
    var foundKeys: [Int] {
        guard !isWithBand, let item, let judge, let last = judge.played.last else { return [] }
        let open = item.walk(judge.played).open, pitches = item.pitches
        let now = item.together.first { !open.isEmpty && $0.contains(open[0]) } ?? []
        let done = now.filter { !open.contains($0) }.map { pitches[$0].midiNumber }
        return done + (judge.missesInARow == 0 ? [last] : [])
    }

    /// How each note went: green, orange when it took another try or was missed by the band's beat, nothing before it's played.
    var noteColors: [Color?] {
        guard let item else { return [] }
        if isWithBand { return (round?.marks ?? []).map { $0.map { $0.isRightKey ? .green : .orange } } }
        return item.walk(lastAttempt?.playedNotes.map(Int.init) ?? judge?.played ?? []).marks.map { $0.map { $0 == .right ? .green : .orange } }
    }

    // MARK: With the band

    func startBand() {
        guard let item, !isWithBand else { return }
        session.present(item)
        isWithBand = true
        lastRound = nil
        band.volume = settings.value.firstTunes.bandVolume
        band.start(item.bandTune, bpm: settings.value.firstTunes.bpm)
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
        round = nil
        tempo = nil
        if let item { session.present(item) }
    }

    /// The player set another tempo: it starts over at that one.
    func tempoChanged() {
        guard isWithBand, let item else { return }
        band.change(to: item.bandTune, bpm: settings.value.firstTunes.bpm)
        followTempo()
    }

    /// Following was turned on or off. Off, the band stays at the tempo it has.
    func followTempo() {
        guard isWithBand else { return }
        let own = settings.value.firstTunes
        tempo = own.tempoFollows ? FollowingTempo(bpm: own.bpm, in: FirstTunesSettings.tempoRange) : nil
    }

    private func follow() {
        guard isWithBand, let item else { return }
        // It couldn't start, or something else stopped it.
        guard band.isRunning else { return stopBand() }
        guard let grid = band.grid else { return }
        let beats = Double(item.bandTune.beats)
        if band.take != take {
            take = band.take
            roundIndex = 0
            begin(item, on: grid)
            if let tempo { band.getReady(tempo.choices) }
        } else if grid.beat(at: .now) >= Double(roundIndex + 1) * beats - Self.earlyBeats {
            finishRound(of: item, seconds: beats * grid.beatDuration.seconds)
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
        run?.advance(to: .now)
        publish()
    }

    private func begin(_ item: TuneItem, on grid: BeatGrid) {
        let start = BeatGrid(start: grid.time(ofBeat: Double(roundIndex * item.bandTune.beats)), bpm: grid.bpm)
        run = KeyRun(moments: item.moments, beatCount: item.bandTune.beats, anyOctave: false, grid: start,
                     tolerance: settings.value.rhythm.strictness.tolerance, calibration: settings.value.calibration)
    }

    private func playAlong(_ event: NoteEvent) {
        guard event.isNoteOn else { return }
        follow()
        run?.handle(noteOnAt: event.timestamp, key: Int(event.midiNote))
        publish()
    }

    /// Only when it changes, so views aren't redrawn for nothing.
    private func publish() {
        let now = run.map(TempoResult.init)
        if now != round { round = now }
    }

    /// Every note found, whenever it came, counts like a clean try by yourself. Anything else is only practice time: the tune is
    /// known already, and the beat didn't wait.
    private func finishRound(of item: TuneItem, seconds: Double) {
        guard let run, !run.played.isEmpty else { return lastRound = nil }
        let result = TempoResult(run)
        lastRound = result
        tempo?.roundEnded(share: result.foundShare, isClean: result.isComplete)
        if result.isComplete {
            stats.note(.tuneWithBand)
            let keys = run.played.compactMap(UInt8.init(exactly:))
            stats.record(.init(item: item, played: keys.first ?? 0, playedNotes: keys, isCorrect: true, responseTime: .seconds(seconds),
                               answeredAt: .now, tempo: result))
        } else {
            stats.recordPlaying(mode: TuneItem.mode, isCorrect: false, seconds: seconds)
        }
    }
}
