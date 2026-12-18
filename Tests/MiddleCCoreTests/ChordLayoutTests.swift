import Testing
@testable import MiddleCCore

@Suite struct ChordLayoutTests {
    private func layout(_ notes: [(Int, Accidental)]) -> ChordLayout {
        ChordLayout(notes: notes.map { (position: $0.0, accidental: $0.1) })
    }

    private func plain(_ positions: Int...) -> ChordLayout {
        layout(positions.map { ($0, .natural) })
    }

    @Test func singleNoteMatchesStemRule() {
        for position in -6...14 {
            #expect(plain(position).stem == StemDirection(staffPosition: position))
        }
    }

    @Test func stemFollowsFurthestNote() {
        #expect(plain(0, 2, 4).stem == .up)     // bottom line is 4 below the middle, top note is on it
        #expect(plain(2, 4, 8).stem == .down)   // 2 below, 4 above
        #expect(plain(2, 6).stem == .down)      // tie goes down
        #expect(plain(-2, 7).stem == .up)
    }

    @Test func headsAreSortedAndDeduplicated() {
        let chord = layout([(6, .natural), (2, .sharp), (2, .natural), (4, .natural)])
        #expect(chord.heads.map(\.position) == [2, 4, 6])
        #expect(chord.heads.map(\.sourceIndex) == [1, 3, 0])
        #expect(chord.heads[0].accidental == .sharp)
    }

    @Test func triadHasNoFlippedHeads() {
        #expect(!plain(0, 2, 4).hasFlippedHeads)
    }

    @Test func secondWithStemUpFlipsUpperNote() {
        let chord = plain(1, 2)
        #expect(chord.stem == .up)
        #expect(chord.heads.map(\.side) == [.normal, .flipped])
    }

    @Test func secondWithStemDownFlipsLowerNote() {
        let chord = plain(6, 7)
        #expect(chord.stem == .down)
        #expect(chord.heads.map(\.side) == [.flipped, .normal])
    }

    @Test func clusterAlternates() {
        #expect(plain(0, 1, 2).heads.map(\.side) == [.normal, .flipped, .normal])
        #expect(plain(0, 1, 2, 3).heads.map(\.side) == [.normal, .flipped, .normal, .flipped])
    }

    @Test func secondOnTopOfTriadWithStemUp() {
        // C E G A (stem up): only A, a second above G, flips.
        #expect(plain(-2, 0, 2, 3).heads.map(\.side) == [.normal, .normal, .normal, .flipped])
    }

    @Test func accidentalsFarApartShareAColumn() {
        let chord = layout([(0, .sharp), (6, .sharp)])
        #expect(chord.heads.map(\.accidentalColumn) == [0, 0])
        #expect(chord.accidentalColumnCount == 1)
    }

    @Test func closeAccidentalsUseColumnsFromTheTop() {
        // Top accidental nearest the heads, then the next one out, then back to column 0 when far enough.
        let chord = layout([(0, .flat), (2, .flat), (4, .flat)])
        #expect(chord.heads.map(\.accidentalColumn) == [2, 1, 0])
        let wide = layout([(-2, .sharp), (2, .sharp), (5, .sharp)])
        #expect(wide.heads.map(\.accidentalColumn) == [0, 1, 0])
    }

    @Test func naturalsTakeNoColumn() {
        let chord = layout([(0, .natural), (2, .sharp)])
        #expect(chord.heads.map(\.accidentalColumn) == [nil, 0])
    }

    @Test func ledgerLinesCoverEveryHead() {
        #expect(plain(-4, 0, 2).ledgerLines == [-4, -2])
        #expect(plain(4, 11).ledgerLines == [10])
        #expect(plain(-2, 10).ledgerLines == [-2, 10])
        #expect(plain(2, 4).ledgerLines.isEmpty)
    }
}
