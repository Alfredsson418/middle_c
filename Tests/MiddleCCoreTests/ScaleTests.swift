import Foundation
import Testing
@testable import MiddleCCore

@Suite struct ScaleTests {
    private func names(_ tonic: String) -> String {
        (Scale(tonic: PitchName(tonic)!, type: .major).notes ?? []).map(\.description).joined(separator: " ")
    }

    @Test func majorScalesAreSpelledWithEachLetterOnce() {
        #expect(names("C") == "C D E F G A B")
        #expect(names("F") == "F G A B♭ C D E")
        #expect(names("Eb") == "E♭ F G A♭ B♭ C D")
        #expect(names("F#") == "F♯ G♯ A♯ B C♯ D♯ E♯")
        #expect(names("Cb") == "C♭ D♭ E♭ F♭ G♭ A♭ B♭")
        #expect(names("C#") == "C♯ D♯ E♯ F♯ G♯ A♯ B♯")
    }

    @Test("Every major key: one letter each, right sounds, single accidentals", arguments: Scale.majorTonics)
    func everyMajorKey(_ tonic: PitchName) throws {
        let scale = Scale(tonic: tonic, type: .major)
        let notes = try #require(scale.notes)
        #expect(Set(notes.map(\.letter)).count == 7)
        let semitones = notes.map { (($0.pitchClass - tonic.pitchClass) % 12 + 12) % 12 }
        #expect(semitones == ScaleType.major.semitones)
        // All sharps or all flats, never mixed.
        #expect(!(notes.contains { $0.accidental == .sharp } && notes.contains { $0.accidental == .flat }))
    }

    @Test func pattern() {
        #expect(ScaleType.major.stepPattern == [2, 2, 1, 2, 2, 2, 1])
    }

    @Test func accidentalCountsFollowTheCircleOfFifths() {
        let counts = Scale.majorTonics.map { Scale(tonic: $0, type: .major).accidentalCount }
        #expect(counts == [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6, 7, -7])
    }
}

@Suite struct ScaleItemTests {
    private func item(_ tonic: String, _ mode: ScaleAnswerMode = .ascending) -> ScaleItem {
        ScaleItem(scale: Scale(tonic: PitchName(tonic)!, type: .major), answerMode: mode)
    }

    @Test func statsKeys() {
        #expect(item("Eb").statsKey == "scales:Eb-major")
        #expect(ScaleItem.degreeKey(item("F").scale, degree: 4) == "scales:F-major:4")
    }

    @Test func pitchesRunTonicToOctave() {
        #expect(item("C").pitches.map(\.id) == ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"])
        #expect(item("A").pitches.map(\.id) == ["A4", "B4", "C#5", "D5", "E5", "F#5", "G#5", "A5"])
        #expect(item("Cb").pitches.first?.midiNumber == 59)   // C♭4 sounds as B3
    }

    @Test func expectations() {
        #expect(item("G").expectation(acceptAnyOctave: false)
                == .sequence([67, 69, 71, 72, 74, 76, 78, 79], anyOctave: true))
        #expect(item("G", .anyOrder).expectation(acceptAnyOctave: false) == .pitchClasses([7, 9, 11, 0, 2, 4, 6]))
    }

    @Test func degreeResultsPinMistakes() {
        let f = item("F")
        // F G A B C D E F, with a B natural before the B♭: degree 4 missed.
        #expect(f.degreeResults(played: [65, 67, 69, 71, 70, 72, 74, 76, 77])
                == [true, true, true, false, true, true, true])
        // A wrong note before the top F counts against degree 1.
        #expect(f.degreeResults(played: [65, 67, 69, 70, 72, 74, 76, 78, 77])?.first == false)
        #expect(item("F", .anyOrder).degreeResults(played: [65]) == nil)
    }

    @Test func playedInAQuizInAnyOctave() {
        var quiz = Quiz<ScaleItem>()
        let start = ContinuousClock.now
        quiz.present(item("D"), at: start)
        let notes: [UInt8] = [50, 52, 54, 55, 57, 59, 61, 62]   // D3 major, an octave down: fine
        var attempt: Quiz<ScaleItem>.Attempt?
        for note in notes {
            attempt = quiz.handle(NoteEvent(kind: .on, midiNote: note, velocity: 80, timestamp: start + .seconds(1),
                                            source: .debug), acceptAnyOctave: false)
        }
        #expect(attempt?.isCorrect == true)
    }
}

@Suite struct ScaleSettingsTests {
    @Test func defaultKeysAreUpToTwoAccidentals() {
        let names = ScaleSettings().scales.map(\.name)
        #expect(names == ["C major", "G major", "F major", "D major", "B♭ major"])
    }

    @Test func allFifteenAtSeven() {
        var settings = ScaleSettings()
        settings.maxAccidentals = 7
        #expect(settings.candidates().count == 15)
    }

    @Test func decodingDefaults() throws {
        let decoded = try JSONDecoder().decode(ScaleSettings.self, from: Data(#"{"maxAccidentals":12,"types":[]}"#.utf8))
        #expect(decoded.maxAccidentals == 7)
        #expect(decoded.types == [.major])
        #expect(decoded.answerMode == .ascending)
        let roundTrip = try JSONDecoder().decode(ScaleSettings.self, from: JSONEncoder().encode(ScaleSettings()))
        #expect(roundTrip == ScaleSettings())
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: Data("{}".utf8)).scales == ScaleSettings())
    }
}

@Suite struct ScaleTypeTests {
    private func names(_ tonic: String, _ type: ScaleType) -> String {
        (Scale(tonic: PitchName(tonic)!, type: type).notes ?? []).map(\.description).joined(separator: " ")
    }

    @Test func spellings() {
        #expect(names("A", .naturalMinor) == "A B C D E F G")
        #expect(names("A", .harmonicMinor) == "A B C D E F G♯")
        #expect(names("A", .melodicMinor) == "A B C D E F♯ G♯" && names("C", .melodicMinor) == "C D E♭ F G A B")
        #expect(names("C", .majorPentatonic) == "C D E G A")
        #expect(names("A", .minorPentatonic) == "A C D E G")
        #expect(names("A", .blues) == "A C D E♭ E G")
        #expect(names("C", .blues) == "C E♭ F G♭ G B♭")
        #expect(names("D", .dorian) == "D E F G A B C")
        #expect(names("E", .phrygian) == "E F G A B C D")
        #expect(names("F", .lydian) == "F G A B C D E")
        #expect(names("G", .mixolydian) == "G A B C D E F")
        // The black keys, both ways.
        #expect(names("Gb", .majorPentatonic) == "G♭ A♭ B♭ D♭ E♭")
        #expect(names("Eb", .minorPentatonic) == "E♭ G♭ A♭ B♭ D♭")
        #expect(names("C", .naturalMinor) == "C D E♭ F G A♭ B♭")
    }

    @Test func patterns() {
        #expect(ScaleType.naturalMinor.stepPattern == [2, 1, 2, 2, 1, 2, 2])
        #expect(ScaleType.harmonicMinor.stepPattern == [2, 1, 2, 2, 1, 3, 1])
        #expect(ScaleType.majorPentatonic.stepPattern == [2, 2, 3, 2, 3])
        #expect(ScaleType.minorPentatonic.stepPattern == [3, 2, 2, 3, 2])
        #expect(ScaleType.blues.stepPattern == [3, 2, 1, 1, 3, 2])
    }

    @Test("Templates are consistent", arguments: ScaleType.allCases)
    func templates(_ type: ScaleType) {
        #expect(type.semitones.count == type.letterSteps.count)
        #expect(type.semitones.first == 0 && type.letterSteps.first == 0)
        #expect(type.stepPattern.reduce(0, +) == 12)
        #expect(type.family.types.contains(type))
    }

    @Test("Every tonic offered spells right", arguments: ScaleType.allCases)
    func everyTonic(_ type: ScaleType) throws {
        let tonics = Scale.tonics(for: type)
        #expect(tonics.count >= 12, "\(type): only \(tonics.count) tonics")
        // Every sounding tonic is covered by at least one spelling.
        #expect(Set(tonics.map(\.pitchClass)).count == 12, "\(type)")
        for tonic in tonics {
            let notes = try #require(Scale(tonic: tonic, type: type).notes)
            let semitones = notes.map { (($0.pitchClass - tonic.pitchClass) % 12 + 12) % 12 }
            #expect(semitones == type.semitones, "\(tonic) \(type)")
            if type != .blues { #expect(Set(notes.map(\.letter)).count == notes.count, "\(tonic) \(type)") }
        }
    }

    @Test func practiceOrderStartsWithFewestAccidentals() {
        #expect(Scale.tonics(for: .naturalMinor).prefix(5).map(\.description) == ["A", "E", "D", "B", "G"])
        #expect(Scale.tonics(for: .dorian).first?.description == "D")
        #expect(Scale.tonics(for: .mixolydian).first?.description == "G")
    }

    @Test func pentatonicPitchesAndDegrees() {
        let item = ScaleItem(scale: Scale(tonic: PitchName("A")!, type: .minorPentatonic), answerMode: .ascending)
        #expect(item.pitches.map(\.id) == ["A4", "C5", "D5", "E5", "G5", "A5"])
        #expect(item.degreeCount == 5)
        // A C D, a wrong D♯, then E G A: degree 4 (E) missed.
        #expect(item.degreeResults(played: [69, 72, 74, 75, 76, 79, 81]) == [true, true, true, false, true])
        let blues = ScaleItem(scale: Scale(tonic: PitchName("C")!, type: .blues), answerMode: .anyOrder)
        #expect(blues.expectation(acceptAnyOctave: false) == .pitchClasses([0, 3, 5, 6, 7, 10]))
        #expect(blues.statsKey == "scales:C-blues")
    }

    @Test func settingsMixTypes() {
        var settings = ScaleSettings()
        settings.types = [.naturalMinor, .minorPentatonic]
        settings.maxAccidentals = 0
        #expect(settings.scales.map(\.name) == ["A natural minor", "A minor pentatonic", "E minor pentatonic", "D minor pentatonic"])
    }
}
