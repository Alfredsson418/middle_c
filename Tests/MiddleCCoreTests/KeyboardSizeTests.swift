import Foundation
import Testing
@testable import MiddleCCore

@Suite struct KeyboardSizeTests {
    private func score(right: String, left: String, lower: String? = nil) throws -> Score {
        try IncludedSong("test", "", "", .easy, bpm: 90, right: right, left: left, leftLower: lower).song().score
    }

    private func names(_ score: Score, staff: Int) -> [String] {
        score.events.filter { $0.staff == staff && !$0.isRest }.map { $0.notes.map(\.pitch.id).joined(separator: "+") }
    }

    @Test(arguments: IncludedSong.all.indices)
    func everySongFits(_ index: Int) throws {
        let score = try IncludedSong.all[index].song().score
        #expect(score.fitted(to: KeyboardSize.keys88.range) == score)
        for size in KeyboardSize.allCases {
            let fitted = score.fitted(to: size.range)
            #expect(fitted.events.allSatisfy { $0.notes.allSatisfy { size.range.contains($0.pitch.midiNumber) } })
            // Nothing is struck at another time, and no beat goes missing.
            #expect(fitted.events.map(\.start) == score.events.map(\.start) && fitted.events.map(\.symbol) == score.events.map(\.symbol))
            #expect(SongPassage(fitted).moments.map(\.tick) == SongPassage(score).moments.map(\.tick), "\(size)")
            for (new, old) in zip(fitted.events, score.events) where !old.isRest {
                #expect(Set(new.notes.map { $0.pitch.midiNumber % 12 }) == Set(old.notes.map { $0.pitch.midiNumber % 12 }))
                #expect(new.notes.last!.pitch.midiNumber - new.notes[0].pitch.midiNumber <= 14)
            }
        }
    }

    @Test func bassNotesMoveAlone() throws {
        let score = try score(right: "C5=|C5=", left: "B1 B2+D3 A1+A2 C3+E|C3=").fitted(to: 36...96)
        #expect(names(score, staff: 1) == ["B2", "B2+D3", "A2", "C3+E3", "C3"])
        #expect(names(score, staff: 0) == ["C5", "C5"])
    }

    @Test func runsMoveAsAWhole() throws {
        let score = try score(right: "C5 D E F|A6 C7 D E|C5 D E F", left: "C3=|C3=|C3=").fitted(to: 36...96)
        #expect(names(score, staff: 0) == ["C5", "D5", "E5", "F5", "A5", "C6", "D6", "E6", "C5", "D5", "E5", "F5"])
    }

    @Test func tiesHoldAndSignsAreWrittenAgain() throws {
        let score = try score(right: "C5=|C5=", left: "F#1=~|F#1- F#1-").fitted(to: 36...96)
        let left = score.events.filter { $0.staff == 1 }
        #expect(left.map { $0.notes[0].pitch.id } == ["F#2", "F#2", "F#2"] && left[0].notes[0].isTiedToNext)
        #expect(left.map { $0.notes[0].sign } == [.sharp, nil, .sharp])
    }

    @Test func settingsKeepIt() throws {
        var settings = SongSettings()
        settings.keyboard = .keys49
        #expect(try JSONDecoder().decode(SongSettings.self, from: JSONEncoder().encode(settings)) == settings)
        #expect(try JSONDecoder().decode(SongSettings.self, from: Data("{}".utf8)).keyboard == .keys88)
    }
}
