import Foundation
import MiddleCCore
import Observation
import SwiftUI

/// Follows the learning paths: what's done, what's next, and practice with a stage's own setup.
///
/// That practice runs on the modes' ordinary screens and records to the same statistics, but over a second set of
/// controllers with settings of their own, so nothing the player has chosen changes.
@MainActor
@Observable
final class PathController {
    private(set) var progress: PathProgress
    /// The lesson or practice that's open, on top of the overview.
    var route: [PathStep] = []

    /// The settings a path's practice runs on. Never saved.
    let practiceSettings: SettingsStore
    fileprivate let quiz: QuizController
    fileprivate let geography: GeographyController
    fileprivate let playBack: PlayBackController
    fileprivate let intervals: IntervalController
    fileprivate let scales: ScaleController
    fileprivate let scaleRuns: ScaleRunController
    fileprivate let tunes: TuneController
    fileprivate let backings: BackingController
    fileprivate let dynamics: DynamicsController
    fileprivate let connection: ConnectionController
    fileprivate let ornaments: OrnamentController
    fileprivate let crossRhythm: CrossRhythmController
    fileprivate let chords: ChordController
    fileprivate let keySignatures: KeySignatureController
    fileprivate let sightReading: SightReadingController
    fileprivate let rhythm: RhythmController
    fileprivate let drums: DrumController

    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let stats: StatsController
    @ObservationIgnored private let defaults = UserDefaults.standard
    /// Debug runs answer by themselves, so they keep their own.
    private static let key = LaunchOptions.isDebug ? "pathProgress.debug" : "pathProgress"

    init(settings: SettingsStore, stats: StatsController, sound: SoundController, band: Band, input: InputHub) {
        self.settings = settings
        self.stats = stats
        progress = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(PathProgress.self, from: $0) } ?? PathProgress()
        let own = SettingsStore(unsaved: settings.value)
        practiceSettings = own
        quiz = QuizController(settings: own, stats: stats, sound: sound, input: input)
        geography = .geography(settings: own, stats: stats, sound: sound, input: input)
        playBack = .playBack(settings: own, stats: stats, sound: sound, input: input)
        intervals = .intervals(settings: own, stats: stats, sound: sound, input: input)
        scales = .scales(settings: own, stats: stats, sound: sound, input: input)
        scaleRuns = .scaleRuns(settings: own, stats: stats, input: input)
        tunes = TuneController(settings: own, stats: stats, band: band, input: input)
        backings = BackingController(settings: own, stats: stats, band: band, input: input)
        dynamics = DynamicsController(settings: own, stats: stats, input: input)
        connection = ConnectionController(settings: own, stats: stats, sound: sound, input: input)
        ornaments = OrnamentController(settings: own, stats: stats, sound: sound, input: input)
        crossRhythm = CrossRhythmController(settings: own, stats: stats, sound: sound, input: input)
        chords = .chords(settings: own, stats: stats, sound: sound, input: input)
        keySignatures = .keySignatures(settings: own, stats: stats, sound: sound, input: input)
        sightReading = .sightReading(settings: own, stats: stats, sound: sound, input: input)
        rhythm = RhythmController(settings: own, stats: stats, input: input)
        drums = DrumController(settings: own, stats: stats, sound: sound, input: input)
    }

    /// The path the page shows and "Next" follows.
    var chosen: LearningPath { LearningPath.all.first { $0.id == progress.chosen } ?? .firstSteps }

    func choose(_ learningPath: LearningPath) {
        change {
            $0.chosen = learningPath.id
            $0.isStarted = true
        }
    }

    func percent(of learningPath: LearningPath, lessons: Set<String>) -> Int {
        progress.percent(of: learningPath, lessons: lessons, book: stats.book)
    }

    func goal(of stage: PathStage) -> PathGoal { stage.practice.progress(in: stats.book) }

    /// Takes in what the statistics show, from practice anywhere in the app.
    func update() {
        change { $0.update(LearningPath.all.flatMap(\.stages), book: stats.book) }
    }

    func setKnown(_ isKnown: Bool, _ stage: PathStage) {
        change {
            $0.setKnown(isKnown, stage)
            $0.isStarted = true
        }
    }

    /// Opens a lesson or practice from the overview.
    func open(_ step: PathStep) {
        change { $0.isStarted = true }
        route = [step]
    }

    private func change(_ body: (inout PathProgress) -> Void) {
        var changed = progress
        body(&changed)
        guard changed != progress else { return }
        progress = changed
        if let data = try? JSONEncoder().encode(changed) { defaults.set(data, forKey: Self.key) }
    }

    /// Before a stage's practice appears, or when the player's own settings change meanwhile.
    func setUp(_ practice: PathPractice) {
        practiceSettings.value = practice.settings(from: settings.value)
    }

    /// The tempo, click volume and sound delay are the player's own, so changing them here changes them everywhere.
    func keepPersonalSettings() {
        let changed = practiceSettings.value
        var own = settings.value
        own.rhythm.bpm = changed.rhythm.bpm
        own.rhythm.calibrations = changed.rhythm.calibrations
        own.metronome.volume = changed.metronome.volume
        own.firstTunes.bpm = changed.firstTunes.bpm
        own.firstTunes.bandVolume = changed.firstTunes.bandVolume
        own.firstTunes.tempoFollows = changed.firstTunes.tempoFollows
        own.backing.bpm = changed.backing.bpm
        own.backing.bandVolume = changed.backing.bandVolume
        own.backing.tempoFollows = changed.backing.tempoFollows
        own.crossRhythm.bpm = changed.crossRhythm.bpm
        own.dynamics.touch = changed.dynamics.touch
        if own != settings.value { settings.value = own }
    }
}

/// True where a path decides what's asked, so practice screens leave out the controls that would change it. (Written
/// out by hand, as Command Line Tools have no `@Entry`.)
private struct FixedSetupKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var hasFixedSetup: Bool {
        get { self[FixedSetupKey.self] }
        set { self[FixedSetupKey.self] = newValue }
    }
}

extension View {
    /// Runs the modes' screens inside on the path's settings and controllers instead of the player's.
    func practising(on path: PathController) -> some View {
        environment(\.hasFixedSetup, true)
            .environment(path.practiceSettings)
            .environment(path.quiz)
            .environment(path.geography)
            .environment(path.playBack)
            .environment(path.intervals)
            .environment(path.scales)
            .environment(path.scaleRuns)
            .environment(path.tunes)
            .environment(path.backings)
            .environment(path.dynamics)
            .environment(path.connection)
            .environment(path.ornaments)
            .environment(path.crossRhythm)
            .environment(path.chords)
            .environment(path.keySignatures)
            .environment(path.sightReading)
            .environment(path.rhythm)
            .environment(path.drums)
    }
}
