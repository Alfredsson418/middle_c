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

        /// Items that are made up as you go.
        init(choose: @escaping @MainActor (PracticeSettings, StatsBook, Item?) -> Item?,
             allows: @escaping @MainActor (PracticeSettings, Item) -> Bool,
             acceptAnyOctave: @escaping @MainActor (PracticeSettings) -> Bool,
             spokenName: @escaping @MainActor (Item, OctaveNaming) -> String,
             present: @escaping @MainActor (Item) -> Duration = { _ in .zero },
             answered: @escaping @MainActor (Attempt) -> Void = { _ in },
             minimumReview: @escaping @MainActor (Attempt) -> Duration = { _ in .zero }) {
            self.choose = choose
            self.allows = allows
            self.acceptAnyOctave = acceptAnyOctave
            self.spokenName = spokenName
            self.present = present
            self.answered = answered
            self.minimumReview = minimumReview
        }

        /// Items from a fixed list, chosen by `WeightedSelector`.
        init(candidates: @escaping @MainActor (PracticeSettings) -> [Item],
             acceptAnyOctave: @escaping @MainActor (PracticeSettings) -> Bool,
             spokenName: @escaping @MainActor (Item, OctaveNaming) -> String,
             present: @escaping @MainActor (Item) -> Duration = { _ in .zero },
             answered: @escaping @MainActor (Attempt) -> Void = { _ in }) {
            self.init(choose: { settings, stats, previous in
                          var rng = SystemRandomNumberGenerator()
                          return WeightedSelector().select(from: candidates(settings), stats: stats, excluding: previous,
                                                           using: &rng)
                      },
                      allows: { candidates($0).contains($1) },
                      acceptAnyOctave: acceptAnyOctave, spokenName: spokenName, present: present, answered: answered)
        }
    }

    private(set) var session = Quiz<Item>()

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private let behaviour: Behaviour
    @ObservationIgnored private var advanceTask: Task<Void, Never>?
    @ObservationIgnored private var isActive = false

    init(settings: SettingsStore, stats: StatsController, input: InputHub, behaviour: Behaviour) {
        self.settings = settings
        self.stats = stats
        self.behaviour = behaviour
        input.addEventHandler { [weak self] event in self?.handle(event) }
        // The time away doesn't count as thinking time.
        input.addPauseHandler { [weak self] paused in if !paused { self?.repeatCurrent() } }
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
        if let item = session.currentItem, !behaviour.allows(settings.value, item) { next() }
    }

    private func handle(_ event: NoteEvent) {
        guard isActive,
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

    private func next() {
        advanceTask?.cancel()
        guard let item = behaviour.choose(settings.value, stats.book, session.currentItem) else { return }
        present(item)
    }

    private func present(_ item: Item) {
        session.present(item, at: .now + behaviour.present(item))
    }
}

typealias GeographyController = ModeController<GeographyItem>
typealias PlayBackController = ModeController<PlayBackItem>
typealias IntervalController = ModeController<IntervalItem>
typealias ScaleController = ModeController<ScaleItem>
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

    static func playBack(settings: SettingsStore, stats: StatsController, sound: SoundController,
                         input: InputHub) -> PlayBackController {
        PlayBackController(settings: settings, stats: stats, input: input, behaviour: Behaviour(
            candidates: { $0.playBack.candidates() },
            acceptAnyOctave: { $0.playBack.octaveMode == .any },
            spokenName: { $0.name($1) },
            present: { item in
                var delay = Duration.zero
                if settings.value.playBack.playReference {
                    sound.play(UInt8(item.referenceMIDI))
                    delay = referenceGap
                }
                sound.play(UInt8(item.pitch.midiNumber), after: delay)
                return delay
            },
            answered: { attempt in
                // Hearing the right note after a miss is the lesson, whatever the general playback setting.
                if !attempt.isCorrect { sound.play(UInt8(attempt.item.pitch.midiNumber), after: .milliseconds(350)) }
            }
        ))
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
                if let degrees = item.degreeResults(played: attempt.playedNotes.map(Int.init)) {
                    stats.record(keys: degrees.enumerated().map { (ScaleItem.degreeKey(item.scale, degree: $0 + 1), $1) },
                                 responseTime: attempt.responseTime)
                }
                sound.playTargetIfNeeded(after: attempt, notes: item.pitches.map(\.midiNumber), gap: .milliseconds(220))
            }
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
            spokenName: { item, naming in item.pitches.map { $0.name(naming) }.joined(separator: ", ") },
            answered: { sound.playTargetIfNeeded(after: $0, notes: $0.item.pitches.map(\.midiNumber), gap: playbackGap) },
            // Hear the whole phrase before the next one appears.
            minimumReview: { attempt in
                PlaybackPolicy.shouldPlayTarget(after: attempt, settings: settings.value)
                    ? .seconds(1) + playbackGap * attempt.item.pitches.count : .zero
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
