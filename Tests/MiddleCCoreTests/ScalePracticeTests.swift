import Foundation
import Testing
@testable import MiddleCCore

@Suite struct ScalePracticeTests {
    private func scale(_ tonic: String, _ type: ScaleType = .major) -> Scale { Scale(tonic: PitchName(tonic)!, type: type) }

    private func onsets(_ seconds: [Double]) -> [ContinuousClock.Instant] {
        let start = ContinuousClock.now
        return seconds.map { start + .seconds($0) }
    }

    // MARK: The notes

    @Test func upAndDown() {
        let item = ScaleRunItem(scale: scale("F"))
        #expect(item.written.map(\.description) == ["F4", "G4", "A4", "B♭4", "C5", "D5", "E5", "F5"])
        #expect(item.writtenIndices == [0, 1, 2, 3, 4, 5, 6, 7, 6, 5, 4, 3, 2, 1, 0])
        #expect(ScaleRunItem(scale: scale("F"), goesDown: false).pitches == item.written)
        #expect(item.statsKey == "scalePractice:F-major")
    }

    @Test func everyScaleRisesAndFitsTheStaff() {
        for type in ScaleType.allCases {
            for tonic in Scale.tonics(for: type) {
                for octaves in 1...2 {
                    let item = ScaleRunItem(scale: Scale(tonic: tonic, type: type), octaves: octaves, goesDown: false)
                    let keys = item.pitches.map(\.midiNumber)
                    #expect(zip(keys, keys.dropFirst()).allSatisfy(<), "\(item.scale.name)")
                    #expect(keys.last! - keys[0] == 12 * octaves)
                    // Three ledger lines at most.
                    #expect(item.written.allSatisfy { (-7...15).contains(Clef.treble.staffPosition(of: $0)) }, "\(item.scale.name)")
                }
            }
        }
    }

    // MARK: Judging

    @Test func aRunStaysInTheOctaveItStartsIn() {
        let item = ScaleRunItem(scale: scale("C"), goesDown: false)
        var low = AnswerJudge(item.expectation(acceptAnyOctave: false))
        for key in [48, 50, 52, 53, 55, 57, 59] { #expect(low.handle(noteOn: key) == .step(note: key, correct: true)) }
        #expect(low.handle(noteOn: 72) == .step(note: 72, correct: false))
        #expect(low.handle(noteOn: 60) == .finished(correct: false))

        var late = AnswerJudge(item.expectation(acceptAnyOctave: false))
        #expect(late.handle(noteOn: 61) == .step(note: 61, correct: false))
        #expect(late.handle(noteOn: 72) == .step(note: 72, correct: true))
        #expect(late.handle(noteOn: 74) == .step(note: 74, correct: true))
    }

    @Test func theQuizKeepsWhenNotesWerePlayed() throws {
        var quiz = Quiz<ScaleRunItem>()
        let start = ContinuousClock.now
        let item = ScaleRunItem(scale: scale("C"), goesDown: false)
        var attempts: [Quiz<ScaleRunItem>.Attempt] = []
        for round in 0..<2 {
            let begins = start + .seconds(10 * round)
            quiz.present(item, at: begins)
            for (index, pitch) in item.pitches.enumerated() {
                let event = NoteEvent(kind: .on, midiNote: pitch.midiNote!, velocity: 80, timestamp: begins + .seconds(1 + index), source: .debug)
                if let attempt = quiz.handle(event, acceptAnyOctave: false) { attempts.append(attempt) }
            }
        }
        #expect(attempts.count == 2)
        #expect(attempts[1].onsets == (0..<8).map { start + .seconds(11 + $0) })

        var book = StatsBook()
        book.record(item, isCorrect: true, responseTime: attempts[1].responseTime, onsets: attempts[1].onsets, at: .now)
        #expect(try #require(book[item]?.averageResponseTime) < 0.001)
        // The minutes practised still come from the real time.
        #expect(book.history.days.values.first?["scalePractice"]?.seconds == 8)
        #expect(ModeStanding(book, mode: "scalePractice").seen == 1)
    }

    // MARK: Evenness

    @Test(arguments: [0.1, 0.5, 1.5]) func steadyIsEvenAtAnySpeed(gap: Double) throws {
        let even = try #require(Evenness(onsets: onsets((0..<15).map { Double($0) * gap })))
        #expect(even.unevenness < 0.001 && even.rating == .veryEven && even.longestWait == nil)
        #expect(abs(even.notesPerSecond - 1 / gap) < 0.001)
        // The same small wobble at any speed is the same unevenness.
        let wobbly = try #require(Evenness(onsets: onsets((0..<15).map { (Double($0) + ($0 % 2 == 0 ? 0.1 : -0.1)) * gap })))
        #expect(abs(wobbly.unevenness - 0.1) < 0.005 && wobbly.rating == .even)
    }

    @Test func aHesitationIsFound() throws {
        // Three notes, a wait for the thumb, five more.
        let times = [0, 0.25, 0.5, 1.0, 1.25, 1.5, 1.75, 2.0]
        let run = try #require(Evenness(onsets: onsets(times)))
        #expect(run.longestWait == 3)
        #expect(run.rating < .even)
        #expect(abs(run.gaps.reduce(0, +) / Double(run.gaps.count) - 1) < 0.0001)
    }

    @Test func tooLittleToMeasure() {
        #expect(Evenness(onsets: onsets([0, 1])) == nil)
        #expect(Evenness(onsets: onsets([0, 1, 1])) == nil)
    }

    @Test func masteryNeedsEvenness() {
        func stats(_ unevenness: Double) -> NoteStats {
            var stats = NoteStats()
            for _ in 0..<20 { stats.record(isCorrect: true, responseTime: .seconds(unevenness), at: .now) }
            return stats
        }
        let measure = Mastery.Measure(mode: "scalePractice")
        #expect(Mastery.tier(for: Mastery.score(stats(0.05), measure: measure)!) == 4)
        #expect(Mastery.tier(for: Mastery.score(stats(0.4), measure: measure)!) == 3)
    }

    // MARK: Improvising

    @Test func improvisingCountsDegrees() {
        var play = ScaleImprovisation(scale: scale("A", .minorPentatonic))
        #expect(play.shareInScale == nil)
        for key in [57, 69, 60, 61] { play.play(key) }
        #expect(play.counts == [2, 1, 0, 0, 0] && play.outsideCount == 1 && play.last == 61)
        #expect(play.shareInScale == 0.75)
    }

    @Test func degreeNames() {
        #expect(scale("C", .blues).degreeNames == ["1", "♭3", "4", "♭5", "5", "♭7"])
        #expect(scale("F", .lydian).degreeNames == ["1", "2", "3", "♯4", "5", "6", "7"])
        #expect(scale("D", .dorian).degreeNames == ["1", "2", "♭3", "4", "5", "6", "♭7"])
    }

    // MARK: Drone and settings

    @Test func theDroneIsLowAndInTheScale() {
        for type in ScaleType.allCases {
            for tonic in Scale.tonics(for: type) {
                let scale = Scale(tonic: tonic, type: type)
                for kind in DroneKind.allCases {
                    let notes = kind.notes(on: tonic)
                    #expect(notes[0] % 12 == tonic.pitchClass && (41...52).contains(notes[0]))
                    #expect(notes.allSatisfy { scale.degree(of: $0) != nil })
                }
            }
        }
    }

    @Test func settingsRoundTripAndTolerateWhatTheyDontKnow() throws {
        var settings = PracticeSettings()
        settings.scalePractice.types = [.blues, .dorian]
        settings.scalePractice.octaves = 2
        settings.scalePractice.drone = .tonicAndFifth
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: JSONEncoder().encode(settings)) == settings)
        let odd = #"{"scalePractice":{"types":["spaceScale"],"octaves":9,"drone":"kazoo","droneVolume":4}}"#
        let read = try JSONDecoder().decode(PracticeSettings.self, from: Data(odd.utf8)).scalePractice
        #expect(read.types == [.major] && read.octaves == 2 && read.drone == .tonic && read.droneVolume == 1)
        #expect(!read.candidates().isEmpty)
    }
}
