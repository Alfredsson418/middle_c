import Testing
import Foundation
@testable import MiddleCCore

@Suite struct SpelledIntervalTests {
    private func interval(_ a: String, _ b: String) -> SpelledInterval? {
        SpelledInterval(from: SpelledPitch(a)!, to: SpelledPitch(b)!)
    }

    @Test func namesFromSpelling() {
        #expect(interval("C4", "E4")?.shortName == "M3")
        #expect(interval("C4", "Eb4")?.shortName == "m3")
        #expect(interval("C4", "D#4")?.shortName == "A2")      // same keys as C–E♭, a different interval
        #expect(interval("C4", "G4")?.shortName == "P5")
        #expect(interval("B3", "F4")?.shortName == "d5")
        #expect(interval("F4", "B4")?.shortName == "A4")
        #expect(interval("E4", "F4")?.shortName == "m2")
        #expect(interval("C4", "C5")?.shortName == "P8")
        #expect(interval("D4", "C5")?.shortName == "m7")
        #expect(interval("E4", "C5")?.name == "minor 6th")
    }

    @Test func rejectsDownwardCompoundAndDoublyAltered() {
        #expect(interval("E4", "C4") == nil)
        #expect(interval("C4", "D5") == nil)
        #expect(interval("C#4", "Gb4") == nil)   // doubly diminished 5th
        #expect(interval("C#4", "Eb4")?.shortName == "d3")
    }

    @Test func semitonesRoundTrip() {
        for interval in IntervalSettings.allIntervals {
            let lower = SpelledPitch("C4")!
            let upper = lower.natural(offsetBy: interval.number - 1)
            let found = Accidental.allCases.compactMap { accidental -> SpelledInterval? in
                SpelledInterval(from: lower, to: SpelledPitch(upper.letter, accidental, octave: upper.octave))
            }
            #expect(found.contains(interval), "\(interval.shortName)")
            #expect(found.first { $0 == interval }.map { _ in interval.semitones } != nil)
        }
        #expect(SpelledInterval(number: 3, quality: .minor).semitones == 3)
        #expect(SpelledInterval(number: 5, quality: .diminished).semitones == 6)
        #expect(SpelledInterval(number: 4, quality: .augmented).semitones == 6)
    }
}

@Suite struct IntervalItemTests {
    private func item(_ a: String, _ b: String, _ presentation: IntervalPresentation) -> IntervalItem {
        IntervalItem(lower: SpelledPitch(a)!, upper: SpelledPitch(b)!, clef: .treble, presentation: presentation)!
    }

    @Test func statsKeyByIntervalAndDirection() {
        #expect(item("C4", "E4", .ascending).statsKey == "intervals:M3-up")
        #expect(item("G4", "B4", .ascending).statsKey == "intervals:M3-up")
        #expect(item("C4", "E4", .descending).statsKey == "intervals:M3-down")
        #expect(item("C4", "E4", .harmonic).statsKey == "intervals:M3-stacked")
    }

    @Test func expectationFollowsPresentation() {
        #expect(item("C4", "E4", .harmonic).expectation(acceptAnyOctave: true) == .chord([60, 64], matching: .exactKeys))
        #expect(item("C4", "E4", .ascending).expectation(acceptAnyOctave: true) == .sequence([60, 64], anyOctave: false))
        #expect(item("C4", "E4", .descending).expectation(acceptAnyOctave: false) == .sequence([64, 60], anyOctave: false))
        #expect(item("C4", "E4", .descending).pitch == SpelledPitch("E4")!)
    }

    @Test func melodicIntervalInAQuiz() {
        var quiz = Quiz<IntervalItem>()
        let start = ContinuousClock.now
        quiz.present(item("C4", "G4", .descending), at: start)
        func on(_ note: UInt8) -> NoteEvent { NoteEvent(kind: .on, midiNote: note, velocity: 90, timestamp: start + .seconds(1), source: .debug) }
        #expect(quiz.handle(on(67), acceptAnyOctave: false) == nil)
        #expect(quiz.handle(on(62), acceptAnyOctave: false) == nil)   // wrong: a mistake, still on the 2nd note
        let attempt = quiz.handle(on(60), acceptAnyOctave: false)
        #expect(attempt?.isCorrect == false)
        #expect(attempt?.mistakes == 1)
    }
}

@Suite struct IntervalSettingsTests {
    @Test func defaultCandidatesAreNaturalAndInRange() {
        let settings = IntervalSettings()
        let items = settings.candidates()
        #expect(!items.isEmpty)
        for item in items {
            #expect(item.lower.accidental == .natural && item.upper.accidental == .natural)
            #expect(settings.numbers.contains(item.interval.number))
            #expect(settings.presentations.contains(item.presentation))
            #expect(IntervalSettings.positions.contains(item.clef.staffPosition(of: item.lower)))
            #expect(IntervalSettings.positions.contains(item.clef.staffPosition(of: item.upper)))
        }
        // Naturals give the tritone both ways.
        #expect(items.contains { $0.interval.shortName == "A4" })
        #expect(Set(items.map(\.interval.number)) == [2, 3, 4, 5])
    }

    @Test func accidentalsAddQualitiesButNotOddSpellings() {
        var settings = IntervalSettings()
        settings.includeAccidentals = true
        settings.numbers = [3]
        let items = settings.candidates()
        #expect(items.contains { $0.lower.accidental != .natural || $0.upper.accidental != .natural })
        #expect(items.allSatisfy { IntervalSettings.isIncluded($0.interval) })
        #expect(!items.contains { $0.lower.isRareSpelling || $0.upper.isRareSpelling })
        #expect(Set(items.map(\.interval.shortName)) == ["m3", "M3"])
    }

    @Test func grandStaffUsesBothClefs() {
        var settings = IntervalSettings()
        settings.clef = .grand
        #expect(Set(settings.candidates().map(\.clef)) == [.treble, .bass])
    }

    @Test func decodingDefaultsMissingAndEmptyFields() throws {
        let decoded = try JSONDecoder().decode(IntervalSettings.self, from: Data(#"{"numbers":[],"clef":"bass"}"#.utf8))
        #expect(decoded.numbers == IntervalSettings().numbers)
        #expect(decoded.presentations == IntervalSettings().presentations)
        #expect(decoded.clef == .bass)
        let old = try JSONDecoder().decode(PracticeSettings.self, from: Data("{}".utf8))
        #expect(old.intervals == IntervalSettings())
    }

    @Test func allIntervalsInOrder() {
        #expect(IntervalSettings.allIntervals.map(\.shortName)
                == ["m2", "M2", "m3", "M3", "P4", "A4", "d5", "P5", "m6", "M6", "m7", "M7", "P8"])
    }
}
