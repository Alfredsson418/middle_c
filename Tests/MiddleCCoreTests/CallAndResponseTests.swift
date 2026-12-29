import Testing
@testable import MiddleCCore

@Suite("Call and response")
struct CallAndResponseTests {
    private let cMajor = Scale(tonic: PitchName("C")!, type: .major)

    /// Plays the phrase back; `late` in beats.
    private func answer(_ game: inout CallAndResponse, late: Double = 0, upTo count: Int = .max, octave: Int = 0, extra: Int? = nil,
                        rng: inout SeededRandomNumberGenerator) -> CallAndResponse.Outcome {
        game.begin()
        if let extra { game.play(extra, atBeat: 0) }
        for (note, beat) in zip(game.phrase.notes, game.phrase.beats).prefix(count) { game.play(note + 12 * octave, atBeat: beat + late) }
        return game.finish(tolerance: 0.25, using: &rng)
    }

    @Test("Phrases are in the scale, near middle C, and leave time before the next bar", arguments: BandStyle.allCases)
    func phrases(style: BandStyle) {
        var rng = SeededRandomNumberGenerator(seed: 3)
        for type in ScaleType.allCases {
            for tonic in Scale.tonics(for: type) {
                let scale = Scale(tonic: tonic, type: type)
                for length in CallPhrase.lengths {
                    let phrase = CallPhrase.make(in: scale, length: length, style: style, using: &rng)
                    #expect(phrase.notes.count == length && phrase.beats.count == length)
                    #expect(phrase.notes.allSatisfy { scale.degree(of: $0) != nil && (55...78).contains($0) })
                    #expect(phrase.beats.first == 0 && phrase.beats == phrase.beats.sorted() && Set(phrase.beats).count == length)
                    #expect(phrase.beats.last! < CallPhrase.lastStart)
                    #expect(zip(phrase.notes, phrase.notes.dropFirst()).allSatisfy { $0 != $1 })
                    #expect(phrase.bandNotes.allSatisfy { $0.beat + $0.length <= 4 })
                }
            }
        }
    }

    @Test("The first ones fit under one hand, on whole beats")
    func easyStart() {
        var rng = SeededRandomNumberGenerator(seed: 5)
        for _ in 0..<100 {
            let phrase = CallPhrase.make(in: cMajor, length: 3, style: .blues, using: &rng)
            #expect(phrase.notes.allSatisfy { (60...67).contains($0) })
            #expect(phrase.beats.allSatisfy { $0 == $0.rounded() })
        }
    }

    @Test("Two clean answers make them longer, and no longer than six")
    func grows() {
        var rng = SeededRandomNumberGenerator(seed: 1)
        var game = CallAndResponse(scale: cMajor, style: .pop, using: &rng)
        #expect(game.phrase.notes.count == 2)
        let first = answer(&game, rng: &rng), second = answer(&game, rng: &rng)
        #expect(first == .clean(inTime: true) && second == .clean(inTime: true))
        #expect(game.length == 3)
        for _ in 0..<20 { _ = answer(&game, rng: &rng) }
        #expect(game.length == 6)
        #expect(game.phrase.notes.count == 6)
        #expect(game.streak == 22)
    }

    @Test("Any octave will do, late notes still count, and so does finding it with others among them")
    func generous() {
        var rng = SeededRandomNumberGenerator(seed: 2)
        var game = CallAndResponse(scale: cMajor, style: .pop, using: &rng)
        let octave = answer(&game, octave: -1, rng: &rng)
        #expect(octave == .clean(inTime: true))
        let late = answer(&game, late: 0.4, rng: &rng)
        #expect(late == .clean(inTime: false))
        let found = answer(&game, extra: 61, rng: &rng)
        #expect(found == .found)
        #expect(game.answered == 3 && game.streak == 3)
    }

    @Test("A missed phrase comes again with its keys shown, and then gives way to a shorter one")
    func helps() {
        var rng = SeededRandomNumberGenerator(seed: 4)
        var game = CallAndResponse(scale: cMajor, style: .pop, length: 4, using: &rng)
        let phrase = game.phrase
        let first = answer(&game, upTo: 2, rng: &rng)
        #expect(first == .partly(2))
        #expect(game.phrase == phrase && !game.showsKeys)
        _ = answer(&game, upTo: 1, rng: &rng)
        #expect(game.phrase == phrase && game.showsKeys)
        _ = answer(&game, upTo: 1, rng: &rng)
        _ = answer(&game, upTo: 1, rng: &rng)
        #expect(game.phrase != phrase)
        #expect(game.phrase.notes.count == 3 && game.misses == 0)
    }

    @Test("Only listening is neither a miss nor an answer")
    func silence() {
        var rng = SeededRandomNumberGenerator(seed: 6)
        var game = CallAndResponse(scale: cMajor, style: .pop, using: &rng)
        let phrase = game.phrase
        for _ in 0..<6 {
            let outcome = answer(&game, upTo: 0, rng: &rng)
            #expect(outcome == .silent)
        }
        #expect(game.phrase == phrase && game.misses == 0 && game.answered == 0)
    }

    @Test("The easy one keeps to three notes on the beat, and helps from the first miss")
    func easy() {
        var rng = SeededRandomNumberGenerator(seed: 7)
        var game = CallAndResponse(scale: cMajor, style: .pop, length: 6, isEasy: true, using: &rng)
        #expect(game.length == 3 && game.easyKeys == [60, 62, 64])
        for _ in 0..<200 {
            for length in 2...6 {
                let phrase = CallPhrase.make(in: cMajor, length: length, style: .blues, isEasy: true, using: &rng)
                #expect(phrase.notes.allSatisfy(game.easyKeys.contains) && (2...3).contains(phrase.notes.count))
                #expect(zip(phrase.notes, phrase.notes.dropFirst()).allSatisfy { $0 != $1 })
                #expect(phrase.beats.allSatisfy { $0 == $0.rounded() })
            }
        }
        for _ in 0..<10 { _ = answer(&game, rng: &rng) }
        #expect(game.length == 3)
        #expect(!game.showsKeys)
        _ = answer(&game, upTo: 1, rng: &rng)
        #expect(game.showsKeys)
    }
}
