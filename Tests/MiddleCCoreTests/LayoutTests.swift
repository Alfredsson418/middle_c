import Testing
@testable import MiddleCCore

@Suite("Piano layout")
struct PianoLayoutTests {
    @Test("88 keys: 52 white, 36 black, each MIDI note once")
    func fullPiano() {
        let layout = PianoLayout(range: 21...108)
        #expect(layout.whiteKeyCount == 52)
        #expect(layout.keys.filter(\.isBlack).count == 36)
        #expect(Set(layout.keys.map(\.midi)) == Set((21...108).map(UInt8.init)))
    }

    @Test("White keys are drawn first, so black keys paint over them")
    func drawOrder() {
        let keys = PianoLayout(range: 60...71).keys
        let firstBlack = keys.firstIndex { $0.isBlack }!
        #expect(keys[..<firstBlack].allSatisfy { !$0.isBlack })
        #expect(keys[firstBlack...].allSatisfy { $0.isBlack })
    }

    @Test("A range ending on black keys widens to white keys")
    func widensToWhite() {
        #expect(PianoLayout(range: 61...70).range == 60...71)
    }

    @Test("Each black key straddles the boundary between its white neighbours")
    func blackKeyPositions() {
        let layout = PianoLayout(range: 48...83)
        let white = Dictionary(uniqueKeysWithValues: layout.keys.filter { !$0.isBlack }.map { (Int($0.midi), $0.x) })
        for key in layout.keys where key.isBlack {
            let boundary = white[Int(key.midi) + 1]!  // left edge of the white key above
            #expect(key.x < boundary && key.x + key.width > boundary)
        }
    }

    @Test("Hit testing: black keys win in their upper part, white keys below")
    func hitTest() {
        let layout = PianoLayout(range: 60...71)  // C4 at x 0..1, C#4 straddles x = 1
        #expect(layout.key(atX: 0.95, yFraction: 0.3, blackKeyHeight: 0.6) == 61)
        #expect(layout.key(atX: 0.95, yFraction: 0.9, blackKeyHeight: 0.6) == 60)
        #expect(layout.key(atX: 0.3, yFraction: 0.3, blackKeyHeight: 0.6) == 60)
        #expect(layout.key(atX: 20, yFraction: 0.5, blackKeyHeight: 0.6) == nil)
    }

    @Test("Snug ranges hug the keys")
    func snugRange() {
        // E…B (Sharps and Flats): one white key either side, then widened to 10 white keys.
        #expect(PianoLayout.snugRange(around: [64, 66, 70, 71]) == 60...76)
        // C4…C5 (C major): B3 to D5, already 10 white keys.
        #expect(PianoLayout.snugRange(around: Set(60...72)) == 59...74)
        // A black key at an end is never cut off: C♯…A♯ runs from B to C♯'s neighbour.
        let blacks = PianoLayout.snugRange(around: [61, 63, 66, 68, 70], minimumWhiteKeys: 1)
        #expect(blacks == 59...72)
        // Wide sets aren't padded further, and the 88 keys are the limit.
        #expect(PianoLayout.snugRange(around: [36, 84]) == 35...86)
        #expect(PianoLayout.snugRange(around: [21, 23]).lowerBound == 21)
        #expect(PianoLayout.snugRange(around: [108]).upperBound == 108)
    }

    @Test("Display range: whole octaves C–B, minimum width, inside the 88 keys")
    func displayRange() {
        #expect(PianoLayout.displayRange(covering: [64...77], minimumOctaves: 1) == 60...83)
        #expect(PianoLayout.displayRange(covering: [60...71], minimumOctaves: 3) == 36...71)
        #expect(PianoLayout.displayRange(covering: [21...30], minimumOctaves: 3) == 21...47)
        #expect(PianoLayout.displayRange(covering: [40...45, 70...72], minimumOctaves: 1) == 36...83)
    }
}

@Suite("Staff geometry")
struct StaffGeometryTests {
    let g = StaffGeometry(spacing: 10, bottomLineY: 100)

    @Test func linePositions() {
        #expect(g.lineYs == [100, 90, 80, 70, 60])
        #expect(g.topLineY == 60)
    }

    @Test("Each position step is half a space; ledger positions continue outside the staff")
    func positions() {
        #expect(g.y(forPosition: 1) == 95)
        #expect(g.y(forPosition: -2) == 110)
        #expect(g.y(forPosition: 10) == 50)
        #expect(g.y(forPosition: 2.5) == 87.5)
    }

    @Test("Stems: up below the middle line, down from it", arguments: [
        (-4, StemDirection.up), (3, .up), (4, .down), (5, .down), (12, .down),
    ])
    func stems(position: Int, direction: StemDirection) {
        #expect(StemDirection(staffPosition: position) == direction)
    }
}

@Suite("Musical Typing labels")
struct MusicalTypingLabelTests {
    @Test("Default octave: A on C4, ; on E5")
    func defaultLabels() {
        let labels = MusicalTypingKeyboard().noteLabels
        #expect(labels.count == 17)
        #expect(labels[60] == "A")
        #expect(labels[61] == "W")
        #expect(labels[72] == "K")
        #expect(labels[76] == ";")
    }

    @Test("Labels follow the octave shift")
    func shiftedLabels() {
        var kb = MusicalTypingKeyboard()
        _ = kb.keyDown(MusicalTypingKeyboard.octaveDownKey)
        #expect(kb.noteLabels[48] == "A")
        #expect(kb.noteLabels[60] == "K")
        #expect(kb.playableRange == 48...64)
    }

    @Test("Every note key has a key-cap label")
    func complete() {
        #expect(Set(MusicalTypingKeyboard.keyCapLabels.keys) == Set(MusicalTypingKeyboard.noteKeys.keys))
    }
}
