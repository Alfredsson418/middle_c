import Foundation
import Testing
@testable import MiddleCCore

@Suite struct IncludedSongTests {
    @Test(arguments: IncludedSong.all.indices)
    func everyoneCanBePlayed(_ index: Int) throws {
        let included = IncludedSong.all[index]
        let song = try included.song()
        #expect(MetronomeSettings.tempoRange.contains(included.bpm))
        #expect(song.score.barCount >= 16)
        // Both hands have something to do, within reach.
        for staff in 0...1 {
            let events = song.score.events.filter { $0.staff == staff && !$0.isRest }
            #expect(!events.isEmpty)
            for event in events {
                let keys = event.notes.map(\.pitch.midiNumber)
                // On a keyboard with 61 keys, and an octave wide; a composer may ask for a ninth.
                #expect(keys.allSatisfy { (36...96).contains($0) } && keys.last! - keys[0] <= (included.level == .hard ? 14 : 12), "\(included.title), bar \(song.score.bar(of: event) + 1)")
            }
        }
        // A tie leads to the same note.
        let byStart = Dictionary(grouping: song.score.events, by: \.start)
        for event in song.score.events {
            for note in event.notes where note.isTiedToNext {
                let end = event.start + song.score.length(of: event)
                #expect(byStart[end, default: []].contains { $0.staff == event.staff && $0.notes.contains { $0.pitch == note.pitch } })
            }
        }
        // A pickup is made up for at the end.
        if song.score.hasPickup {
            let lines = song.score.barLines
            #expect(lines[1] + lines[lines.count - 1] - lines[lines.count - 2] == song.score.ticksPerBar, "\(included.title)")
        }
        #expect(!SongPassage(song.score, hands: .left).moments.isEmpty)
    }

    @Test func namesAreTheirOwn() {
        #expect(Set(IncludedSong.all.map(\.id)).count == IncludedSong.all.count && Set(IncludedSong.all.map(\.title)).count == IncludedSong.all.count)
        for level in IncludedSong.Level.allCases { #expect(IncludedSong.all.contains { $0.level == level }) }
    }

    private func song(right: String, left: String, lower: String? = nil) throws -> Score {
        try IncludedSong("test", "", "", .easy, fifths: -1, 3, 4, bpm: 90, right: right, left: left, leftLower: lower).song().score
    }

    @Test func readsTheNotation() throws {
        let score = try song(right: "C5'. Bb4''|A-~ A|B' B' r C5+E|F4-", left: "r|r|F2+C3-.|F-", lower: "r|r|r|F2-")
        #expect(score.barLines == [0, 12, 48, 84, 108])
        let upper = score.events.filter { $0.staff == 0 }
        #expect(upper.map { $0.notes.map(\.pitch.id).joined(separator: "+") } == ["C5", "Bb4", "A4", "A4", "B4", "B4", "", "C5+E5", "F4"])
        #expect(upper.map(\.symbol.ticks) == [9, 3, 24, 12, 6, 6, 12, 12, 24])
        // B♭ is in the key; a B isn't, once in the bar.
        #expect(upper.map { $0.notes.first?.sign } == [nil, nil, nil, nil, .natural, nil, nil, nil, nil])
        #expect(upper[2].notes[0].isTiedToNext && score.hasPickup)
        #expect(score.events.contains { $0.staff == 1 && $0.voice == 1 && !$0.isRest })
    }

    @Test func readsTripletsAndGaps() throws {
        let score = try IncludedSong("test", "", "", .easy, 2, 4, bpm: 90, right: "C5't D't E't F|G-", rightLower: "s|s E4", left: "r|C3 s").song().score
        let upper = score.events.filter { $0.staff == 0 }
        #expect(upper.map(\.start) == [0, 4, 8, 12, 24, 36] && upper.map(\.voice) == [0, 0, 0, 0, 0, 1])
        #expect(score.tripletGroups.count == 1 && score.events.count == 8)
        #expect(throws: IncludedSong.NotationError.self) { try song(right: "C4-.|s~|G-.", left: "r|r|r") }
    }

    /// In 3/8 a bar is one beat, so the beat alone doesn't tell bars apart.
    @Test(arguments: IncludedSong.all.indices)
    func beamsStayInTheirBar(_ index: Int) throws {
        let score = try IncludedSong.all[index].song().score
        for group in score.beamGroups { #expect(Set(group.events.map { score.bar(of: score.events[$0]) }).count == 1) }
    }

    @Test(arguments: IncludedSong.all.indices)
    func restsClearTheOtherVoice(_ index: Int) throws {
        let score = try IncludedSong.all[index].song().score, shifts = score.restShifts(), byStart = Dictionary(grouping: score.events, by: \.start)
        for (index, rest) in score.events.enumerated() where rest.isRest && !rest.isBarRest {
            let reach = rest.symbol.value.restPositions
            for other in byStart[rest.start, default: []] where other.staff == rest.staff && other.voice != rest.voice {
                for note in other.notes {
                    let position = score.clefs[other.staff].staffPosition(of: note.pitch)
                    #expect(!(reach.lowerBound + shifts[index] - 1...reach.upperBound + shifts[index] + 1).contains(position), "bar \(score.bar(of: rest) + 1)")
                }
            }
        }
    }

    @Test func restsMoveOnlyWithTwoVoices() throws {
        // The lower voice's go down, and one voice by itself keeps its rests where they are.
        #expect(try song(right: "r r r|C4-.", left: "G2-.|F-.", lower: "r C2-|F2-.").restShifts().contains { $0 < -4 })
        #expect(try song(right: "r C4-|C-.", left: "r|r").restShifts().allSatisfy { $0 == 0 })
    }

    @Test func refusesWhatDoesNotAddUp() {
        #expect(throws: IncludedSong.NotationError.self) { try song(right: "C4 D|E- F|G-.", left: "r|r|r|r") }
        #expect(throws: IncludedSong.NotationError.self) { try song(right: "C4-.|E-|G-.", left: "r|r|r") }
        #expect(throws: IncludedSong.NotationError.self) { try song(right: "C4-.|E-.", left: "r|C3-") }
        #expect(throws: IncludedSong.NotationError.self) { try song(right: "C4-.|H-.", left: "r|r") }
    }
}
