import Foundation
import Testing
@testable import MiddleCCore

@Suite("MusicXML")
struct MusicXMLTests {
    private func parse(_ xml: String) throws -> XMLDocument { try XMLDocument(xmlString: xml) }
    private func values(_ path: String, in document: XMLDocument) throws -> [String] {
        try document.nodes(forXPath: path).compactMap(\.stringValue)
    }

    @Test("Every bar of a made-up rhythm is full, and its notes are the pattern's")
    func rhythm() throws {
        var rng = SeededRandomNumberGenerator(seed: 8)
        for (level, beats) in [RhythmLevel.sixteenths, .triplets, .compound].flatMap({ level in RhythmSettings.beatsPerBarChoices.map { (level, $0) } }) {
            for _ in 0..<20 {
                let pattern = RhythmGenerator(level: level, beatsPerBar: beats, barCount: 4)
                    .pattern(stats: StatsBook(), excluding: nil, using: &rng)
                let document = try parse(MusicXML.document(for: pattern, bpm: 70, title: "Test"))
                #expect(try values("//beats", in: document) == ["\(level.isCompound ? beats * 3 : beats)"])
                #expect(try values("//beat-type", in: document) == [level.isCompound ? "8" : "4"])
                for bar in 1...4 {
                    let durations = try values("//measure[@number='\(bar)']/note/duration", in: document).compactMap(Int.init)
                    #expect(durations.reduce(0, +) == beats * (level.isCompound ? 18 : 12))
                }
                #expect(try values("//note[unpitched]/duration", in: document).count == pattern.onsets.count)
                #expect(try values("//sound/@tempo", in: document) == [level.isCompound ? "105" : "70"])
                #expect(try document.nodes(forXPath: "//tuplet[@type='start']").count == document.nodes(forXPath: "//tuplet[@type='stop']").count)
                // Every beam that begins also ends.
                #expect(try document.nodes(forXPath: "//beam[.='begin']").count == document.nodes(forXPath: "//beam[.='end']").count)
            }
        }
    }

    @Test("A phrase keeps its key, clef and pitches, and rests fill the last bar")
    func phrase() throws {
        let pitches = ["Bb2", "Eb3", "D3", "C3", "Eb3"].map { SpelledPitch($0)! }
        let item = PhraseItem(clef: .bass, key: KeySignature(fifths: -3)!, pitches: pitches)
        let document = try parse(MusicXML.document(for: item, title: "Bells & <Whistles>"))
        #expect(try values("//work-title", in: document) == ["Bells & <Whistles>"])
        #expect(try values("//fifths", in: document) == ["-3"])
        #expect(try values("//clef/sign", in: document) == ["F"])
        #expect(try values("//pitch/step", in: document) == ["B", "E", "D", "C", "E"])
        #expect(try values("//pitch/octave", in: document) == ["2", "3", "3", "3", "3"])
        #expect(try values("//note[position()=1]/pitch/alter", in: document).first == "-1")
        #expect(try values("//alter", in: document).count == 3)
        #expect(try document.nodes(forXPath: "//measure").count == 2)
        #expect(try document.nodes(forXPath: "//note[rest]").count == 3)
    }
}
