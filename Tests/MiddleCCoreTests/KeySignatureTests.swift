import Testing
@testable import MiddleCCore

@Suite("Key signatures")
struct KeySignatureTests {
    static let majorTonics = Scale.majorTonics
    static let minorTonics = Scale.tonics(for: .naturalMinor)

    @Test("All 15 major keys: one signature each, from C♭ (7 flats) to C♯ (7 sharps)")
    func majorKeyCount() {
        #expect(Self.majorTonics.count == 15)
        let signatures = Self.majorTonics.compactMap { KeySignature(Scale(tonic: $0, type: .major)) }
        #expect(Set(signatures.map(\.fifths)) == Set(-7...7))
    }

    @Test("Major keys: the signature alters exactly the scale's sharps or flats", arguments: majorTonics)
    func major(_ tonic: PitchName) throws {
        let scale = Scale(tonic: tonic, type: .major)
        let key = try #require(KeySignature(scale))
        #expect(key.fifths == tonic.fifths)
        #expect(key.majorTonic == tonic)
        for note in try #require(scale.notes) {
            #expect(key.accidental(for: note.letter) == note.accidental, "\(scale.name): \(note)")
        }
        #expect(key.letters.count == abs(key.fifths))
    }

    @Test("Minor keys: natural and harmonic minor share the relative major's signature", arguments: minorTonics)
    func minor(_ tonic: PitchName) throws {
        let natural = Scale(tonic: tonic, type: .naturalMinor)
        let key = try #require(KeySignature(natural))
        #expect(key.minorTonic == tonic)
        #expect(key.fifths == tonic.fifths - 3)
        #expect(KeySignature(Scale(tonic: tonic, type: .harmonicMinor)) == key)
        for note in try #require(natural.notes) {
            #expect(key.accidental(for: note.letter) == note.accidental, "\(natural.name): \(note)")
        }
    }

    @Test("Relative keys: the minor tonic is a minor 3rd below the major one", arguments: -7...7)
    func relative(_ fifths: Int) throws {
        let key = try #require(KeySignature(fifths: fifths))
        #expect((key.majorTonic.pitchClass - key.minorTonic.pitchClass + 12) % 12 == 3)
    }

    @Test("Modes use their parent major's signature; pentatonic and blues have none of their own")
    func modes() {
        for (tonic, type) in [("D", ScaleType.dorian), ("E", .phrygian), ("F", .lydian), ("G", .mixolydian)] {
            #expect(KeySignature(Scale(tonic: PitchName(tonic)!, type: type)) == KeySignature.none)
        }
        #expect(KeySignature(Scale(tonic: PitchName("C")!, type: .dorian))?.fifths == -2)
        #expect(KeySignature(Scale(tonic: PitchName("A")!, type: .mixolydian))?.fifths == 2)
        for type in [ScaleType.majorPentatonic, .minorPentatonic, .blues] {
            #expect(KeySignature(Scale(tonic: PitchName("C")!, type: type)) == nil)
        }
    }

    @Test("Order: sharps F C G D A E B, flats B E A D G C F")
    func order() {
        #expect(KeySignature(fifths: 7)!.letters == [.f, .c, .g, .d, .a, .e, .b])
        #expect(KeySignature(fifths: -7)!.letters == [.b, .e, .a, .d, .g, .c, .f])
        #expect(KeySignature(fifths: 3)!.letters == [.f, .c, .g])
        #expect(KeySignature(fifths: -2)!.letters == [.b, .e])
        #expect(KeySignature.none.letters.isEmpty)
        #expect(KeySignature(fifths: 8) == nil)
        #expect(KeySignature(fifths: -8) == nil)
    }

    @Test("Standard staff positions in both clefs")
    func positions() {
        let sharps = KeySignature(fifths: 7)!, flats = KeySignature(fifths: -7)!
        // Treble: F♯ top line, C♯ 3rd space, G♯ above the staff, D♯ 4th line, A♯ 2nd space, E♯ 4th space, B♯ middle line.
        #expect(sharps.staffPositions(clef: .treble) == [8, 5, 9, 6, 3, 7, 4])
        // B♭ middle line, E♭ top space, A♭ 2nd space, D♭ 4th line, G♭ 2nd line, C♭ 3rd space, F♭ 1st space.
        #expect(flats.staffPositions(clef: .treble) == [4, 7, 3, 6, 2, 5, 1])
        // Bass: the same shapes a line lower.
        #expect(sharps.staffPositions(clef: .bass) == [6, 3, 7, 4, 1, 5, 2])
        #expect(flats.staffPositions(clef: .bass) == [2, 5, 1, 4, 0, 3, -1])
        // The positions really are those letters.
        for clef in Clef.allCases {
            for key in [sharps, flats] {
                let letters = key.staffPositions(clef: clef).map { clef.pitch(atStaffPosition: $0).letter }
                #expect(letters == key.letters)
            }
        }
    }

    @Test("Signs: none for notes in the key, a natural to cancel the signature")
    func signs() {
        let g = KeySignature(fifths: 1)!
        #expect(g.sign(for: SpelledPitch("F#5")!) == nil)
        #expect(g.sign(for: SpelledPitch("F5")!) == .natural)
        #expect(g.sign(for: SpelledPitch("C#5")!) == .sharp)
        #expect(g.sign(for: SpelledPitch("Bb4")!) == .flat)
        #expect(g.sign(for: SpelledPitch("G4")!) == nil)

        let eFlat = KeySignature(fifths: -3)!
        #expect(eFlat.sign(for: SpelledPitch("Bb3")!) == nil)
        #expect(eFlat.sign(for: SpelledPitch("B3")!) == .natural)
        #expect(eFlat.sign(for: SpelledPitch("Ab3")!) == nil)
        #expect(eFlat.sign(for: SpelledPitch("F#3")!) == .sharp)

        #expect(KeySignature.none.sign(for: SpelledPitch("Bb4")!) == .flat)
        #expect(KeySignature.none.sign(for: SpelledPitch("B4")!) == nil)
    }

    @Test("Reading in a key: the signature applies to every octave")
    func reading() {
        let g = KeySignature(fifths: 1)!
        #expect(g.pitch(atStaffPosition: 8, clef: .treble) == SpelledPitch("F#5")!)
        #expect(g.pitch(atStaffPosition: 1, clef: .treble) == SpelledPitch("F#4")!)
        #expect(g.pitch(atStaffPosition: 0, clef: .treble) == SpelledPitch("E4")!)
        let bFlat = KeySignature(fifths: -2)!
        #expect(bFlat.pitch(atStaffPosition: 2, clef: .bass) == SpelledPitch("Bb2")!)
        #expect(bFlat.pitch(atStaffPosition: 2, clef: .bass).midiNumber == 46)
    }

    @Test("Names")
    func names() {
        #expect(KeySignature.none.name == "No sharps or flats")
        #expect(KeySignature(fifths: 1)!.name == "1 sharp")
        #expect(KeySignature(fifths: -4)!.name == "4 flats")
        #expect(KeySignature(fifths: 6)!.majorTonic.description == "F♯")
        #expect(KeySignature(fifths: -6)!.majorTonic.description == "G♭")
        #expect(KeySignature(fifths: -7)!.minorTonic.description == "A♭")
    }

    @Test("Chord layout: natural signs take accidental columns like sharps and flats")
    func naturalSignsInLayout() {
        let layout = ChordLayout(signs: [(1, .natural), (5, nil), (8, .sharp)])
        #expect(layout.heads.map(\.sign) == [.natural, nil, .sharp])
        #expect(layout.heads[0].accidentalColumn != nil)
        #expect(layout.heads[1].accidentalColumn == nil)
    }
}
