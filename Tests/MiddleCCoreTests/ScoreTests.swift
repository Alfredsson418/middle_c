import Foundation
import Testing
@testable import MiddleCCore

@Suite struct ScoreTests {
    private func melody(_ bars: [[RhythmFigure]], _ names: String, beats: Int = 4, clef: Clef = .treble) -> Score {
        Score(clef: clef, key: .none, pitches: names.split(separator: " ").map { SpelledPitch(String($0))! },
              rhythm: RhythmPattern(beatsPerBar: beats, bars: bars)!)
    }

    @Test func eventsFollowTheRhythm() {
        let score = melody([[.quarter, .offbeatEighth, .half], [.whole]], "E4 F4 G4 C4")
        #expect(score.events.map(\.start) == [0, 12, 18, 24, 48])
        #expect(score.events.map(\.isRest) == [false, true, false, false, false])
        #expect(score.events.map(score.bar(of:)) == [0, 0, 0, 0, 1])
        #expect(score.barCount == 2)
    }

    @Test func beamsJoinNotesOfOneBeat() {
        let score = melody([[.eighths, .eighths, .offbeatEighth, .dottedEighthSixteenth]], "E4 F4 G4 F4 E4 D4 C4")
        #expect(score.beamGroups.map(\.events) == [[0, 1], [2, 3], [6, 7]])
        #expect(score.beamGroups[2].beams.count == 2)
        // As in the figure's own drawing.
        #expect(score.beamGroups[2].beams == RhythmFigure.dottedEighthSixteenth.beams)
    }

    @Test func offBeatNotesAreNotBeamedAcrossTheBeat() {
        let score = melody([[.eighthQuarterEighth, .dottedQuarterEighth]], "E4 F4 G4 F4 E4")
        #expect(score.beamGroups.isEmpty)
    }

    @Test func aBeamedPairSharesItsStemDirection() {
        // C4 is further below the middle line than C5 is above.
        let score = melody([[.eighths, .quarter, .half]], "C5 C4 C5 C4")
        #expect(score.stems() == [.up, .up, .down, .up])
    }

    @Test(arguments: SightReadingSettings.rhythmChoices) func phrasesGetARhythm(level: RhythmLevel) throws {
        var rng = SeededRandomNumberGenerator(seed: 7)
        var steady = 0, meters: Set<Int> = []
        for length in PhraseLength.allCases {
            var settings = PracticeSettings()
            settings.sightReading.rhythm = level
            settings.sightReading.length = length
            for _ in 0..<100 {
                let phrase = try #require(settings.nextPhrase(stats: StatsBook(), excluding: nil, using: &rng))
                let rhythm = try #require(phrase.rhythm)
                #expect(rhythm.onsets.count == phrase.pitches.count)
                #expect(settings.allows(phrase))
                #expect(phrase.score?.events.filter { !$0.isRest }.map(\.notes[0].pitch) == phrase.pitches)
                if rhythm == .steady(noteCount: phrase.pitches.count) { steady += 1 }
                meters.insert(rhythm.beatsPerBar)
            }
        }
        #expect(steady < 15, "\(steady) of 300 without a rhythm of their own")
        #expect(meters == [3, 4])
    }

    @Test func rhythmSettingDecidesWhichPhrasesFit() throws {
        var rng = SeededRandomNumberGenerator(seed: 8)
        var settings = PracticeSettings()
        let plain = try #require(settings.nextPhrase(stats: StatsBook(), excluding: nil, using: &rng))
        #expect(plain.rhythm == nil && plain.score == nil)
        settings.sightReading.rhythm = .eighths
        #expect(!settings.allows(plain))
        let copy = try JSONDecoder().decode(PracticeSettings.self, from: JSONEncoder().encode(settings))
        #expect(copy == settings)
        let tooHard = try JSONDecoder().decode(SightReadingSettings.self, from: Data(#"{"rhythm": "sixteenths"}"#.utf8))
        #expect(tooHard.rhythm == nil)
    }

    @Test func exportedWithValuesTiesAndBothStaves() {
        let score = Score(clefs: [.treble, .bass], key: .none, beatsPerBar: 2, barCount: 2, events: [
            .init(staff: 0, start: 0, symbol: .init(.half), notes: [.init(.middleC, isTiedToNext: true), .init(SpelledPitch("F#4")!, sign: .sharp)]),
            .init(staff: 0, start: 24, symbol: .init(.half), notes: [.init(.middleC)]),
            .init(staff: 1, start: 0, symbol: .init(.whole, rest: true), notes: [], isBarRest: true),
            .init(staff: 1, start: 24, symbol: .init(.quarter, dotted: true), notes: [.init(SpelledPitch("C3")!)]),
            .init(staff: 1, start: 42, symbol: .init(.eighth), notes: [.init(SpelledPitch("D3")!)]),
        ])
        let xml = MusicXML.document(for: score, title: "Test")
        func count(_ text: String) -> Int { xml.components(separatedBy: text).count - 1 }
        #expect(count("<note>") == 6)
        #expect(count("<chord/>") == 1)
        #expect(count("<tie type=\"start\"/>") == 1 && count("<tie type=\"stop\"/>") == 1)
        #expect(count("<backup>") == 2)
        #expect(count("<rest measure=\"yes\"/>") == 1 && count("<duration>24</duration>") == 6)
        #expect(count("<accidental>sharp</accidental>") == 1)
    }
}
