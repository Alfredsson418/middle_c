import Foundation
import Testing
@testable import MiddleCCore

private let keys = (-7...7).map { KeySignature(fifths: $0)! }
private let presets: [RangePreset] = [.staffOnly, .oneLedgerLine, .twoLedgerLines]

private func generator(_ clef: Clef = .bass, fifths: Int = 0, _ preset: RangePreset = .oneLedgerLine,
                       lengths: ClosedRange<Int> = PhraseGenerator.allowedLengths) -> PhraseGenerator {
    PhraseGenerator(clef: clef, key: KeySignature(fifths: fifths)!, range: preset.range(for: clef)!, lengths: lengths)
}

private func moves(_ phrase: PhraseItem) -> [Int] {
    zip(phrase.pitches.dropFirst(), phrase.pitches).map { $0.diatonicIndex - $1.diatonicIndex }
}

/// The melody rules, checked on the finished phrase.
private func check(_ phrase: PhraseItem, from generator: PhraseGenerator) {
    let pitches = phrase.pitches
    let tonic = phrase.key.majorTonic.letter.rawValue
    let label = "\(phrase.key.majorTonic) \(phrase.clef): \(pitches)"
    #expect(generator.lengths.contains(pitches.count), "\(label)")
    #expect(pitches.allSatisfy { generator.range.contains($0) }, "\(label)")
    #expect(pitches.allSatisfy { phrase.key.sign(for: $0) == nil }, "outside the key: \(label)")
    #expect([0, 2, 4].contains((pitches[0].letter.rawValue - tonic + 7) % 7), "start: \(label)")
    if generator.pitches.contains(where: { $0.letter.rawValue == tonic }) {
        #expect(pitches.last!.letter.rawValue == tonic, "end: \(label)")
    }
    let moves = moves(phrase)
    #expect(moves.allSatisfy { (1...3).contains(abs($0)) }, "moves: \(label)")
    for (a, b) in zip(pitches, pitches.dropFirst()) { #expect(abs(a.midiNumber - b.midiNumber) != 6, "tritone: \(label)") }
    for (a, b) in zip(moves, moves.dropFirst()) where abs(a) == 3 { #expect(b == -a.signum(), "after a 4th: \(label)") }
    for i in pitches.indices.dropFirst(3) {
        #expect(!(pitches[i] == pitches[i - 2] && pitches[i - 1] == pitches[i - 3]), "alternates: \(label)")
    }
}

@Suite("Phrase items")
struct PhraseItemTests {
    let phrase = PhraseItem(clef: .bass, key: KeySignature(fifths: 1)!,
                            pitches: ["G2", "A2", "F#2", "G2"].map { SpelledPitch($0)! })

    @Test("Stats are kept per clef and key")
    func statsKey() {
        #expect(phrase.statsKey == "sightReading:bass-G")
        #expect(PhraseItem.statsKey(clef: .treble, key: KeySignature(fifths: -3)!) == "sightReading:treble-Eb")
    }

    @Test("Played in order, in the written octave")
    func judged() {
        #expect(phrase.expectation(acceptAnyOctave: true) == .sequence([43, 45, 42, 43], anyOctave: false))
        var judge = AnswerJudge(phrase.expectation(acceptAnyOctave: true))
        #expect(judge.handle(noteOn: 43) == .step(note: 43, correct: true))
        #expect(judge.handle(noteOn: 57) == .step(note: 57, correct: false))
    }
}

@Suite("Phrase progress and settings")
struct PhraseProgressTests {
    let phrase = PhraseItem(clef: .bass, key: KeySignature(fifths: 1)!,
                            pitches: ["G2", "A2", "F#2", "G2"].map { SpelledPitch($0)! })

    @Test("Marks and cursor: a missed note stays missed, and the cursor waits for it")
    func marks() {
        #expect(phrase.marks(played: []) == [nil, nil, nil, nil])
        #expect(phrase.nextIndex(played: []) == 0)
        #expect(phrase.marks(played: [43, 44]) == [.right, .missed, nil, nil])
        #expect(phrase.nextIndex(played: [43, 44]) == 1)
        #expect(phrase.marks(played: [43, 44, 46, 45, 42]) == [.right, .missed, .right, nil])
        #expect(phrase.nextIndex(played: [43, 44, 46, 45, 42]) == 3)
        #expect(phrase.marks(played: [43, 45, 42, 43]) == [.right, .right, .right, .right])
        #expect(phrase.nextIndex(played: [43, 45, 42, 43]) == nil)
    }

    @Test("The cursor and the judge agree, whatever is played")
    func agreesWithJudge() {
        var rng = SeededRandomNumberGenerator(seed: 3)
        for _ in 0..<200 {
            var judge = AnswerJudge(phrase.expectation(acceptAnyOctave: false))
            while !judge.isFinished {
                _ = judge.handle(noteOn: Int.random(in: 42...46, using: &rng))
                #expect(phrase.nextIndex(played: judge.played) ?? 4 == judge.progress)
            }
            #expect(phrase.marks(played: judge.played).contains(.missed) == (judge.mistakes > 0))
        }
    }

    @Test("Stats keep the time per note, so a slow phrase isn't capped; single notes are unchanged")
    func timePerNote() {
        var book = StatsBook()
        book.record(phrase, isCorrect: true, responseTime: .seconds(12), at: .now)
        #expect(book[phrase]?.averageResponseTime == 3)
        let note = PracticeItem(pitch: .middleC, clef: .bass)
        book.record(note, isCorrect: true, responseTime: .seconds(2), at: .now)
        #expect(book[note]?.averageResponseTime == 2)
    }

    @Test("Phrases follow the clef, Note Identification's range and Key Signatures' keys")
    func nextPhrase() throws {
        var settings = PracticeSettings()
        #expect(settings.sightReading.clef == .bass)
        settings.bassRange.preset = .staffOnly
        settings.keySignatures.maxAccidentals = 1
        var rng = SeededRandomNumberGenerator(seed: 4)
        var keys: Set<Int> = []
        for _ in 0..<200 {
            let phrase = try #require(settings.nextPhrase(stats: StatsBook(), excluding: nil, using: &rng))
            #expect(settings.allows(phrase))
            #expect(phrase.clef == .bass)
            keys.insert(phrase.key.fifths)
        }
        #expect(keys == [-1, 0, 1])
        #expect(settings.allows(phrase) == false)   // F♯2 is below the staff
        settings.bassRange.preset = .oneLedgerLine
        #expect(settings.allows(phrase))
        settings.sightReading.clef = .treble
        #expect(!settings.allows(phrase))
    }

    @Test("A custom range too narrow for a melody falls back to the default")
    func narrowRange() {
        var settings = PracticeSettings()
        settings.bassRange = RangeSetting(preset: .custom, custom: NoteRange(low: SpelledPitch("C3")!, high: SpelledPitch("F3")!))
        #expect(settings.phraseRange == RangePreset.oneLedgerLine.range(for: .bass))
        settings.bassRange.custom.high = SpelledPitch("G3")!
        #expect(settings.phraseRange == settings.bassRange.custom)
    }

    @Test("Phrase length: phrases have as many notes as chosen", arguments: PhraseLength.allCases)
    func length(_ length: PhraseLength) throws {
        var settings = PracticeSettings()
        settings.sightReading.length = length
        var rng = SeededRandomNumberGenerator(seed: 12)
        for _ in 0..<100 {
            let phrase = try #require(settings.nextPhrase(stats: StatsBook(), excluding: nil, using: &rng))
            #expect(length.notes.contains(phrase.pitches.count))
            #expect(settings.allows(phrase))
        }
        #expect(settings.allows(self.phrase) == (length == .short || length == .mixed))   // four notes
    }

    @Test("Session average is per note, like the stats")
    func sessionTime() {
        var quiz = Quiz<PhraseItem>()
        let start = ContinuousClock.now
        quiz.present(phrase, at: start)
        for (i, note) in [43, 45, 42, 43].enumerated() {
            _ = quiz.handle(NoteEvent(kind: .on, midiNote: UInt8(note), velocity: 80, timestamp: start + .seconds(2 * (i + 1)),
                                      source: .debug), acceptAnyOctave: false)
        }
        #expect(quiz.averageCorrectResponseTime == .seconds(2))
    }

    @Test("Settings load with defaults and round-trip")
    func decoding() throws {
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: Data("{}".utf8)).sightReading == SightReadingSettings())
        var settings = PracticeSettings()
        settings.sightReading.clef = .treble
        settings.sightReading.length = .short
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: JSONEncoder().encode(settings)) == settings)
    }
}

@Suite("Phrase generator")
struct PhraseGeneratorTests {
    @Test("Every phrase keeps the rules, in every key, clef and range", arguments: keys)
    func rules(_ key: KeySignature) throws {
        var rng = SeededRandomNumberGenerator(seed: UInt64(key.fifths + 100))
        for clef in Clef.allCases {
            for preset in presets {
                let generator = generator(clef, fifths: key.fifths, preset)
                for _ in 0..<20 { check(try #require(generator.phrase(stats: StatsBook(), using: &rng)), from: generator) }
            }
        }
    }

    @Test("Any note in range can be the focus, and is in the phrase", arguments: keys)
    func focus(_ key: KeySignature) throws {
        var rng = SeededRandomNumberGenerator(seed: 5)
        for clef in Clef.allCases {
            for preset in presets {
                let generator = generator(clef, fifths: key.fifths, preset)
                let pitches = generator.pitches
                for index in pitches.indices {
                    let phrase = try #require(generator.phrase(focus: index, noteWeights: pitches.map { _ in 1 }, using: &rng),
                                              "\(key.majorTonic) \(clef) \(preset) \(pitches[index])")
                    #expect(phrase.pitches.contains(pitches[index]))
                    check(phrase, from: generator)
                }
            }
        }
    }

    @Test("Narrow ranges still work down to five notes; fewer give nothing")
    func narrowRanges() throws {
        var rng = SeededRandomNumberGenerator(seed: 6)
        for low in -4...6 {
            for lengths in [4...8, 4...4, 8...8] {
                func generator(size: Int) -> PhraseGenerator {
                    PhraseGenerator(clef: .bass, key: .none,
                                    range: NoteRange(low: Clef.bass.pitch(atStaffPosition: low),
                                                     high: Clef.bass.pitch(atStaffPosition: low + size - 1)), lengths: lengths)
                }
                for _ in 0..<5 {
                    let phrase = try #require(generator(size: 5).phrase(stats: StatsBook(), using: &rng), "from \(low), \(lengths)")
                    check(phrase, from: generator(size: 5))
                }
                #expect(generator(size: 4).phrase(stats: StatsBook(), using: &rng) == nil)
            }
        }
    }

    @Test("Lengths: as asked, limited to 4–8, all of them used")
    func lengths() {
        var rng = SeededRandomNumberGenerator(seed: 7)
        #expect(generator(lengths: 1...20).lengths == 4...8)
        #expect(generator(lengths: 5...6).lengths == 5...6)
        let counts = Set((0..<200).compactMap { _ in generator().phrase(stats: StatsBook(), using: &rng)?.pitches.count })
        #expect(counts == Set(4...8))
    }

    @Test("Mostly steps, some 3rds, few 4ths; both directions")
    func movement() {
        var rng = SeededRandomNumberGenerator(seed: 8)
        let all = (0..<500).compactMap { _ in generator().phrase(stats: StatsBook(), using: &rng) }.flatMap(moves)
        func share(_ size: Int) -> Double { Double(all.filter { abs($0) == size }.count) / Double(all.count) }
        #expect(share(1) > 0.5)
        #expect(share(2) > share(3))
        #expect(share(3) > 0.02)
        let up = Double(all.filter { $0 > 0 }.count) / Double(all.count)
        #expect((0.35...0.65).contains(up))
    }

    @Test("Every note in range comes up; a weak one far more than when it's mastered")
    func weakNotes() {
        let generator = generator()
        // The lowest note, E2: the hardest for a melody to reach by chance.
        let target = generator.pitches[0]
        func share(targetCorrect: Int) -> (Double, Set<SpelledPitch>) {
            var book = StatsBook()
            for pitch in generator.pitches {
                var stats = NoteStats()
                stats.attempts = 20
                stats.correct = pitch == target ? targetCorrect : 20
                book.entries[PracticeItem(pitch: pitch, clef: .bass).statsKey] = stats
            }
            var rng = SeededRandomNumberGenerator(seed: 9)
            let phrases = (0..<400).compactMap { _ in generator.phrase(stats: book, using: &rng) }
            return (Double(phrases.filter { $0.pitches.contains(target) }.count) / 400, Set(phrases.flatMap(\.pitches)))
        }
        let (weak, seen) = share(targetCorrect: 2)
        let (mastered, _) = share(targetCorrect: 20)
        #expect(seen == Set(generator.pitches))
        #expect(mastered > 0)
        #expect(weak > 2 * mastered, "weak \(weak), mastered \(mastered)")
    }

    @Test("Seeded: same phrases again; never the same one twice in a row")
    func repeatable() {
        // Few possible phrases, so repeats would happen by chance.
        let small = PhraseGenerator(clef: .bass, key: .none, range: NoteRange(low: SpelledPitch("C3")!, high: SpelledPitch("G3")!),
                                    lengths: 4...4)
        func run() -> [PhraseItem] {
            var rng = SeededRandomNumberGenerator(seed: 10)
            var phrases: [PhraseItem] = []
            for _ in 0..<200 { phrases += [small.phrase(stats: StatsBook(), excluding: phrases.last, using: &rng)].compactMap { $0 } }
            return phrases
        }
        let phrases = run()
        #expect(phrases.count == 200)
        #expect(phrases == run())
        #expect(zip(phrases, phrases.dropFirst()).allSatisfy { $0 != $1 })
    }
}
