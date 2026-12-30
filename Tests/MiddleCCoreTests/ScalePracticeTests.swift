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

    @Test func everyRunFitsItsStaffAndRises() {
        for type in [ScaleType.major, .naturalMinor, .harmonicMinor, .melodicMinor] {
            for tonic in Scale.tonics(for: type) {
                for (figure, hands) in RunFigure.allCases.filter({ !$0.isForOneHand }).flatMap({ figure in RunHands.allCases.map { (figure, $0) } }) {
                    for octaves in 1...2 {
                        let item = ScaleRunItem(scale: Scale(tonic: tonic, type: type), figure: figure, hands: hands, octaves: octaves)
                        let written = item.written
                        #expect(written.allSatisfy { (-7...16).contains(item.clef.staffPosition(of: $0)) }, "\(item.statsKey) \(octaves)")
                        if figure != .brokenChords { #expect(zip(written, written.dropFirst()).allSatisfy { $0.midiNumber < $1.midiNumber }) }
                        #expect(item.fingers?.count == written.count)
                        guard let below = item.writtenBelow else { continue }
                        #expect(below.allSatisfy { (-7...15).contains(Clef.bass.staffPosition(of: $0)) }, "\(item.statsKey) \(octaves)")
                        #expect(zip(written, below).allSatisfy { $0.midiNumber - $1.midiNumber == 12 * item.octavesApart })
                        #expect(item.octavesApart > 0 && item.fingersBelow?.count == below.count)
                    }
                }
            }
        }
    }

    @Test("Thirds, octaves and repeated notes fit the staff, in one hand, and are measured")
    func oneHandFigures() throws {
        for type in [ScaleType.major, .naturalMinor, .harmonicMinor, .melodicMinor] {
            for tonic in Scale.tonics(for: type) {
                for (figure, hands) in RunFigure.allCases.filter(\.isForOneHand).flatMap({ figure in RunHands.allCases.map { (figure, $0) } }) {
                    let item = ScaleRunItem(scale: Scale(tonic: tonic, type: type), figure: figure, hands: hands, octaves: 2)
                    #expect(item.hands != .both && item.octaves == 1 && item.written.count == 8)
                    let all = item.written + (item.writtenAbove ?? [])
                    #expect(all.allSatisfy { (-7...17).contains(item.clef.staffPosition(of: $0)) }, "\(item.statsKey)")
                    let black: Set = [1, 3, 6, 8, 10]
                    if let above = item.writtenAbove {
                        let apart = zip(item.written, above).map { $1.midiNumber - $0.midiNumber }
                        #expect(apart.allSatisfy { figure == .octaves ? $0 == 12 : (3...4).contains($0) }, "\(item.statsKey)")
                        #expect(item.fingers?.count == item.fingersAbove?.count)
                        // No thumb on a black key in thirds.
                        for (pitches, fingers) in [(item.written, item.fingers), (above, item.fingersAbove)] where figure == .thirds {
                            #expect(zip(pitches, fingers ?? []).allSatisfy { $1 != 1 || !black.contains($0.midiNumber % 12) }, "\(item.statsKey)")
                        }
                    }
                }
            }
        }
        let thirds = ScaleRunItem(scale: scale("C"), figure: .thirds, goesDown: false)
        #expect(thirds.name == "C major in thirds" && thirds.statsKey == "scalePractice:C-major-thirds")
        #expect(thirds.fingers == [1, 2, 3, 1, 2, 1, 2, 3] && thirds.fingersAbove == [3, 4, 5, 3, 4, 3, 4, 5])
        #expect(thirds.expectation(acceptAnyOctave: true) == .groups([[60, 64], [62, 65], [64, 67], [65, 69], [67, 71], [69, 72], [71, 74], [72, 76]]))
        let onsets = (0..<8).flatMap { step in [0.0, 0.01].map { ContinuousClock.now + .seconds(Double(step) * 0.5 + $0) } }.sorted()
        #expect(thirds.evenness(onsets) != nil)
        #expect(abs(try #require(thirds.handGap(onsets)).seconds - 0.01) < 0.001)

        let repeated = ScaleRunItem(scale: scale("C"), figure: .repeated)
        #expect(repeated.pitches.map(\.midiNumber).prefix(7) == [60, 60, 60, 62, 62, 62, 64] && repeated.pitches.count == 24)
        var judge = AnswerJudge(repeated.expectation(acceptAnyOctave: true))
        for key in repeated.pitches.map(\.midiNumber).dropLast() { #expect(judge.handle(noteOn: key) == .step(note: key, correct: true)) }
        #expect(judge.handle(noteOn: 72) == .finished(correct: true))
    }

    @Test("Figures for one hand are asked of one hand, and only of major and minor scales")
    func oneHandCandidates() {
        var settings = ScalePracticeSettings()
        settings.figures = [.thirds]
        settings.hands = [.both]
        settings.types = [.major, .blues]
        #expect(Set(settings.candidates().map(\.hands)) == [.right, .left])
        #expect(settings.candidates().allSatisfy { $0.scale.type == .major })
        settings.hands = [.both, .left]
        #expect(Set(settings.candidates().map(\.hands)) == [.left])
    }

    @Test func arpeggiosAndBrokenChords() {
        let arpeggio = ScaleRunItem(scale: scale("A", .naturalMinor), figure: .arpeggio, goesDown: false)
        #expect(arpeggio.pitches.map(\.description) == ["A4", "C5", "E5", "A5"])
        #expect(arpeggio.name == "A minor arpeggio" && arpeggio.statsKey == "scalePractice:A-naturalMinor-arpeggio")
        let broken = ScaleRunItem(scale: scale("C"), figure: .brokenChords, hands: .left, goesDown: false)
        #expect(broken.pitches.map(\.pitchClassName).joined() == "CEGEGCGCECEG")
        #expect(broken.clef == .bass && broken.statsKey == "scalePractice:C-major-broken-left")
        #expect(broken.fingers == [5, 3, 1, 5, 3, 1, 5, 2, 1, 5, 3, 1])
    }

    // MARK: Fingers

    /// What makes a fingering playable, whatever the key.
    @Test func fingersArePlayable() throws {
        let black: Set = [1, 3, 6, 8, 10]
        for type in [ScaleType.major, .naturalMinor, .harmonicMinor, .melodicMinor] {
            for tonic in Scale.tonics(for: type) {
                for (figure, isLeft) in [(RunFigure.scale, false), (.scale, true), (.arpeggio, false), (.arpeggio, true)] {
                    let item = ScaleRunItem(scale: Scale(tonic: tonic, type: type), figure: figure, hands: isLeft ? .left : .right, octaves: 2)
                    let fingers = try #require(item.fingers), keys = item.written.map(\.midiNumber)
                    let isAllBlack = keys.allSatisfy { black.contains($0 % 12) }
                    for (index, finger) in fingers.enumerated() {
                        #expect((1...5).contains(finger))
                        if finger == 1 || finger == 5 { #expect(isAllBlack || !black.contains(keys[index] % 12), "\(item.statsKey), note \(index + 1)") }
                        guard index > 0 else { continue }
                        // Towards the little finger, or a crossing: the thumb is on one side of it.
                        let (from, to) = isLeft ? (finger, fingers[index - 1]) : (fingers[index - 1], finger)
                        #expect(from < to || to == 1, "\(item.statsKey), note \(index + 1)")
                        // No finger skipped in a scale, except by the last note.
                        if figure == .scale, from < to { #expect(to == from + 1, "\(item.statsKey), note \(index + 1)") }
                        if figure == .scale, to == 1 { #expect(from >= 2, "\(item.statsKey), note \(index + 1)") }
                    }
                    // The same key has the same finger in every octave, but for the ends.
                    let count = (keys.count - 1) / 2
                    #expect((1..<count).allSatisfy { fingers[$0] == fingers[$0 + count] })
                }
            }
        }
        #expect(ScaleRunItem(scale: scale("C", .blues)).fingers == nil)
    }

    @Test(arguments: [("C", false, [1, 2, 3, 1, 2, 3, 4, 5]), ("F", false, [1, 2, 3, 4, 1, 2, 3, 4]), ("Bb", false, [2, 1, 2, 3, 1, 2, 3, 4]),
                      ("Eb", false, [3, 1, 2, 3, 4, 1, 2, 3]), ("Db", false, [2, 3, 1, 2, 3, 4, 1, 2]), ("F#", false, [2, 3, 4, 1, 2, 3, 1, 2]),
                      ("C", true, [5, 4, 3, 2, 1, 3, 2, 1]), ("B", true, [4, 3, 2, 1, 4, 3, 2, 1]), ("Ab", true, [3, 2, 1, 4, 3, 2, 1, 3]),
                      ("F#", true, [4, 3, 2, 1, 3, 2, 1, 4])])
    func usualFingers(tonic: String, isLeft: Bool, fingers: [Int]) {
        #expect(RunFingering.fingers(.scale, scale(tonic), isLeft: isLeft, octaves: 1) == fingers)
    }

    // MARK: Judging

    @Test func bothHands() throws {
        let item = ScaleRunItem(scale: scale("C"), hands: .both, goesDown: false)
        #expect(item.octavesApart == 1 && item.statsKey == "scalePractice:C-major-both")
        var quiz = Quiz<ScaleRunItem>()
        let start = ContinuousClock.now
        quiz.present(item, at: start)
        var attempt: Quiz<ScaleRunItem>.Attempt?
        for index in item.written.indices {
            // The left hand is 20 ms behind.
            for (pitch, late) in [(item.written[index], 0.0), (item.writtenBelow![index], 0.02)] {
                attempt = quiz.handle(NoteEvent(kind: .on, midiNote: pitch.midiNote!, velocity: 80, timestamp: start + .seconds(1 + 0.25 * Double(index) + late),
                                                source: .debug), acceptAnyOctave: true)
            }
        }
        let onsets = try #require(attempt).onsets
        #expect(attempt?.isCorrect == true && item.evenness(onsets)?.rating == .veryEven)
        #expect(abs(try #require(item.handGap(onsets)).seconds - 0.02) < 0.0001)
        #expect(try #require(item.statsTime(responseTime: .zero, onsets: onsets)).seconds < 0.001)
        #expect(ScaleRunItem(scale: scale("C")).handGap(onsets) == nil)
    }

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

    @Test func whatIsAsked() {
        var settings = ScalePracticeSettings()
        #expect(settings.candidates().map(\.statsKey) == ["scalePractice:C-major", "scalePractice:G-major", "scalePractice:F-major"])
        settings.figures = [.arpeggio]
        settings.hands = [.left, .right]
        settings.types = [.harmonicMinor, .dorian]
        // One arpeggio per key, however many of its scales are chosen.
        #expect(settings.candidates().count == 6 && settings.candidates().allSatisfy { $0.scale.type == .naturalMinor })
        settings.types = [.blues]
        #expect(!settings.candidates().isEmpty && settings.candidates().allSatisfy { $0.figure == .scale })
        #expect(Set(ScaleRunItem.statsKey(scale("C"), figure: .arpeggio, hands: .both).split(separator: ":")).count == 2)
    }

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
        settings.scalePractice.figures = [.arpeggio, .scale]
        settings.scalePractice.hands = [.both]
        settings.scalePractice.showsFingers = false
        settings.scalePractice.drone = .tonicAndFifth
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: JSONEncoder().encode(settings)) == settings)
        let odd = #"{"scalePractice":{"types":["spaceScale"],"octaves":9,"drone":"kazoo","figures":["loop"],"hands":[],"droneVolume":4}}"#
        let read = try JSONDecoder().decode(PracticeSettings.self, from: Data(odd.utf8)).scalePractice
        #expect(read.types == [.major] && read.figures == [.scale] && read.hands == [.right] && read.showsFingers && read.octaves == 2 && read.drone == .tonic && read.droneVolume == 1)
        #expect(!read.candidates().isEmpty)
    }
}
