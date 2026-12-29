import Testing
@testable import MiddleCCore

@Suite("Finding a missed note") struct NoteSearchTests {
    private let start = ContinuousClock.now

    private func search(_ target: String, _ clef: Clef = .treble, played: UInt8) -> NoteSearch {
        NoteSearch(after: .init(item: PracticeItem(pitch: SpelledPitch(target)!, clef: clef), played: played, isCorrect: false,
                                responseTime: .seconds(1), answeredAt: start))
    }

    private func on(_ note: UInt8, after seconds: Double = 1) -> NoteEvent {
        NoteEvent(kind: .on, midiNote: note, velocity: 100, timestamp: start + .seconds(seconds), source: .debug)
    }

    private func hint(_ target: String, played: UInt8, anyOctave: Bool = false) -> String {
        search(target, played: played).hint(acceptAnyOctave: anyOctave, naming: .scientific)
    }

    @Test func staysUntilFound() {
        var counted: Bool
        var search = search("F4", played: 64)
        #expect(!search.showsKey && !search.isFound)
        counted = search.handle(on(67), acceptAnyOctave: false)
        #expect(counted)
        #expect(search.showsKey && search.lastTry == [67] && search.misses == 2)
        counted = search.handle(on(65), acceptAnyOctave: false)
        #expect(counted)
        #expect(search.isFound && !search.showsKey)
        counted = search.handle(on(60), acceptAnyOctave: false)
        #expect(!counted)
        #expect(search.misses == 2)
    }

    @Test func ignoresReleasesAndOldKeys() {
        var counted: Bool
        var search = search("F4", played: 64)
        counted = search.handle(NoteEvent(kind: .off, midiNote: 65, velocity: 0, timestamp: start + .seconds(1), source: .debug), acceptAnyOctave: false)
        #expect(!counted)
        counted = search.handle(on(65, after: 0), acceptAnyOctave: false)
        #expect(!counted)
        #expect(!search.isFound && search.misses == 1)
    }

    @Test func anyOctaveCounts() {
        var counted: Bool
        var search = search("F4", played: 64)
        counted = search.handle(on(77), acceptAnyOctave: true)
        #expect(counted && search.isFound)
    }

    @Test func hints() {
        #expect(hint("F4", played: 64) == "That was E4. This one is a step higher.")
        #expect(hint("C4", played: 67) == "That was G4. This one is 4 steps lower.")
        #expect(hint("C4", played: 72) == "That was C5. Right name: this one is an octave lower.")
        #expect(hint("F#4", played: 65) == "That was F4. Right place on the staff, and this one has a sharp.")
        #expect(hint("Bb4", played: 71) == "That was B4. Right place on the staff, and this one has a flat.")
        #expect(hint("F4", played: 66) == "That was F♯4. Right place on the staff, but this one has no sharp or flat.")
        // The nearest F, not the written one.
        #expect(hint("F4", played: 76, anyOctave: true) == "That was E5. This one is a step higher.")
    }

    @Test func theSecondMissNamesTheNote() {
        var search = search("F4", played: 64)
        _ = search.handle(on(62), acceptAnyOctave: false)
        #expect(search.hint(acceptAnyOctave: false, naming: .yamaha) == "That was D3. This one is F3: its key is marked.")
    }

    /// Whatever is played instead of whatever note, "higher" must never mean a lower key.
    @Test func hintsNeverPointTheWrongWay() {
        for target in (48...72).flatMap(SpelledPitch.spellings) {
            for played in 36...84 where played != target.midiNumber {
                let search = NoteSearch(after: .init(item: PracticeItem(pitch: target, clef: .treble), played: UInt8(played), isCorrect: false,
                                                     responseTime: .seconds(1), answeredAt: start))
                switch NoteHint(target, played: search.lastTry[0]).direction {
                case .steps(let steps): #expect((steps > 0) == (target.midiNumber > played), "\(target) after \(played)")
                case .octaves(let octaves): #expect(octaves * 12 == target.midiNumber - played)
                case .sign: #expect(abs(target.midiNumber - played) <= 2)
                }
            }
        }
    }

    // MARK: Chords and other modes

    private func on(_ note: Int, _ ms: Int) -> NoteEvent {
        NoteEvent(kind: .on, midiNote: UInt8(note), velocity: 100, timestamp: start + .milliseconds(ms), source: .debug)
    }

    private func off(_ note: Int, _ ms: Int) -> NoteEvent {
        NoteEvent(kind: .off, midiNote: UInt8(note), velocity: 0, timestamp: start + .milliseconds(ms), source: .debug)
    }

    private func chord(_ root: String, _ quality: ChordQuality, inversion: Int = 0) -> ChordItem {
        ChordItem(chord: SpelledChord(root: PitchName(root)!, quality: quality), presentation: .symbol, inversion: inversion, rootOctave: 4)!
    }

    @Test func aChordIsTriedAgainWhenItsKeysAreUp() {
        var search = AnswerSearch<ChordItem>(after: .init(item: chord("C", .major), played: 60, playedNotes: [60, 63, 67], isCorrect: false,
                                                          responseTime: .seconds(1), answeredAt: start))
        #expect(search.markedKeys(acceptAnyOctave: true).isEmpty)
        let miss = [on(60, 1), on(65, 2), off(60, 3), off(65, 4)].map { search.handle($0, acceptAnyOctave: true) }
        #expect(miss == [false, false, false, true])
        #expect(search.showsKey && search.markedKeys(acceptAnyOctave: true) == [60, 64, 67])
        let hit = [on(48, 5), on(52, 6), on(55, 7)].map { search.handle($0, acceptAnyOctave: true) }
        #expect(hit == [false, false, true])
        #expect(search.isFound && search.markedKeys(acceptAnyOctave: true) == [48, 52, 55])
    }

    @Test func theMarkedKeyIsNearTheHand() {
        let item = GeographyItem(pitch: SpelledPitch("F4")!, octaveMatters: false)
        var search = AnswerSearch<GeographyItem>(after: .init(item: item, played: 76, isCorrect: false, responseTime: .seconds(1), answeredAt: start))
        _ = search.handle(on(78, 1), acceptAnyOctave: true)
        #expect(search.markedKeys(acceptAnyOctave: true) == [77])
    }

    @Test func chordHints() {
        let c = chord("C", .major)
        func hint(_ item: ChordItem, _ notes: [Int], count: Int = 1) -> String { item.hint(Miss(notes: notes, count: count)) }
        #expect(hint(c, [60, 63, 67]) == "That was C D♯ G (Cm). C and G fit. From D♯, look a step higher.")
        #expect(hint(chord("C", .minor), [60, 64, 67]) == "That was C E G (C). C and G fit. From E, look a half step lower.")
        #expect(hint(c, [60, 67]) == "That was C G. Those fit, and one note is missing.")
        #expect(hint(c, [60, 64, 67, 69]).hasSuffix("Every note is there, and A is extra."))
        #expect(hint(c, [62, 65, 69]).hasSuffix("Its notes are all somewhere else."))
        #expect(hint(chord("C", .major, inversion: 1), [60, 64, 67]).hasSuffix("Those are the notes: now with E lowest."))
        #expect(hint(c, [60, 63, 67], count: 2).hasSuffix("The keys are marked."))
    }

    @Test func hintsFitTheExercise() {
        #expect(GeographyItem(pitch: SpelledPitch("F4")!, octaveMatters: false).hint(Miss(notes: [76], count: 1, anyOctave: true))
                == "That was E. Look a step higher.")
        // By ear, only which way.
        #expect(PlayBackItem(midi: 67, octaveMatters: false).hint(Miss(notes: [62], count: 1, anyOctave: true)) == "That was D. Listen for a higher note.")
        let scale = ScaleItem(scale: Scale(tonic: PitchName("F")!, type: .major), answerMode: .ascending)
        #expect(scale.hint(Miss(notes: [71], count: 1, position: 3)) == "That was B. Look a half step lower.")
        #expect(scale.hint(Miss(notes: [71], count: 2, position: 3)) == "That was B. This one is B♭: its key is marked.")
        let interval = IntervalItem(lower: SpelledPitch("G4")!, upper: SpelledPitch("B4")!, clef: .treble, presentation: .harmonic)!
        #expect(interval.hint(Miss(notes: [67, 72], count: 1)) == "That was G4 C5. G4 fits. From C5, look a step lower.")
    }

    @Test func keySignatureHintsTeachTheRule() {
        func hint(_ fifths: Int, _ task: KeySignatureItem.Task, _ key: Int) -> String {
            KeySignatureItem(key: KeySignature(fifths: fifths)!, task: task).hint(Miss(notes: [key], count: 1))
        }
        #expect(hint(2, .name(.major), 60) == "That was C. The key is a half step above the last sharp.")
        #expect(hint(-3, .name(.major), 60) == "That was C. The key is the second-to-last flat.")
        #expect(hint(1, .read(SpelledPitch("F#5")!, .treble), 77) == "That was F5. Right place on the staff: check F in the key signature.")
        // The rules hold for every signature.
        for fifths in 2...7 {
            let sharps = KeySignature(fifths: fifths)!, flats = KeySignature(fifths: -fifths)!
            #expect(sharps.majorTonic.pitchClass == (PitchName(letter: sharps.letters.last!, accidental: .sharp).pitchClass + 1) % 12)
            #expect(flats.majorTonic.pitchClass == PitchName(letter: flats.letters[fifths - 2], accidental: .flat).pitchClass)
        }
    }

    @Test func padHints() {
        let layout = PadLayout.generalMIDI
        #expect(layout.hint(for: .snare, hit: .kick, isShown: false) == "That was the kick. Look further up.")
        #expect(layout.hint(for: .kick, hit: .openHat, isShown: false) == "That was the open hi-hat. Look further down and to the left.")
        #expect(layout.hint(for: .kick, hit: .openHat, isShown: true) == "That was the open hi-hat. The kick’s pad is marked.")
    }

    /// Nothing anywhere says "wrong", whatever is asked and played.
    @Test func hintsAreNeverVerdicts() {
        var settings = PracticeSettings()
        settings.chords.qualities = Set(ChordQuality.allCases)
        settings.chords.inversions = true
        settings.keySignatures.tasks = Set(KeySignatureTaskKind.allCases)
        settings.intervals.presentations = Set(IntervalPresentation.allCases)
        let items: [any HintingItem] = settings.chords.candidates() + settings.keySignatures.candidates()
            + settings.intervals.candidates() + settings.geography.candidates() + settings.playBack.candidates()
        for item in items {
            for count in 1...2 {
                let hint = item.hint(Miss(notes: [61, 66], count: count))
                #expect(hint.hasPrefix("That was") && !hint.lowercased().contains("wrong") && !hint.contains("mistake"))
            }
        }
    }

    @Test func missesInARowStartOverAtTheRightNote() {
        var judge = AnswerJudge(.sequence([60, 62, 64], anyOctave: false))
        for key in [60, 61, 63] { _ = judge.handle(noteOn: key) }
        #expect(judge.missesInARow == 2 && judge.nextKeys == [62])
        _ = judge.handle(noteOn: 62)
        #expect(judge.missesInARow == 0 && judge.nextKeys == [64])
        var run = AnswerJudge(.run([60, 62]))
        for key in [72, 73] { _ = run.handle(noteOn: key) }
        #expect(run.nextKeys == [74])
    }

    @Test("In a key with flats, a black key is called a flat")
    func flatKeys() {
        let scale = ScaleItem(scale: Scale(tonic: PitchName("F")!, type: .major), answerMode: .ascending)
        #expect(scale.hint(Miss(notes: [65, 70], count: 1, position: 1)).hasPrefix("That was B♭."))
        let sharps = ScaleItem(scale: Scale(tonic: PitchName("G")!, type: .major), answerMode: .ascending)
        #expect(sharps.hint(Miss(notes: [67, 70], count: 1, position: 1)).hasPrefix("That was A♯."))
    }
}
