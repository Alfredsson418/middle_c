import Foundation
import Testing
@testable import MiddleCCore

@Suite("Band") struct BandTests {
    private func tune(_ tonic: String, _ type: MiddleCCore.ScaleType, _ style: BandStyle) -> BandTune {
        BandTune(scale: Scale(tonic: PitchName(tonic)!, type: type), style: style)
    }

    private func symbols(_ tonic: String, _ type: MiddleCCore.ScaleType, _ style: BandStyle) -> [String] {
        tune(tonic, type, style).chords.map(\.symbol)
    }

    private var everyTune: [BandTune] { BandStyle.allCases.flatMap(tunes) }

    /// In every scale and form; the variations in a few keys of each.
    private func tunes(_ style: BandStyle) -> [BandTune] {
        ScaleType.allCases.flatMap { type in
            (0..<BandVariation.progressions).flatMap { number in
                Scale.tonics(for: type).prefix(number == 0 ? .max : 3).flatMap { tonic in
                    BandForm.allCases.map {
                        BandTune(scale: Scale(tonic: tonic, type: type), style: style, form: $0, variation: BandVariation(all: number))
                    }
                }
            }
        }
    }

    /// The keys of the seven-note scale the chords come from.
    private func parent(_ scale: Scale) -> Set<Int> {
        let type: MiddleCCore.ScaleType = switch scale.type {
        case .majorPentatonic: .major
        case .minorPentatonic, .blues: .naturalMinor
        default: scale.type
        }
        return Set(type.semitones.map { (scale.tonic.pitchClass + $0) % 12 })
    }

    @Test func familiarChords() {
        #expect(symbols("C", .major, .pop) == ["C", "G", "Am", "F"])
        #expect(symbols("A", .minorPentatonic, .pop) == ["Am", "F", "C", "G"])
        #expect(symbols("Eb", .major, .lofi) == ["E♭maj7", "Cm7", "Fm7", "B♭7"])
        #expect(symbols("A", .blues, .blues) == ["A7", "A7", "A7", "A7", "D7", "D7", "A7", "A7", "E7", "D7", "A7", "E7"])
        #expect(symbols("A", .harmonicMinor, .pop) == ["Am", "F", "Dm", "E"])
    }

    @Test func chordsComeFromTheScale() {
        for tune in everyTune where tune.style != .blues || tune.scale.type.family != .pentatonicBlues {
            let type = tune.scale.type
            let parent: MiddleCCore.ScaleType = type == .majorPentatonic ? .major : type == .minorPentatonic || type == .blues ? .naturalMinor : type
            let scale = Scale(tonic: tune.scale.tonic, type: parent)
            let strange = tune.chords.filter { !$0.pitchClasses.allSatisfy { scale.degree(of: $0) != nil } }
            #expect(strange.isEmpty, "\(strange.map(\.symbol)) in \(scale.name)")
        }
    }

    @Test(arguments: BandStyle.allCases) func partsPlayTheBarsChord(style: BandStyle) {
        let leads = style == .blues || style == .swing
        for tune in tunes(style) {
            let roots = tune.chords.map(\.root.pitchClass), tones = tune.chords.map { Set($0.pitchClasses) }
            let strange = tune.notes.filter { note in
                guard note.part != .drums else { return false }
                let bar = tune.bar(atBeat: note.beat), key = note.note % 12
                if tones[bar].contains(key) { return false }
                // Lo-fi's 9ths.
                if style == .lofi, note.part == .chords, key == (roots[bar] + 2) % 12 { return !parent(tune.scale).contains(key) }
                // Only a walking bass steps outside, on the last beat, to just below the next root.
                let isLastBeat = Int(note.beat) % tune.beatsPerBar == tune.beatsPerBar - 1
                return !(leads && note.part == .bass && isLastBeat && [1, 2].contains((roots[(bar + 1) % roots.count] - key + 12) % 12))
            }
            #expect(strange.isEmpty, "\(tune.scale.name)")
        }
    }

    /// A note must be let go before the same key is played again, and before the form comes round.
    @Test(arguments: BandStyle.allCases) func notesDontOverlap(style: BandStyle) {
        for tune in tunes(style) {
            let notes = tune.notes, end = Double(tune.beats)
            #expect(notes.allSatisfy { $0.beat >= 0 && $0.beat < end && (1...127).contains($0.velocity) })
            for part in [BandPart.bass, .chords, .pad] {
                var ends: [Int: Double] = [:]
                var wrong: [BandNote] = []
                for note in notes where note.part == part {
                    if note.beat < ends[note.note] ?? 0 || note.length <= 0 || note.beat + note.length > end { wrong.append(note) }
                    ends[note.note] = note.beat + note.length
                }
                #expect(wrong.isEmpty, "\(tune.scale.name), \(part)")
            }
        }
    }

    @Test func sectionsCoverTheForm() {
        for tune in everyTune {
            #expect(tune.sections.flatMap(\.bars) == Array(tune.chords.indices))
        }
        let scale = Scale(tonic: PitchName("A")!, type: .blues)
        let blues = BandTune(scale: scale, style: .blues, form: .twelveBars)
        #expect(blues.chords.count == 24 && blues.sections.map(\.title) == ["First Time", "Second Time"])
        #expect(blues.section(ofBar: 11) == 0 && blues.section(ofBar: 12) == 1)
        #expect(blues.chords[13].symbol == "D7" && blues.chords[1].symbol == "A7")
        #expect(BandTune(scale: scale, style: .pop, form: .aaba).sections.map(\.title) == ["A", "A", "B", "A"])
        #expect(BandTune(scale: scale, style: .pop, form: .verseChorus).chords.count == 32)
    }

    /// Every section ends with a bar of its own on the drums, and all rows have the bar's length.
    @Test func fillsEndSections() {
        let scale = Scale(tonic: PitchName("C")!, type: .major)
        for style in BandStyle.allCases {
            let patterns = BandPatterns(style)
            for (_, row) in (patterns.drums + patterns.fills + [patterns.turn]).joined() {
                #expect(row.filter { $0 != " " }.count == style.beatsPerBar * 4, "\(style): \(row)")
            }
            let tune = BandTune(scale: scale, style: style, form: .verseChorus)
            func drums(_ bar: Int) -> [String] {
                let start = Double(bar * tune.beatsPerBar)
                return tune.notes.filter { $0.part == .drums && $0.beat >= start && $0.beat < start + Double(tune.beatsPerBar) }
                    .map { "\($0.note) \(Int((($0.beat - start) * 100).rounded()))" }.sorted()
            }
            for section in tune.sections {
                let last = section.bars.upperBound - 1
                #expect(drums(last) != drums(last - 1) && drums(last) != drums(last - 2) && drums(last) != drums(last - 4))
            }
        }
    }

    /// The chorus is fuller than the bridge: louder, and with the pad.
    @Test func sectionsDiffer() {
        let tune = tune("C", .major, .pop), form = BandTune(scale: tune.scale, style: .pop, form: .verseChorus)
        func notes(_ section: Int) -> [BandNote] { form.notes.filter { form.section(ofBar: form.bar(atBeat: $0.beat)) == section } }
        #expect(notes(1).contains { $0.part == .pad } && !notes(2).contains { $0.part == .pad })
        #expect(notes(1).count > notes(2).count)
        #expect(form.notes == form.notes)
        #expect(Set(tune.notes.filter { $0.note == DrumPiece.closedHat.note }.map(\.velocity)).count > 3)
    }

    @Test func barsGoRound() {
        let tune = tune("C", .major, .pop)
        #expect([0, 3.9, 4, 15.9, 16, 21].map(tune.bar) == [0, 0, 1, 3, 0, 1])
        #expect(tune.bar(atBeat: -0.5) == 3)
    }

    @Test func waltz() {
        let tune = tune("C", .major, .waltz)
        #expect(tune.beatsPerBar == 3 && tune.beats == 12 && tune.countIn.count == 3)
        #expect([0, 2.9, 3, 11.9, 12].map(tune.bar) == [0, 0, 1, 3, 0])
        #expect(tune.notes.filter { $0.part == .bass }.map(\.beat) == [0, 3, 6, 9])
        // In call and response a turn is whole bars, with room for the phrase.
        for style in BandStyle.allCases { #expect(style.phraseBeats.isMultiple(of: style.beatsPerBar) && style.phraseBeats >= 4) }
    }

    /// The stick goes "3-2": three hits, then two.
    @Test func bossaTakesTwoBars() {
        let stick = tune("C", .major, .bossa).notes.filter { $0.note == DrumPiece.sideStick.note && $0.beat < 8 }.map(\.beat)
        #expect(stick == [0, 1.5, 3, 5, 6.5])
    }

    /// The ride's pattern: long, long-short, with the short notes two thirds into the beat.
    @Test func swingIsLongShort() {
        let ride = tune("C", .major, .swing).notes.filter { $0.note == DrumPiece.ride.note && $0.beat < 4 }.map(\.beat)
        let expected: [Double] = [0, 1, 1 + 2.0 / 3, 2, 3, 3 + 2.0 / 3]
        #expect(ride == expected)
    }

    @Test func variationsDiffer() {
        let scale = Scale(tonic: PitchName("C")!, type: .major)
        for style in BandStyle.allCases {
            let all = (0..<BandVariation.ways).map { BandTune(scale: scale, style: style, variation: BandVariation(all: $0)) }
            for part in BandPart.accompaniment where part != .pad {
                let played = all.map { tune in tune.notes.filter { $0.part == part }.map { "\($0.beat) \($0.note)" } }
                #expect(Set(played).count == all.count, "\(style), \(part)")
            }
            for number in 0..<BandVariation.ways {
                for (_, row) in BandPatterns(style, variation: BandVariation(all: number)).drums.joined() {
                    #expect(row.filter { $0 != " " }.count == style.beatsPerBar * 4, "\(style): \(row)")
                }
            }
        }
    }

    /// Never the same chords, drums or instruments twice in a row, and all of them come up.
    @Test func nextVariationIsAnother() {
        var rng = SeededRandomNumberGenerator(seed: 7), last: BandVariation?, seen: Set<BandVariation> = []
        for _ in 0..<200 {
            let new = BandVariation.next(after: last, using: &rng)
            if let last { #expect(new.progression != last.progression && new.drums != last.drums && new.sound != last.sound) }
            seen.insert(new)
            last = new
        }
        #expect(seen.count > 100 && Set(seen.map(\.progression)).count == BandVariation.progressions)
    }

    /// Without chords, the rest is played just the same.
    @Test func drumsAndBassAlone() {
        for style in BandStyle.allCases {
            var tune = BandTune(scale: Scale(tonic: PitchName("C")!, type: .major), style: style, form: .verseChorus)
            let rest = tune.notes.filter { $0.part == .drums || $0.part == .bass }
            tune.hasChords = false
            #expect(tune.parts == [.drums, .bass] && tune.notes == rest)
        }
    }

    /// Own chords are degrees: they follow the scale, and no variation changes them.
    @Test func ownChords() throws {
        func symbols(_ tonic: String, _ type: MiddleCCore.ScaleType, _ variation: Int = 0) -> [String] {
            BandTune(scale: Scale(tonic: PitchName(tonic)!, type: type), style: .pop, form: .own, variation: BandVariation(all: variation),
                     ownChords: [2, 5, 1]).chords.map(\.symbol)
        }
        #expect(symbols("C", .major) == ["Dm", "G", "C"] && symbols("C", .major, 2) == ["Dm", "G", "C"])
        #expect(symbols("D", .major) == ["Em", "A", "D"])
        for tune in everyTune where tune.sections.count == 1 {
            #expect(Set(BandTune.choices(in: tune.scale, style: tune.style)).isSuperset(of: tune.chords))
        }
        var settings = BandSettings()
        settings.choose(.blues)
        settings.form = .own
        #expect(settings.form == .own)
        settings.ownLength = 6
        settings.setChord(4, inBar: 5)
        settings.setChord(9, inBar: 0)
        settings.setChord(2, inBar: 6)
        #expect(settings.ownChords == [1, 5, 6, 4, 1, 4])
        settings.ownLength = 40
        #expect(settings.ownChords.count == 16)
        settings.ownLength = 0
        #expect(settings.ownChords == [1, 5])
        #expect(try JSONDecoder().decode(BandSettings.self, from: JSONEncoder().encode(settings)) == settings)
        for odd in ["[]", "[1,8]", "[0,1]", #""C G""#] {
            #expect(try JSONDecoder().decode(BandSettings.self, from: Data(#"{"ownChords":\#(odd)}"#.utf8)).ownChords == BandSettings.usualChords)
        }
    }

    private func chord(_ notes: Set<UInt8>) -> Chord {
        guard case .chord(let chord, _) = ChordAnalyzer.analyze(notes) else { fatalError("no chord") }
        return chord
    }

    @Test func chordsAreHeard() {
        let start = ContinuousClock.now
        var listener = ChordListener()
        func hear(_ notes: Set<UInt8>, _ milliseconds: Int) -> String? {
            listener.hear(notes, at: start + .milliseconds(milliseconds))
            return listener.chord?.symbol
        }
        #expect(hear([57], 0) == nil && hear([57, 60], 10) == nil)
        #expect(hear([57, 60, 64], 20) == "Am")
        // A melody over it, near or far, changes nothing; nor does letting go.
        #expect(hear([57, 60, 64, 65], 900) == "Am" && hear([57, 60, 64, 77], 1200) == "Am")
        #expect(hear([57, 60], 1300) == "Am" && hear([], 1400) == "Am" && hear([72], 1500) == "Am")
        #expect(hear([53, 57, 60], 2000) == "F")
        // Rolled: E G B is a chord too, until the C comes.
        #expect(hear([], 2900) == "F" && hear([64, 67, 71], 3000) == "Em")
        #expect(hear([60, 64, 67, 71], 3080) == "Cmaj7")
        // The left hand moves under a melody that's held.
        #expect(hear([79], 4000) == "Cmaj7" && hear([79, 55, 59, 62], 4100) == "G")
    }

    @Test func bassFollows() {
        let tune = BandTune(scale: Scale(tonic: PitchName("C")!, type: .major), style: .swing, form: .follow)
        #expect(tune.parts == [.drums] && tune.notes.allSatisfy { $0.part == .drums })
        var bass = BassFollower(tune)
        // Nothing to go along with yet; then the first chord comes a little late, and sounds at once.
        #expect(bass.advance(to: -0.1, horizon: 0.1).isEmpty)
        #expect(bass.change(to: chord([57, 60, 64]), at: 0.05).map(\.note) == [33])
        // The walk goes on: the note ends, and the next is the chord's third.
        #expect(bass.advance(to: 0.85, horizon: 1.05).map { [$0.note, $0.velocity > 0 ? 1 : 0] } == [[33, 0], [36, 1]])
        // Another chord just before the beat: what's been sent is taken back there.
        let change = bass.change(to: chord([53, 57, 60]), at: 0.97)
        #expect(change.map(\.beat) == [1, 1] && change.map(\.note) == [36, 33] && change[0].velocity == 0)
        // After a pause it doesn't catch up.
        let later = bass.advance(to: 40.95, horizon: 41.05)
        #expect(later.filter { $0.velocity > 0 }.count <= 2 && later.filter { $0.velocity > 0 }.allSatisfy { $0.beat >= 40 })
    }

    /// Every note that starts also ends, whatever the player does.
    @Test(arguments: BandStyle.allCases) func followingLeavesNothingHanging(style: BandStyle) {
        var rng = SeededRandomNumberGenerator(seed: 5)
        let chords = [[57, 60, 64], [53, 57, 60], [60, 64, 67], [55, 60, 62], [59, 62, 65]].map { chord(Set($0.map(UInt8.init))) }
        for number in 0..<BandVariation.ways {
            let tune = BandTune(scale: Scale(tonic: PitchName("C")!, type: .major), style: style, form: .follow, variation: BandVariation(all: number))
            var bass = BassFollower(tune), events: [BassFollower.Event] = [], now = -1.0
            while now < 200 {
                events += bass.advance(to: now, horizon: now + 0.14)
                if Int.random(in: 0..<40, using: &rng) == 0 { events += bass.change(to: chords.randomElement(using: &rng)!, at: now) }
                now += 0.024
            }
            let ordered = events.enumerated().sorted { ($0.element.beat, $0.offset) < ($1.element.beat, $1.offset) }.map(\.element)
            var sounding: Set<Int> = [], most = 0
            for event in ordered where event.beat < 199 {
                if event.velocity > 0 { sounding.insert(event.note) } else { sounding.remove(event.note) }
                most = max(most, sounding.count)
            }
            #expect(events.count > 100 && most == 1, "\(style), \(number): \(most) at once")
        }
    }

    @Test func popHasTheKickOnEveryBeat() {
        let kicks = tune("C", .major, .pop).notes.filter { $0.part == .drums && $0.note == DrumPiece.kick.note && $0.beat < 4 }.map(\.beat)
        #expect(kicks == [0, 1, 2, 3])
    }

    @Test func settings() throws {
        var settings = BandSettings()
        settings.choose(.lofi)
        #expect(settings.bpm == BandStyle.lofi.usualTempo)
        settings.bpm = 80
        settings.choose(.lofi)
        #expect(settings.bpm == 80)
        #expect(settings.form == .loop)
        settings.choose(.blues)
        #expect(settings.form == .twelveBars)
        settings.form = .aaba
        settings.playsChords = false
        #expect(try JSONDecoder().decode(BandSettings.self, from: JSONEncoder().encode(settings)) == settings)
        let odd = try JSONDecoder().decode(JamSettings.self, from: Data(#"{"band":{"style":"polka","bpm":900}}"#.utf8))
        #expect(odd.band.style == .pop && odd.band.bpm == 160)
        #expect(try JSONDecoder().decode(JamSettings.self, from: Data("{}".utf8)) == JamSettings())
    }

    @Test func jamScale() throws {
        var jam = JamSettings(), rng = SeededRandomNumberGenerator(seed: 3)
        jam.choose(Scale(tonic: PitchName("Db")!, type: .major))
        jam.choose(.naturalMinor)
        // No D♭ minor is written: it's C♯ minor.
        #expect(jam.scale.name == "C♯ natural minor" && jam.hints.count == JamHint.allCases.count)
        jam.hints = []
        #expect(try JSONDecoder().decode(JamSettings.self, from: JSONEncoder().encode(jam)) == jam)
        for type in ScaleType.allCases {
            jam.choose(type)
            #expect(jam.tonics.contains(jam.scale.tonic) && jam.tonics.map(\.pitchClass) == jam.tonics.map(\.pitchClass).sorted())
            for _ in 0..<20 {
                let before = jam.scale
                jam.chooseAnotherKey(using: &rng)
                #expect(jam.scale.type == type && jam.scale.tonic != before.tonic && jam.scale.notes != nil)
            }
        }
        let odd = try JSONDecoder().decode(JamSettings.self, from: Data(#"{"tonic":"H","type":"major"}"#.utf8))
        #expect(odd == JamSettings())
        // A hint from another version leaves the others alone.
        let hints = try JSONDecoder().decode(JamSettings.self, from: Data(#"{"hints":["chart","fireworks"]}"#.utf8)).hints
        #expect(hints == [.chart])
    }

    /// The band used to be a part of Scale Practice's settings.
    @Test func bandComesAlongToJam() throws {
        let old = Data(#"{"scalePractice":{"octaves":2,"band":{"style":"lofi","bpm":80,"form":"own","ownChords":[2,5,1]}}}"#.utf8)
        var settings = try JSONDecoder().decode(PracticeSettings.self, from: old)
        #expect(settings.scalePractice.octaves == 2 && settings.jam.band.style == .lofi && settings.jam.band.bpm == 80)
        #expect(settings.jam.band.form == .own && settings.jam.band.ownChords == [2, 5, 1])
        settings.jam.band.choose(.waltz)
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: JSONEncoder().encode(settings)).jam == settings.jam)
    }
}
