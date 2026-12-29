import MiddleCCore
import Observation
import SwiftUI

/// Finger Drumming's practice: finding pads, and playing grooves with the click. Hits are turned into pieces of the kit
/// first, by the player's pad layout, so any controller will do.
@MainActor
@Observable
final class DrumController {
    /// How the last run went.
    struct GrooveResult: Equatable {
        var summary: String
        var tendency: String?
        var isClean: Bool
        /// Where the tempo went after a clean run.
        var nextBPM: Int?
    }

    /// Its two modes, one at a time.
    enum Exercise { case pads, grooves }
    private(set) var exercise = Exercise.pads
    private(set) var quiz = Quiz<DrumPieceItem>()
    /// Looking for a pad that was missed.
    private(set) var search: AnswerSearch<DrumPieceItem>?
    private var comebacks = Comebacks<DrumPieceItem>()
    let session = KeySession()
    private(set) var take: GrooveTake?
    private(set) var result: GrooveResult?
    /// Grooves this session, and those played clean.
    private(set) var playedCount = 0
    private(set) var cleanCount = 0
    /// A note that came in from no pad we know.
    private(set) var unknownNote: Int?
    /// The pad being set up, while that sheet is open; hits then go there.
    var setupPad: Int?

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private let sound: SoundController
    @ObservationIgnored private var isActive = false
    @ObservationIgnored private var advanceTask: Task<Void, Never>?

    init(settings: SettingsStore, stats: StatsController, sound: SoundController, input: InputHub) {
        self.settings = settings
        self.stats = stats
        self.sound = sound
        input.addEventHandler { [weak self] event in self?.handle(event) }
        input.addPauseHandler { [weak self] paused in
            if paused { self?.session.cancel() } else { self?.presentAgain() }
        }
        session.onFinish = { [weak self] in self?.finished($0) }
    }

    private var own: DrumSettings { settings.value.drums }

    var lastAttempt: Quiz<DrumPieceItem>.Attempt? {
        if case .revealed(let attempt) = quiz.phase { attempt } else { nil }
    }

    func activate(_ exercise: Exercise) {
        if exercise != self.exercise {
            session.cancel()
            advanceTask?.cancel()
            self.exercise = exercise
        }
        isActive = true
        settingsChanged()
        if exercise == .pads, quiz.currentItem == nil || lastAttempt != nil { nextPiece() } else { presentAgain() }
    }

    /// Does nothing if the other mode has taken over: it appears before this one is gone.
    func deactivate(_ exercise: Exercise) {
        guard exercise == self.exercise else { return }
        isActive = false
        session.cancel()
        advanceTask?.cancel()
    }

    /// Another piece, or the next groove in the list.
    func next() {
        if exercise == .pads { return nextPiece() }
        let index = Groove.all.firstIndex { $0.id == own.groove } ?? 0
        settings.value.drums.groove = Groove.all[(index + 1) % Groove.all.count].id
    }

    func resetSession() {
        if exercise == .pads {
            quiz.reset()
            comebacks = Comebacks()
            return nextPiece()
        }
        playedCount = 0
        cleanCount = 0
        session.cancel()
        result = nil
    }

    func settingsChanged() {
        guard isActive else { return }
        session.setClickVolume(settings.value.metronome.volume)
        let wanted = GrooveTake(own.chosenGroove, loops: own.loops)
        if take != wanted {
            session.cancel()
            take = wanted
            result = nil
        }
        if session.isRunning, exercise == .pads || session.metronome.settings.bpm != own.bpm { session.cancel() }
        if exercise == .pads {
            if !quizAllows(quiz.currentItem) { nextPiece() }
        } else {
            advanceTask?.cancel()
        }
    }

    // MARK: Pads

    private func quizAllows(_ item: DrumPieceItem?) -> Bool { item.map(own.candidates().contains) ?? false }

    private func nextPiece() {
        advanceTask?.cancel()
        search = nil
        var rng = SystemRandomNumberGenerator()
        let own = own
        guard let item = comebacks.next(after: quiz.currentItem, where: own.candidates().contains)
            ?? WeightedSelector().select(from: own.candidates(), stats: stats.book, excluding: quiz.currentItem, using: &rng)
        else { return quiz.clear() }
        quiz.present(item)
    }

    /// The time away doesn't count as thinking time.
    private func presentAgain() {
        guard isActive, exercise == .pads, search?.isFound != false else { return }
        if case .awaiting(let item, _) = quiz.phase { quiz.present(item) } else if lastAttempt != nil { nextPiece() }
    }

    private func answer(_ event: NoteEvent) {
        if search != nil {
            // The miss is recorded already: from here on it's only about finding the pad.
            guard search?.handle(event, acceptAnyOctave: false) == true, let search else { return }
            AccessibilityNotification.Announcement(hint ?? "Found it, \(search.item.piece.title)").post()
            if search.isFound { advance() }
            return
        }
        guard let attempt = quiz.handle(event, acceptAnyOctave: false) else { return }
        stats.record(attempt)
        comebacks.record(attempt.item, isCorrect: attempt.isCorrect)
        if !attempt.isCorrect { search = AnswerSearch(after: attempt) }
        AccessibilityNotification.Announcement(hint ?? "Correct, \(attempt.item.piece.title)").post()
        if attempt.isCorrect { advance() }
    }

    /// Where to look after a miss, from the pad that was hit.
    var hint: String? {
        guard exercise == .pads, let search, !search.isFound, let hit = search.lastTry.last.flatMap({ DrumPiece(generalMIDI: $0) }) else { return nil }
        return own.layout.hint(for: search.item.piece, hit: hit, isShown: search.showsKey)
    }

    private func advance() {
        let delay = settings.value.delayAfterCorrect
        advanceTask?.cancel()
        advanceTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            if !Task.isCancelled { self?.nextPiece() }
        }
    }

    // MARK: Hits

    private func handle(_ event: NoteEvent) {
        guard isActive else { return }
        if let pad = setupPad { return setUp(pad, with: event) }
        guard event.isNoteOn else { return }
        guard let piece = own.layout.piece(for: Int(event.midiNote)) else {
            unknownNote = Int(event.midiNote)
            return
        }
        unknownNote = nil
        let hit = NoteEvent(kind: .on, midiNote: UInt8(piece.note), velocity: event.velocity, timestamp: event.timestamp, source: event.source)
        if exercise == .pads { return answer(hit) }
        // Any pad starts, so hands can stay where they are.
        if session.handle(hit) { start() }
    }

    /// The controller tells us its note; on to the next pad. The Mac's keys and the mouse follow the layout, so they have nothing to tell.
    private func setUp(_ pad: Int, with event: NoteEvent) {
        guard event.isNoteOn, event.source.isMIDI || event.source == .debug else { return }
        settings.value.drums.layout.setNote(Int(event.midiNote), ofPad: pad)
        setupPad = min(pad + 1, PadLayout.padCount - 1)
        unknownNote = nil
    }

    // MARK: Grooves

    func startOrStop() { session.isRunning ? session.cancel() : start() }

    private func start() {
        guard isActive, exercise == .grooves, let request else { return }
        result = nil
        session.start(request)
    }

    func listenOrStop() {
        if session.isRunning { return session.cancel() }
        guard let take, let request else { return }
        result = nil
        var moment = 0
        session.listen(request) { [sound] _ in
            take.pieces(atMoment: moment).forEach { sound.playDrum($0) }
            moment += 1
        }
    }

    private var request: KeySession.Take? {
        guard let take else { return nil }
        let tolerance = settings.value.rhythm.strictness.tolerance, calibration = settings.value.calibration
        return KeySession.Take(plan: take.plan, bpm: own.bpm, clickVolume: settings.value.metronome.volume, makeRun: {
            KeyRun(moments: take.moments, beatCount: take.plan.beatCount, anyOctave: false, grid: $0, tolerance: tolerance,
                   calibration: calibration)
        }, endsWithLastNote: true)
    }

    private func finished(_ run: KeyRun) {
        // Nobody played: don't count it.
        guard isActive, let take, !run.played.isEmpty else { return session.cancel() }
        let outcome = TempoResult(run)
        playedCount += 1
        if outcome.isClean { cleanCount += 1 }
        stats.record(run, of: take)
        var next: Int?
        if outcome.isClean, own.speedsUp {
            let before = own.bpm
            settings.value.drums.bpm += DrumSettings.speedStep
            if own.bpm != before { next = own.bpm }
        }
        let summary = outcome.isClean ? "Every hit right, and on the beat" : outcome.summary(keyName: "pad")
        result = GrooveResult(summary: summary, tendency: take.tendency(run), isClean: outcome.isClean, nextBPM: next)
        AccessibilityNotification.Announcement(summary).post()
    }

    /// Marks for the grid: this run's, or the last one's.
    var marks: [Groove.Cell: TempoResult.Mark] {
        guard let take, let run = session.run else { return [:] }
        return take.marks(run)
    }

    /// The step sounding now, while it runs.
    func playhead(at time: ContinuousClock.Instant) -> Int? {
        guard session.isRunning, let take, let grid = session.metronome.grid else { return nil }
        let beat = grid.beat(at: time) - (session.phase == .listening ? 0 : Double(take.plan.countInBeats))
        guard beat >= 0, beat < Double(take.plan.beatCount) else { return nil }
        return Int(beat * Double(Groove.stepsPerBeat)) % take.groove.stepCount
    }
}

/// While this is on screen the Mac's keys are pads, and hits sound the drum kit.
private struct PlaysPads: ViewModifier {
    let layout: PadLayout?
    @State private var owner = UUID()
    @Environment(SoundController.self) private var sound

    func body(content: Content) -> some View {
        content
            .onChange(of: layout, initial: true) { sound.usePads(layout, owner: owner) }
            .onAppear { sound.usePads(layout, owner: owner) }
            .onDisappear { sound.usePads(nil, owner: owner) }
    }
}

extension View {
    /// Nil leaves the piano as it is.
    func playsPads(_ layout: PadLayout?) -> some View { modifier(PlaysPads(layout: layout)) }
}
