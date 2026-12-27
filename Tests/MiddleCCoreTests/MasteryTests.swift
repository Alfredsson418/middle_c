import Testing
@testable import MiddleCCore

private func stats(attempts: Int, correct: Int, seconds: Double?) -> NoteStats {
    var s = NoteStats()
    s.attempts = attempts
    s.correct = correct
    s.averageResponseTime = seconds
    return s
}

@Suite("Mastery")
struct MasteryTests {
    @Test("Rhythm: closeness to the beat takes speed's place, and a rest counts as exact")
    func beatDistance() {
        let tight = Mastery.score(stats(attempts: 20, correct: 20, seconds: 0.015), measure: .beatDistance)!
        let loose = Mastery.score(stats(attempts: 20, correct: 20, seconds: 0.09), measure: .beatDistance)!
        #expect(tight - loose > 0.29)
        var rest = NoteStats()
        (rest.attempts, rest.correct) = (20, 20)
        #expect(Mastery.score(rest, measure: .beatDistance) == tight)
        #expect(Mastery.score(rest)! < 0.7)
    }

    @Test("Unseen notes have no score")
    func unseen() {
        #expect(Mastery.score(nil) == nil)
        #expect(Mastery.score(NoteStats()) == nil)
    }

    @Test("Accurate and fluent approaches 1; accurate but slow is capped by the accuracy share")
    func bounds() {
        let fluent = Mastery.score(stats(attempts: 50, correct: 50, seconds: 1.0))!
        let slow = Mastery.score(stats(attempts: 50, correct: 50, seconds: 8.0))!
        #expect(fluent > 0.98)
        #expect(slow < Mastery.accuracyShare)
    }

    @Test("Speed scales linearly between fluent and slow")
    func speedScale() {
        let atFluent = Mastery.score(stats(attempts: 10, correct: 10, seconds: Mastery.fluentTime))!
        let midway = Mastery.score(stats(attempts: 10, correct: 10, seconds: (Mastery.fluentTime + Mastery.slowTime) / 2))!
        let atSlow = Mastery.score(stats(attempts: 10, correct: 10, seconds: Mastery.slowTime))!
        #expect(abs((atFluent - midway) - (midway - atSlow)) < 1e-9)
    }

    @Test("More misses, lower score")
    func monotonic() {
        let good = Mastery.score(stats(attempts: 10, correct: 9, seconds: 2))!
        let bad = Mastery.score(stats(attempts: 10, correct: 3, seconds: 2))!
        #expect(good > bad)
    }

    @Test("Tiers: five even bands, clamped", arguments: [
        (0.0, 0), (0.19, 0), (0.2, 1), (0.5, 2), (0.79, 3), (0.8, 4), (1.0, 4), (-0.1, 0), (1.5, 4),
    ])
    func tiers(score: Double, tier: Int) {
        #expect(Mastery.tier(for: score) == tier)
    }
}

@Suite("Heatmap grid")
struct HeatmapGridTests {
    let range = NoteRange(low: SpelledPitch("C4")!, high: SpelledPitch("F4")!)

    @Test("Naturals only: one row, one column per staff position")
    func naturals() {
        let grid = HeatmapGrid(clef: .treble, range: range, includeAccidentals: false, includeRareSpellings: false)
        #expect(grid.rows == [.natural])
        #expect(grid.columns.map(\.id) == ["C4", "D4", "E4", "F4"])
        #expect(grid.items.count == 4)
    }

    @Test("Accidentals: sharp, natural, flat rows; rare spellings left empty")
    func accidentals() {
        let grid = HeatmapGrid(clef: .treble, range: range, includeAccidentals: true, includeRareSpellings: false)
        #expect(grid.rows == [.sharp, .natural, .flat])
        // Sharp row: C# D# (E# rare) F#
        #expect(grid.cells[0].map { $0?.pitch.id } == ["C#4", "D#4", nil, "F#4"])
        // Flat row: (Cb rare) Db Eb (Fb rare)
        #expect(grid.cells[2].map { $0?.pitch.id } == [nil, "Db4", "Eb4", nil])
        #expect(Set(grid.items) == Set(range.pitches(includeAccidentals: true).map { PracticeItem(pitch: $0, clef: .treble) }))
    }

    @Test("Rare spellings fill the grid completely")
    func rare() {
        let grid = HeatmapGrid(clef: .bass, range: range, includeAccidentals: true, includeRareSpellings: true)
        #expect(grid.items.count == 12)
        #expect(grid.items.allSatisfy { $0.clef == .bass })
    }
}
