import Testing
@testable import MiddleCCore

@Suite("Missed answers come back")
struct ComebacksTests {
    private func item(_ name: String) -> PracticeItem { PracticeItem(pitch: SpelledPitch(name)!, clef: .treble) }

    /// How many other questions come before the next one it brings back.
    private func others(_ comebacks: inout Comebacks<PracticeItem>, until item: PracticeItem) -> Int? {
        for count in 0..<30 {
            if let next = comebacks.next(after: nil, where: { _ in true }) { return next == item ? count : nil }
        }
        return nil
    }

    @Test("Back after three others, then after eight, then it's done")
    func spacing() {
        var comebacks = Comebacks<PracticeItem>()
        let e = item("E4")
        comebacks.record(e, isCorrect: false)
        let first = others(&comebacks, until: e)
        #expect(first == 3)
        #expect(comebacks.isBack(e))
        comebacks.record(e, isCorrect: true)
        let second = others(&comebacks, until: e)
        #expect(second == 8)
        comebacks.record(e, isCorrect: true)
        #expect(comebacks.waiting.isEmpty)
    }

    @Test("Missed again, it starts over; a skipped one waits its turn again")
    func again() {
        var comebacks = Comebacks<PracticeItem>()
        let e = item("E4")
        comebacks.record(e, isCorrect: false)
        _ = others(&comebacks, until: e)
        comebacks.record(e, isCorrect: true)
        _ = others(&comebacks, until: e)
        comebacks.record(e, isCorrect: false)
        let afterMiss = others(&comebacks, until: e)
        #expect(afterMiss == 3)
        let afterSkip = others(&comebacks, until: e)
        #expect(afterSkip == 3)
    }

    @Test("Right answers don't come back, and never the same question twice in a row")
    func rightAndRepeats() {
        var comebacks = Comebacks<PracticeItem>()
        let e = item("E4")
        comebacks.record(e, isCorrect: true)
        #expect(comebacks.waiting.isEmpty)
        comebacks.record(e, isCorrect: false)
        for _ in 0..<3 { _ = comebacks.next(after: nil, where: { _ in true }) }
        let same = comebacks.next(after: e, where: { _ in true })
        #expect(same == nil)
        #expect(!comebacks.isBack(e))
        let next = comebacks.next(after: item("F4"), where: { _ in true })
        #expect(next == e)
    }

    @Test("Only a few wait at once, and there's always something new, however much is missed")
    func limit() {
        var comebacks = Comebacks<PracticeItem>()
        var fresh = 0
        let names = ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"]
        for turn in 0..<80 {
            let back = comebacks.next(after: nil, where: { _ in true })
            if back == nil, turn >= 40 { fresh += 1 }
            comebacks.record(back ?? item(names[turn % names.count]), isCorrect: false)
            #expect(comebacks.waiting.count <= Comebacks<PracticeItem>.limit)
        }
        #expect(fresh >= 10)
    }

    @Test("What the settings no longer ask is dropped")
    func settings() {
        var comebacks = Comebacks<PracticeItem>()
        comebacks.record(item("E4"), isCorrect: false)
        _ = comebacks.next(after: nil, where: { _ in false })
        #expect(comebacks.waiting.isEmpty)
    }
}
