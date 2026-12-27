import Foundation
import Testing
@testable import MiddleCCore

@Suite struct HandsTests {
    private func settings(_ hands: PhraseHands, _ length: PhraseLength = .mixed, _ rhythm: RhythmLevel? = nil) -> PracticeSettings {
        var settings = PracticeSettings()
        settings.sightReading.hands = hands
        settings.sightReading.length = length
        settings.sightReading.rhythm = rhythm
        settings.keySignatures.maxAccidentals = 7
        return settings
    }

    private func phrases(_ settings: PracticeSettings, count: Int, seed: UInt64 = 3) throws -> [PhraseItem] {
        var rng = SeededRandomNumberGenerator(seed: seed)
        return try (0..<count).map { _ in try #require(settings.nextPhrase(stats: StatsBook(), excluding: nil, using: &rng)) }
    }

    /// Both staves have something written at every moment, without gaps or overlaps.
    private func checkBars(_ score: Score) {
        for staff in 0..<2 {
            var next = 0
            for event in score.events where event.staff == staff {
                #expect(event.start == next)
                next = event.start + score.length(of: event)
            }
            #expect(next == score.barCount * score.ticksPerBar)
        }
    }

    @Test(arguments: [RhythmLevel?.none, .eighths, .offbeats]) func takingTurns(rhythm: RhythmLevel?) throws {
        for length in PhraseLength.allCases {
            let settings = settings(.turns, length, rhythm)
            for phrase in try phrases(settings, count: 40) {
                let score = try #require(phrase.score)
                checkBars(score)
                #expect(settings.allows(phrase))
                #expect(phrase.moments.allSatisfy { $0.count == 1 })
                let bars = (0..<4).map { bar in Set(score.events.filter { !$0.isRest && score.bar(of: $0) == bar }.map(\.staff)) }
                #expect(bars == [[0], [1], [0], [1]] || bars == [[1], [0], [1], [0]])
            }
        }
    }

    @Test(arguments: [RhythmLevel?.none, .eighths, .offbeats]) func together(rhythm: RhythmLevel?) throws {
        var melodyHands: Set<Int> = []
        for length in PhraseLength.allCases {
            let settings = settings(.together, length, rhythm)
            for phrase in try phrases(settings, count: 60) {
                let score = try #require(phrase.score)
                checkBars(score)
                #expect(settings.allows(phrase))
                #expect(phrase.moments[0].count == 2, "both hands start together")
                let counts = [0, 1].map { staff in phrase.staves.count { $0 == staff } }
                melodyHands.insert(counts[0] > counts[1] ? 0 : 1)
                // Everything is in the key, and the lower hand ends on the tonic.
                #expect(phrase.pitches.allSatisfy { phrase.key.sign(for: $0) == nil })
                #expect(score.events.last { $0.staff == 1 && !$0.isRest }?.notes[0].pitch.letter == phrase.key.majorTonic.letter)
            }
        }
        #expect(melodyHands == [0, 1])
    }

    @Test func aWrongKeyBelongsToTheNearestHand() throws {
        let score = Score(clefs: [.treble, .bass], key: .none, beatsPerBar: 2, barCount: 1, events: [
            .init(staff: 0, start: 0, symbol: .init(.quarter), notes: [.init(SpelledPitch("E4")!)]),
            .init(staff: 0, start: 12, symbol: .init(.quarter), notes: [.init(SpelledPitch("C4")!)]),
            .init(staff: 1, start: 0, symbol: .init(.half), notes: [.init(SpelledPitch("C3")!)]),
        ])
        let phrase = PhraseItem(score: score, hands: .together, figures: [])
        #expect(phrase.pitches.map(\.midiNumber) == [64, 48, 60])
        #expect(phrase.moments == [[0, 1], [2]])
        #expect(phrase.statsKey == "sightReading:together-C")
        #expect(phrase.marks(played: [50, 64]) == [.right, .missed, nil])
        #expect(phrase.nextIndex(played: [50, 64]) == 1)
        #expect(phrase.marks(played: [50, 64, 48, 60]) == [.right, .missed, .right])
        #expect(phrase.hand(ofNotes: [1]) == "in the left hand")
        #expect(phrase.hand(ofNotes: [0, 1]) == nil)
        #expect(phrase.timedMoments == [.init(beat: 0, notes: [64, 48]), .init(beat: 1, notes: [60])])

        var judge = AnswerJudge(phrase.expectation(acceptAnyOctave: false))
        #expect(judge.handle(noteOn: 48) == .step(note: 48, correct: true))
        #expect(judge.handle(noteOn: 48) == .pending)
        #expect(judge.handle(noteOn: 60) == .step(note: 60, correct: false))
        #expect(judge.handle(noteOn: 64) == .step(note: 64, correct: true))
        #expect(judge.handle(noteOn: 60) == .finished(correct: false))
    }

    @Test func theCursorAndTheJudgeAgree() throws {
        var rng = SeededRandomNumberGenerator(seed: 5)
        for phrase in try phrases(settings(.together, .short), count: 30) {
            var judge = AnswerJudge(phrase.expectation(acceptAnyOctave: false))
            var keys = Array(Set(phrase.pitches.map(\.midiNumber)))
            keys.append(61)
            while !judge.isFinished {
                _ = judge.handle(noteOn: keys.randomElement(using: &rng)!)
                let moments = phrase.moments
                let next = phrase.nextIndex(played: judge.played)
                #expect(next == nil ? judge.isFinished : moments[judge.progress].contains(next!))
            }
            #expect(phrase.marks(played: judge.played).contains(.missed) == (judge.mistakes > 0))
        }
    }

    @Test func handsSettingRoundTripsAndDecidesWhatFits() throws {
        let one = settings(.one), turns = settings(.turns), together = settings(.together)
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: JSONEncoder().encode(turns)) == turns)
        let phrase = try #require(phrases(turns, count: 1).first)
        #expect(turns.allows(phrase) && !one.allows(phrase) && !together.allows(phrase))
        #expect(!settings(.turns, .mixed, .eighths).sightReading.clefs.isEmpty)
    }
}
