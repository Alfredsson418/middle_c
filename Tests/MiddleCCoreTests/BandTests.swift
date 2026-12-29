import Foundation
import Testing
@testable import MiddleCCore

@Suite("Band") struct BandTests {
    private func tune(_ tonic: String, _ type: MiddleCCore.ScaleType, _ style: BandStyle) -> BandTune {
        BandTune(scale: Scale(tonic: PitchName(tonic)!, type: type), style: style)
    }

    private func symbols(_ tonic: String, _ type: MiddleCCore.ScaleType, _ style: BandStyle) -> [String] {
        tune(tonic, type, style).chords.map(\.symbol)
    }

    private var everyTune: [BandTune] {
        ScaleType.allCases.flatMap { type in
            Scale.tonics(for: type).flatMap { tonic in BandStyle.allCases.map { BandTune(scale: Scale(tonic: tonic, type: type), style: $0) } }
        }
    }

    @Test func familiarChords() {
        #expect(symbols("C", .major, .pop) == ["C", "G", "Am", "F"])
        #expect(symbols("A", .minorPentatonic, .pop) == ["Am", "F", "C", "G"])
        #expect(symbols("Eb", .major, .lofi) == ["E♭maj7", "Cm7", "Fm7", "B♭7"])
        #expect(symbols("A", .blues, .blues) == ["A7", "A7", "A7", "A7", "D7", "D7", "A7", "A7", "E7", "D7", "A7", "E7"])
        #expect(symbols("A", .harmonicMinor, .pop) == ["Am", "F", "Dm", "E"])
    }

    @Test func chordsComeFromTheScale() {
        for tune in everyTune where tune.style != .blues || tune.scale.type.family != .pentatonicBlues {
            let type = tune.scale.type
            let parent: MiddleCCore.ScaleType = type == .majorPentatonic ? .major : type == .minorPentatonic || type == .blues ? .naturalMinor : type
            let scale = Scale(tonic: tune.scale.tonic, type: parent)
            for chord in tune.chords {
                #expect(chord.pitchClasses.allSatisfy { scale.degree(of: $0) != nil }, "\(chord.symbol) in \(scale.name)")
            }
        }
    }

    @Test func partsPlayTheBarsChord() {
        for tune in everyTune {
            for note in tune.notes where note.part != .drums {
                #expect(tune.chords[tune.bar(atBeat: note.beat)].contains(note.note))
            }
        }
    }

    /// A note must be let go before the same key is played again, and before the form comes round.
    @Test func notesDontOverlap() {
        for tune in everyTune {
            var ends: [Int: Double] = [:]
            #expect(tune.notes.allSatisfy { $0.beat >= 0 && $0.beat < Double(tune.beats) && (1...127).contains($0.velocity) })
            for part in [BandPart.bass, .chords] {
                ends = [:]
                for note in tune.notes where note.part == part {
                    #expect(note.beat >= ends[note.note] ?? 0)
                    ends[note.note] = note.beat + note.length
                    #expect(note.beat + note.length <= Double(tune.beats))
                }
            }
        }
    }

    @Test func barsGoRound() {
        let tune = tune("C", .major, .pop)
        #expect([0, 3.9, 4, 15.9, 16, 21].map(tune.bar) == [0, 0, 1, 3, 0, 1])
        #expect(tune.bar(atBeat: -0.5) == 3)
    }

    @Test func waltz() {
        let tune = tune("C", .major, .waltz)
        #expect(tune.beatsPerBar == 3 && tune.beats == 12 && tune.countIn.count == 3)
        #expect([0, 2.9, 3, 11.9, 12].map(tune.bar) == [0, 0, 1, 3, 0])
        #expect(tune.notes.filter { $0.part == .bass }.map(\.beat) == [0, 3, 6, 9])
        // In call and response a turn is whole bars, with room for the phrase.
        for style in BandStyle.allCases { #expect(style.phraseBeats.isMultiple(of: style.beatsPerBar) && style.phraseBeats >= 4) }
    }

    /// The stick goes "3-2": three hits, then two.
    @Test func bossaTakesTwoBars() {
        let stick = tune("C", .major, .bossa).notes.filter { $0.note == DrumPiece.sideStick.note && $0.beat < 8 }.map(\.beat)
        #expect(stick == [0, 1.5, 3, 5, 6.5])
    }

    /// The ride's pattern: long, long-short, with the short notes two thirds into the beat.
    @Test func swingIsLongShort() {
        let ride = tune("C", .major, .swing).notes.filter { $0.note == DrumPiece.ride.note && $0.beat < 4 }.map(\.beat)
        let expected: [Double] = [0, 1, 1 + 2.0 / 3, 2, 3, 3 + 2.0 / 3]
        #expect(ride == expected)
    }

    @Test func settings() throws {
        var settings = BandSettings()
        settings.choose(.lofi)
        #expect(settings.bpm == BandStyle.lofi.usualTempo)
        settings.bpm = 80
        settings.choose(.lofi)
        #expect(settings.bpm == 80)
        #expect(try JSONDecoder().decode(BandSettings.self, from: JSONEncoder().encode(settings)) == settings)
        let odd = try JSONDecoder().decode(ScalePracticeSettings.self, from: Data(#"{"band":{"style":"polka","bpm":900}}"#.utf8))
        #expect(odd.band.style == .pop && odd.band.bpm == 160)
        #expect(try JSONDecoder().decode(ScalePracticeSettings.self, from: Data("{}".utf8)).band == BandSettings())
    }
}
