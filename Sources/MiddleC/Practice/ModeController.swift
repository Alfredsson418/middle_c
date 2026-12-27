import MiddleCCore
import Observation
import SwiftUI

/// Runs a single-key practice mode (Keyboard Geography, Play It Back): presents an item, takes the first key
/// played as the answer, records it, and moves on after the General delay.
///
/// Each mode is a specialisation with its own session and stats keys; what differs is passed in as closures.
/// Only consumes input while its screen is visible.
@MainActor
@Observable
final class ModeController<Item: QuizItem> {
    typealias Attempt = Quiz<Item>.Attempt

    /// How an item is played with the beat: its notes, each where the rhythm has one.
    struct Pace: Equatable {
        var bpm: Int
        var moments: [KeyRun.Moment]
        var beatsPerBar: Int
        var beatCount: Int
        var anyOctave: Bool

        /// One note at a time.
        init(bpm: Int, notes: [Int], rhythm: RhythmPattern, anyOctave: Bool) {
            self.init(bpm: bpm, moments: zip(rhythm.onsets, notes).map { KeyRun.Moment(beat: $0, notes: [$1]) },
                      beatsPerBar: rhythm.beatsPerBar, beatCount: rhythm.beatCount, anyOctave: anyOctave)
        }

        init(bpm: Int, moments: [KeyRun.Moment], beatsPerBar: Int, beatCount: Int, anyOctave: Bool) {
            self.bpm = bpm
            self.moments = moments
            self.beatsPerBar = beatsPerBar
            self.beatCount = beatCount
            self.anyOctave = anyOctave
        }
    }

    struct Behaviour {
        /// Chooses the next item, given the one on screen.
        var choose: @MainActor (PracticeSettings, StatsBook, Item?) -> Item?
        /// Whether an item can still be asked after a settings change; if not, it's replaced.
        var allows: @MainActor (PracticeSettings, Item) -> Bool
        var acceptAnyOctave: @MainActor (PracticeSettings) -> Bool
        var spokenName: @MainActor (Item, OctaveNaming) -> String
        /// Called when an item appears. Returns how long until it counts as shown (e.g. after a sound), so
        /// response time starts then and keys pressed earlier are ignored.
        var present: @MainActor (Item) -> Duration = { _ in .zero }
        /// Called after each answer, e.g. to play the target.
        var answered: @MainActor (Attempt) -> Void = { _ in }
        /// Stay on the answer at least this long, whatever the General delay (e.g. until a phrase has played).
        var minimumReview: @MainActor (Attempt) -> Duration = { _ in .zero }

        /// Non-nil while the mode is played with the beat instead of at the player's own pace.
        var pace: (@MainActor (PracticeSettings, Item) -> Pace?)?

        /// Items that are made up as you go.
        init(choose: @escaping @MainActor (PracticeSettings, StatsBook, Item?) -> Item?,
             allows: @escaping @MainActor (PracticeSettings, Item) -> Bool,
             acceptAnyOctave: @escaping @MainActor (PracticeSettings) -> Bool,
             spokenName: @escaping @MainActor (Item, OctaveNaming) -> String,
             present: @escaping @MainActor (Item) -> Duration = { _ in .zero },
             answered: @escaping @MainActor (Attempt) -> Void = { _ in },
             minimumReview: @escaping @MainActor (Attempt) -> Duration = { _ in .zero },
             pace: (@MainActor (PracticeSettings, Item) -> Pace?)? = nil) {
            self.choose = choose
            self.allows = allows
            self.acceptAnyOctave = acceptAnyOctave
            self.spokenName = spokenName
            self.present = present
            self.answered = answered
            self.minimumReview = minimumReview
            self.pace = pace
        }

        /// Items from a fixed list, chosen by `WeightedSelector`.
        init(candidates: @escaping @MainActor (PracticeSettings) -> [Item],
             acceptAnyOctave: @escaping @MainActor (PracticeSettings) -> Bool,
             spokenName: @escaping @MainActor (Item, OctaveNaming) -> String,
             present: @escaping @MainActor (Item) -> Duration = { _ in .zero },
             answered: @escaping @MainActor (Attempt) -> Void = { _ in },
             pace: (@MainActor (PracticeSettings, Item) -> Pace?)? = nil) {
            self.init(choose: { settings, stats, previous in
                          var rng = SystemRandomNumberGenerator()
                          return WeightedSelector().select(from: candidates(settings), stats: stats, excluding: previous,
                                                           using: &rng)
                      },
                      allows: { candidates($0).contains($1) },
                      acceptAnyOctave: acceptAnyOctave, spokenName: spokenName, present: present, answered: answered, pace: pace)
        }
    }

    private(set) var session = Quiz<Item>()
    /// The count-in and click, in modes that can be played with the beat.
    let tempo: KeySession?
    @ObservationIgnored private var lastPace: Pace?

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private let behaviour: Behaviour
    @ObservationIgnored private var advanceTask: Task<Void, Never>?
    @ObservationIgnored private var isActive = false

    init(settings: SettingsStore, stats: StatsController, input: InputHub, behaviour: Behaviour) {
        self.settings = settings
        self.stats = stats
        self.behaviour = behaviour
        tempo = behaviour.pace == nil ? nil : KeySession()
        input.addEventHandler { [weak self] event in self?.handle(event) }
        tempo?.onFinish = { [weak self] in self?.finished($0) }
        // The time away doesn't count as thinking time, and a run can't go on without its keys.
        input.addPauseHandler { [weak self] paused in
            if paused { self?.tempo?.cancel() } else { self?.repeatCurrent() }
        }
    }

    var lastAttempt: Attempt? {
        if case .revealed(let attempt) = session.phase { attempt } else { nil }
    }

    func activate() {
        isActive = true
        if session.currentItem == nil || lastAttempt != nil { next() }
        // They may have changed while it was off screen.
        settingsChanged()
    }

    func deactivate() {
        isActive = false
        tempo?.cancel()
        advanceTask?.cancel()
    }

    func skip() { next() }

    func resetSession() {
        session.reset()
        next()
    }

    /// Presents the current item again (e.g. replays its sound), restarting its timer.
    func repeatCurrent() {
        guard isActive, case .awaiting(let item, _) = session.phase else { return }
        present(item)
    }

    func settingsChanged() {
        guard isActive else { return }
        updatePace()
        if let item = session.currentItem, !behaviour.allows(settings.value, item) { next() }
    }

    private func handle(_ event: NoteEvent) {
        guard isActive else { return }
        if pace != nil { return handlePaced(event) }
        guard
              let attempt = session.handle(event, acceptAnyOctave: behaviour.acceptAnyOctave(settings.value))
        else { return }
        stats.record(attempt)
        behaviour.answered(attempt)
        let name = behaviour.spokenName(attempt.item, settings.value.octaveNaming)
        AccessibilityNotification.Announcement(attempt.isCorrect ? "Correct, \(name)" : "Wrong, it was \(name)").post()
        let delay = max(.seconds(attempt.isCorrect ? settings.value.delayAfterCorrect : settings.value.delayAfterWrong),
                        behaviour.minimumReview(attempt))
        advanceTask?.cancel()
        advanceTask = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            self?.next()
        }
    }

    // MARK: With the beat

    var pace: Pace? { session.currentItem.flatMap { behaviour.pace?(settings.value, $0) } }

    /// How the notes went so far, or in the run just finished.
    var tempoResult: TempoResult? {
        if let attempt = lastAttempt { return attempt.tempo }
        return (tempo?.run).map(TempoResult.init)
    }

    func startOrStop() {
        guard let tempo else { return }
        if tempo.isRunning { tempo.cancel() } else { startPaced() }
    }

    private func startPaced() {
        // The same one again after a mistake.
        if let attempt = lastAttempt { attempt.isCorrect ? next() : session.present(attempt.item) }
        guard isActive, let tempo, let pace else { return }
        let plan = BeatPlan(beatsPerBar: pace.beatsPerBar, beatCount: pace.beatCount, onsets: pace.moments.map(\.beat))
        let tolerance = settings.value.rhythm.strictness.tolerance, calibration = settings.value.calibration
        tempo.start(KeySession.Take(plan: plan, bpm: pace.bpm, clickVolume: settings.value.metronome.volume, makeRun: {
            KeyRun(moments: pace.moments, beatCount: pace.beatCount, anyOctave: pace.anyOctave, grid: $0, tolerance: tolerance,
                   calibration: calibration)
        }, endsWithLastNote: true))
    }

    /// Any key goes on between runs, so hands can stay on the keyboard.
    private func handlePaced(_ event: NoteEvent) {
        guard let tempo, tempo.handle(event) else { return }
        // After a clean one, a look at the next before it starts.
        if lastAttempt?.isCorrect == true { next() } else { startPaced() }
    }

    private func finished(_ run: KeyRun) {
        // Nobody played: don't count it.
        guard isActive, let item = session.currentItem, !run.played.isEmpty else {
            tempo?.cancel()
            return
        }
        let result = TempoResult(run)
        let keys = run.played.compactMap(UInt8.init(exactly:))
        let attempt = Attempt(item: item, played: keys.first ?? 0, playedNotes: keys, isCorrect: result.isClean, mistakes: result.mistakes,
                              responseTime: run.grid.beatDuration * item.timedNoteCount, answeredAt: .now, tempo: result)
        session.reveal(attempt)
        stats.record(attempt)
        behaviour.answered(attempt)
        AccessibilityNotification.Announcement(result.summary).post()
    }

    /// Switched on or off, or another tempo: start over.
    private func updatePace() {
        guard let tempo else { return }
        tempo.setClickVolume(settings.value.metronome.volume)
        let pace = pace
        if (pace == nil) != (lastPace == nil), session.currentItem != nil {
            tempo.cancel()
            // Nothing moves on by itself with the beat, and nothing waits without it.
            next()
        } else if pace?.bpm != lastPace?.bpm {
            tempo.cancel()
        }
        lastPace = pace
    }

    private func next() {
        tempo?.cancel()
        advanceTask?.cancel()
        guard let item = behaviour.choose(settings.value, stats.book, session.currentItem) else { return }
        present(item)
        lastPace = pace
    }

    private func present(_ item: Item) {
        session.present(item, at: .now + behaviour.present(item))
    }
}

typealias GeographyController = ModeController<GeographyItem>
typealias PlayBackController = ModeController<PlayBackItem>
typealias IntervalController = ModeController<IntervalItem>
typealias ScaleController = ModeController<ScaleItem>
typealias ScaleRunController = ModeController<ScaleRunItem>
typealias ChordController = ModeController<ChordItem>
typealias KeySignatureController = ModeController<KeySignatureItem>
typealias SightReadingController = ModeController<PhraseItem>

extension ModeController where Item == GeographyItem {
    static func geography(settings: SettingsStore, stats: StatsController, sound: SoundController,
                          input: InputHub) -> GeographyController {
        GeographyController(settings: settings, stats: stats, input: input, behaviour: Behaviour(
            candidates: { $0.geography.candidates() },
            acceptAnyOctave: { $0.geography.octaveMode == .any },
            spokenName: { $0.prompt($1) },
            answered: { sound.playTargetIfNeeded(after: $0) }
        ))
    }
}

extension ModeController where Item == PlayBackItem {
    /// Gap between the reference C and the note.
    static let referenceGap: Duration = .milliseconds(800)
    /// Between the notes of an interval or a melody.
    static let noteGap: Duration = .milliseconds(550)

    static func playBack(settings: SettingsStore, stats: StatsController, sound: SoundController,
                         input: InputHub) -> PlayBackController {
        let player = PlayBackPlayer(sound: sound)
        return PlayBackController(settings: settings, stats: stats, input: input, behaviour: Behaviour(
            choose: { settings, stats, previous in
                var rng = SystemRandomNumberGenerator()
                return settings.playBack.next(stats: stats, excluding: previous, using: &rng)
            },
            allows: { $0.playBack.allows($1) },
            acceptAnyOctave: { $0.playBack.octaveMode == .any },
            spokenName: { $0.name($1) },
            present: { item in
                player.stop()
                var delay = Duration.zero
                if settings.value.playBack.playReference, item.usesReference {
                    player.play([item.referenceMIDI], gap: .zero, after: .zero)
                    delay = referenceGap
                }
                // Answers count from the last note on; before that there's nothing to answer yet.
                return player.play(item.notes, gap: item.isTogether ? .zero : noteGap, after: delay)
            },
            answered: { attempt in
                // Hearing the right note after a miss is the lesson, whatever the general playback setting.
                guard !attempt.isCorrect else { return }
                player.stop()
                player.play(attempt.item.notes, gap: attempt.item.isTogether ? .zero : noteGap, after: .milliseconds(350))
            },
            minimumReview: { attempt in
                guard !attempt.isCorrect, attempt.item.notes.count > 1 else { return .zero }
                return .milliseconds(1250) + (attempt.item.isTogether ? .zero : noteGap * (attempt.item.notes.count - 1))
            }
        ))
    }
}

/// Plays what's to be heard, and can stop: skipping halfway through a melody shouldn't leave it sounding under the next one.
@MainActor
private final class PlayBackPlayer {
    private let sound: SoundController
    private var playing: [Task<Void, Never>] = []

    init(sound: SoundController) { self.sound = sound }

    /// Returns when the last note starts.
    @discardableResult
    func play(_ notes: [Int], gap: Duration, after delay: Duration) -> Duration {
        for (index, note) in notes.enumerated() {
            if let task = sound.play(UInt8(clamping: note), after: delay + gap * index) { playing.append(task) }
        }
        return delay + gap * (notes.count - 1)
    }

    func stop() {
        playing.forEach { $0.cancel() }
        playing.removeAll()
    }
}

extension ModeController where Item == IntervalItem {
    static func intervals(settings: SettingsStore, stats: StatsController, sound: SoundController,
                          input: InputHub) -> IntervalController {
        IntervalController(settings: settings, stats: stats, input: input, behaviour: Behaviour(
            candidates: { $0.intervals.candidates() },
            acceptAnyOctave: { _ in false },
            spokenName: { $0.spokenName($1) },
            answered: { attempt in
                let item = attempt.item
                sound.playTargetIfNeeded(after: attempt, notes: item.notes.map(\.midiNumber),
                                         gap: item.presentation == .harmonic ? nil : .milliseconds(450))
            }
        ))
    }
}

extension ModeController where Item == ScaleItem {
    static func scales(settings: SettingsStore, stats: StatsController, sound: SoundController,
                       input: InputHub) -> ScaleController {
        ScaleController(settings: settings, stats: stats, input: input, behaviour: Behaviour(
            candidates: { $0.scales.candidates() },
            acceptAnyOctave: { _ in true },
            spokenName: { item, _ in item.scale.name },
            answered: { attempt in
                let item = attempt.item
                if let degrees = attempt.tempo.map(item.degreeResults) ?? item.degreeResults(played: attempt.playedNotes.map(Int.init)) {
                    stats.record(keys: degrees.enumerated().map { (ScaleItem.degreeKey(item.scale, degree: $0 + 1), $1) },
                                 responseTime: attempt.responseTime)
                }
                // With the beat, the next key starts another go, so nothing plays over it.
                guard attempt.tempo == nil else { return }
                sound.playTargetIfNeeded(after: attempt, notes: item.pitches.map(\.midiNumber), gap: .milliseconds(220))
            },
            pace: { settings, item in
                guard settings.scales.tempo.isOn, item.answerMode == .ascending else { return nil }
                return Pace(bpm: settings.scales.tempo.bpm, notes: item.pitches.map(\.midiNumber),
                            rhythm: .steady(noteCount: item.pitches.count), anyOctave: true)
            }
        ))
    }
}

extension ModeController where Item == ScaleRunItem {
    static func scaleRuns(settings: SettingsStore, stats: StatsController, input: InputHub) -> ScaleRunController {
        // The scale to play again. Skipping goes past it.
        var again: ScaleRunItem?
        return ScaleRunController(settings: settings, stats: stats, input: input, behaviour: Behaviour(
            choose: { settings, stats, previous in
                defer { again = nil }
                if let again, settings.scalePractice.candidates().contains(again) { return again }
                var rng = SystemRandomNumberGenerator()
                return WeightedSelector().select(from: settings.scalePractice.candidates(), stats: stats, excluding: previous, using: &rng)
            },
            allows: { $0.scalePractice.candidates().contains($1) },
            acceptAnyOctave: { _ in true },
            spokenName: { item, _ in item.scale.name },
            answered: { again = !$0.isCorrect && settings.value.scalePractice.repeatsAfterMistakes ? $0.item : nil },
            // Time to look at how even it was.
            minimumReview: { _ in .seconds(2.5) }
        ))
    }
}

extension ModeController where Item == ChordItem {
    static func chords(settings: SettingsStore, stats: StatsController, sound: SoundController,
                       input: InputHub) -> ChordController {
        ChordController(settings: settings, stats: stats, input: input, behaviour: Behaviour(
            candidates: { $0.chords.candidates() },
            acceptAnyOctave: { _ in true },
            spokenName: { item, _ in item.spokenName },
            answered: { attempt in
                sound.playTargetIfNeeded(after: attempt, notes: attempt.item.pitches.map(\.midiNumber), gap: nil)
            }
        ))
    }
}

extension ModeController where Item == KeySignatureItem {
    /// Each item decides whether the octave counts (naming: no; reading: yes), so `acceptAnyOctave` is unused.
    static func keySignatures(settings: SettingsStore, stats: StatsController, sound: SoundController,
                              input: InputHub) -> KeySignatureController {
        KeySignatureController(settings: settings, stats: stats, input: input, behaviour: Behaviour(
            candidates: { $0.keySignatures.candidates() },
            acceptAnyOctave: { _ in false },
            spokenName: { $0.spokenName($1) },
            answered: { sound.playTargetIfNeeded(after: $0) }
        ))
    }
}

extension ModeController where Item == PhraseItem {
    /// Time between notes when the phrase is played back.
    private static let playbackGap: Duration = .milliseconds(300)

    /// Phrases are made up as you go, and always judged in the written octave.
    static func sightReading(settings: SettingsStore, stats: StatsController, sound: SoundController,
                             input: InputHub) -> SightReadingController {
        SightReadingController(settings: settings, stats: stats, input: input, behaviour: Behaviour(
            choose: { settings, stats, previous in
                var rng = SystemRandomNumberGenerator()
                return settings.nextPhrase(stats: stats, excluding: previous, using: &rng)
            },
            allows: { $0.allows($1) },
            acceptAnyOctave: { _ in false },
            spokenName: { item, naming in item.hands == .one ? item.pitches.map { $0.name(naming) }.joined(separator: ", ") : "the phrase" },
            answered: { attempt in
                guard attempt.tempo == nil else { return }
                sound.playTargetIfNeeded(after: attempt, notes: attempt.item.pitches.map(\.midiNumber), gap: playbackGap)
            },
            // Hear the whole phrase before the next one appears.
            minimumReview: { attempt in
                PlaybackPolicy.shouldPlayTarget(after: attempt, settings: settings.value)
                    ? .seconds(1) + playbackGap * attempt.item.pitches.count : .zero
            },
            pace: { settings, item in
                guard settings.sightReading.tempo.isOn else { return nil }
                return Pace(bpm: settings.sightReading.tempo.bpm, moments: item.timedMoments,
                            beatsPerBar: item.score?.beatsPerBar ?? item.pattern.beatsPerBar,
                            beatCount: item.score.map { $0.barCount * $0.beatsPerBar } ?? item.pattern.beatCount, anyOctave: false)
            }
        ))
    }
}

extension Quiz.Attempt where Item: QuizItem {
    /// The key to mark as correct: with any octave allowed, the target's note in the octave nearest the key
    /// played, so the green key appears next to where the hand is.
    func targetKey(octaveMatters: Bool) -> UInt8? {
        let target = item.pitch.midiNumber
        guard !octaveMatters else { return item.pitch.midiNote }
        let played = Int(self.played)
        let offset = ((target - played) % 12 + 12) % 12
        let nearest = offset <= 6 ? played + offset : played + offset - 12
        return (0...127).contains(nearest) ? UInt8(nearest) : nil
    }
}
