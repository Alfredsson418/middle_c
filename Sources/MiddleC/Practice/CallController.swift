import AVFoundation
import MiddleCCore
import Observation
import SwiftUI

/// Call and response with the band: a phrase in one bar, the player's answer in the next. The band's grid is the only clock:
/// phrases are scheduled on it in samples, and keys are placed in the bar by when they went down.
@MainActor
@Observable
final class CallController {
    enum Phase { case waiting, listening, answering }

    private(set) var game: CallAndResponse?
    private(set) var phase = Phase.waiting
    /// The key sounding in the phrase, once keys are shown.
    private(set) var shownKey: Int?
    /// The phrase just answered, until the next one begins.
    private(set) var answered: (phrase: CallPhrase, outcome: CallAndResponse.Outcome)?

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let band: Band
    @ObservationIgnored private var follower: Task<Void, Never>?
    @ObservationIgnored private var isEasy = false
    @ObservationIgnored private var take: Int?
    /// The bar the phrase is played in; the answer is the bar after it.
    @ObservationIgnored private var callBar: Int?
    @ObservationIgnored private var sounds: [CallPhrase: AVAudioPCMBuffer] = [:]
    @ObservationIgnored private var rendering: Set<CallPhrase> = []
    @ObservationIgnored private var rng = SystemRandomNumberGenerator()

    /// The answer ends here, in beats of its bar: after the last note, before the band's next bar has to be decided.
    private static let answerEnd = 3.3
    /// Eager players come in a little early.
    private static let answerStart = -0.5

    init(settings: SettingsStore, band: Band, input: InputHub) {
        self.settings = settings
        self.band = band
        input.addEventHandler { [weak self] in self?.handle($0) }
    }

    /// `isEasy`: with three notes, for beginners.
    func activate(isEasy: Bool = false) {
        self.isEasy = isEasy
        follower?.cancel()
        follower = Task { [weak self] in
            while !Task.isCancelled {
                self?.follow()
                try? await Task.sleep(for: .milliseconds(20))
            }
        }
    }

    /// The key to light: the phrase's first one, and each as it sounds when it's been hard.
    var markedKey: Int? {
        guard let game, band.isRunning else { return nil }
        if let shownKey { return shownKey }
        guard answered == nil, game.found == 0, !game.showsKeys || phase == .answering else { return nil }
        return game.phrase.notes[0]
    }

    func deactivate() {
        follower?.cancel()
        follower = nil
        reset()
        game = nil
    }

    // MARK: Private

    private func reset() {
        take = nil
        callBar = nil
        sounds = [:]
        rendering = []
        if phase != .waiting { phase = .waiting }
        if shownKey != nil { shownKey = nil }
        if answered != nil { answered = nil }
    }

    private func follow() {
        guard let grid = band.grid, let tune = band.tune else {
            if take != nil { reset() }
            return
        }
        if band.take != take {
            // Just started, or another tune or tempo.
            reset()
            take = band.take
            if game?.scale != tune.scale || game?.style != tune.style {
                game = CallAndResponse(scale: tune.scale, style: tune.style, length: game?.length ?? CallPhrase.lengths.lowerBound, isEasy: isEasy,
                                       using: &rng)
            }
        }
        guard let game else { return }
        render(game.phrase)
        render(game.upNext)
        guard let callBar else { return schedule(on: grid) }

        let beat = grid.beat(at: .now) - Double(callBar * BandTune.beatsPerBar)
        let bar = Double(BandTune.beatsPerBar)
        if beat >= bar + Self.answerEnd {
            finish(on: grid)
        } else if beat >= bar + Self.answerStart {
            if phase == .listening {
                self.game?.begin()
                phase = .answering
            }
        } else if beat >= 0, phase == .waiting {
            phase = .listening
            answered = nil
        }
        let key = phase == .listening && game.showsKeys ? game.phrase.note(at: beat) : nil
        if key != shownKey { shownKey = key }
    }

    private func finish(on grid: BeatGrid) {
        guard let phrase = game?.phrase else { return }
        let tolerance = settings.value.rhythm.strictness.tolerance / grid.beatDuration
        if let outcome = game?.finish(tolerance: tolerance, using: &rng) {
            answered = (phrase, outcome)
            AccessibilityNotification.Announcement(outcome.text(of: phrase.notes.count)).post()
        }
        phase = .waiting
        callBar = nil
        if let game { sounds = sounds.filter { $0.key == game.phrase || $0.key == game.upNext } }
        schedule(on: grid)
    }

    /// The next pair of bars that there's still time for. If the sound isn't ready it's tried again in a moment.
    private func schedule(on grid: BeatGrid) {
        guard let game, let sound = sounds[game.phrase] else { return }
        let pair = max(0, Int((grid.beat(at: .now) / Double(2 * BandTune.beatsPerBar)).rounded(.up)))
        if band.play(sound, atBar: 2 * pair) { callBar = 2 * pair }
    }

    private func render(_ phrase: CallPhrase) {
        guard let take, let bpm = band.grid?.bpm, sounds[phrase] == nil, rendering.insert(phrase).inserted else { return }
        Task { [weak self] in
            let sound = try? await BandRenderer.render(phrase.bandNotes, beats: BandTune.beatsPerBar, bpm: Int(bpm), parts: [.lead])
            guard let self, self.take == take else { return }
            rendering.remove(phrase)
            sounds[phrase] = sound
        }
    }

    private func handle(_ event: NoteEvent) {
        guard follower != nil, event.isNoteOn, phase == .answering, let grid = band.grid, let callBar else { return }
        let beat = grid.beat(at: event.timestamp - settings.value.calibration) - Double((callBar + 1) * BandTune.beatsPerBar)
        guard beat >= Self.answerStart, beat < Self.answerEnd else { return }
        game?.play(Int(event.midiNote), atBeat: beat)
    }
}

extension CallAndResponse.Outcome {
    /// What happened, and what comes next. Never a verdict.
    func text(of count: Int) -> String {
        switch self {
        case .clean(inTime: true): "Every note, right in time!"
        case .clean(inTime: false): "Every note!"
        case .found: "You found every note"
        case .partly(0): "Listen once more"
        case .partly(let found): "\(found) of \(count) found. Listen once more"
        case .silent: "Here it comes again. Join in when you like"
        }
    }
}
