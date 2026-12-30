/// How the band plays while you improvise.
public enum BandStyle: String, CaseIterable, Codable, Sendable {
    case pop, blues, swing, lofi, waltz, bossa

    public var title: String {
        switch self {
        case .pop: "Pop"
        case .blues: "Blues"
        case .swing: "Swing"
        case .lofi: "Lo-Fi"
        case .waltz: "Waltz"
        case .bossa: "Bossa Nova"
        }
    }

    /// The tempo it's set to when it's chosen.
    public var usualTempo: Int {
        switch self {
        case .pop: 112
        case .blues: 88
        case .swing: 120
        case .lofi: 72
        case .waltz: 108
        case .bossa: 116
        }
    }

    public var beatsPerBar: Int { self == .waltz ? 3 : 4 }

    /// How long a phrase and its answer get in call and response, in beats: a bar, or two short ones.
    public var phraseBeats: Int { self == .waltz ? 6 : 4 }

    /// Chords of three notes instead of four.
    var usesTriads: Bool { self == .pop || self == .waltz }

    /// Where the "and" of a beat falls: halfway is straight, two thirds is a shuffle.
    var offbeat: Double {
        switch self {
        case .pop, .waltz, .bossa: 0.5
        case .blues, .swing: RhythmFeel.swing.offbeat
        case .lofi: 0.57
        }
    }
}

public enum BandPart: CaseIterable, Sendable {
    case drums, bass, chords
    /// Soft held notes behind the chords.
    case pad
    /// Phrases to play back, in call and response.
    case lead

    /// What plays all the time.
    public static let accompaniment: [BandPart] = [.drums, .bass, .chords, .pad]
}

/// One note of the band's, in quarter-note beats from the start of the form.
public struct BandNote: Sendable, Equatable {
    public var part: BandPart
    public var beat: Double
    /// In beats. Drums ring out by themselves, so theirs means nothing.
    public var length: Double
    public var note: Int
    public var velocity: Int

    public init(part: BandPart, beat: Double, length: Double, note: Int, velocity: Int) {
        (self.part, self.beat, self.length, self.note, self.velocity) = (part, beat, length, note, velocity)
    }
}

/// What the band plays over a scale: a chord for every bar, repeated for as long as you like. The chords are built from the
/// scale's own notes, so anything in the scale fits; only a blues over a blues or pentatonic scale has the usual
/// dominant sevenths, whose major 3rds rub against the scale as they should.
public struct BandTune: Sendable, Equatable {
    public let scale: Scale
    public let style: BandStyle
    public let variation: BandVariation
    /// One for each bar.
    public let chords: [SpelledChord]
    /// In order, over all the bars.
    public let sections: [BandSection]
    /// Played on top, by a part of its own.
    public var melody: [BandNote] = []
    /// Off when the player has the chords.
    public var hasChords = true
    /// The chords are whatever the player's are, so only the drums are known; `BassFollower` plays the bass.
    public private(set) var followsPlayer = false

    public init(scale: Scale, style: BandStyle, form: BandForm = .loop, variation: BandVariation = BandVariation(),
                ownChords: [Int] = BandSettings.usualChords) {
        self.scale = scale
        self.variation = variation
        followsPlayer = form == .follow
        self.style = style
        var chords: [SpelledChord] = [], sections: [BandSection] = []
        for part in form.plan(scale.type, style, variation: variation.progression, own: ownChords) {
            sections.append(BandSection(title: part.title, bars: chords.count..<chords.count + part.degrees.count, energy: part.energy))
            chords += part.degrees.map { Self.chord(on: $0, of: scale, style: style) }
        }
        self.chords = chords
        self.sections = sections
    }

    /// Chords of your own: for a melody that has some already.
    public init(scale: Scale, style: BandStyle, chords: [SpelledChord]) {
        precondition(!chords.isEmpty, "at least a bar")
        variation = BandVariation()
        self.scale = scale
        self.style = style
        self.chords = chords
        sections = [BandSection(title: nil, bars: chords.indices, energy: .normal)]
    }

    public var beatsPerBar: Int { style.beatsPerBar }
    public var beats: Int { chords.count * beatsPerBar }

    /// Which bar a beat is in, going round and round.
    public func bar(atBeat beat: Double) -> Int {
        let bar = Int((beat / Double(beatsPerBar)).rounded(.down)) % chords.count
        return bar < 0 ? bar + chords.count : bar
    }

    public func section(ofBar bar: Int) -> Int { sections.firstIndex { $0.bars.contains(bar) } ?? 0 }

    // MARK: Chords

    /// The chords a player can choose from: one on each of the seven notes, in order.
    public static func choices(in scale: Scale, style: BandStyle) -> [SpelledChord] {
        (1...7).map { chord(on: $0, of: scale, style: style) }
    }

    /// The seven-note scale its chords are stacked from.
    private static func parent(_ type: ScaleType) -> ScaleType {
        switch type {
        case .majorPentatonic: .major
        case .minorPentatonic, .blues: .naturalMinor
        default: type
        }
    }

    private static func chord(on degree: Int, of scale: Scale, style: BandStyle) -> SpelledChord {
        let steps = parent(scale.type).semitones
        let index = degree - 1
        let root = rootName(letters: index, semitones: steps[index], above: scale.tonic)
        if style == .blues, scale.type.family == .pentatonicBlues { return SpelledChord(root: root, quality: .dominant7) }
        // Every other note of the scale from the root up.
        let tones = (0..<4).map { (steps[(index + 2 * $0) % 7] - steps[index] + 12) % 12 }
        func quality(_ count: Int) -> ChordQuality? {
            let stack = Array(tones.prefix(count))
            return (ChordQuality.triads + ChordQuality.sevenths).first { $0.template.tones.map(\.semitones) == stack }
        }
        // A minor chord with a major 7th has no place among the qualities: its triad does as well.
        let found = style.usesTriads ? quality(3) : quality(4) ?? quality(3)
        return SpelledChord(root: root, quality: found ?? .major)
    }

    /// Spelled by its letter, or as the plainer key when that would take a double sharp or flat.
    private static func rootName(letters: Int, semitones: Int, above tonic: PitchName) -> PitchName {
        let letter = Letter(rawValue: (tonic.letter.rawValue + letters) % 7)!
        let pitchClass = (tonic.pitchClass + semitones) % 12
        let offset = (pitchClass - letter.semitone + 18) % 12 - 6
        if let accidental = Accidental(rawValue: offset) { return PitchName(letter: letter, accidental: accidental) }
        let plain = SpelledPitch(midi: 60 + pitchClass, preferring: tonic.accidental == .flat ? .flat : .sharp)
        return PitchName(letter: plain.letter, accidental: plain.accidental)
    }

    // MARK: What each part plays

    public var parts: [BandPart] {
        if followsPlayer { return [.drums] }
        return BandPart.accompaniment.filter { hasChords || ($0 != .chords && $0 != .pad) } + (melody.isEmpty ? [] : [.lead])
    }

    /// Every note of the form, in order.
    public var notes: [BandNote] {
        let patterns = BandPatterns(style, variation: variation)
        var all = melody
        for (index, section) in sections.enumerated() {
            for bar in section.bars {
                all += drums(patterns, bar: bar, section: index)
                if followsPlayer { continue }
                all += bass(patterns, bar: bar, energy: section.energy)
                if hasChords { all += comping(patterns, bar: bar, energy: section.energy) + pad(bar: bar, energy: section.energy) }
            }
        }
        return all.sorted { $0.beat < $1.beat }
    }

    private func drums(_ patterns: BandPatterns, bar: Int, section index: Int) -> [BandNote] {
        let section = sections[index], start = Double(bar * beatsPerBar), place = bar - section.bars.lowerBound
        let isLast = bar == section.bars.upperBound - 1
        let pattern = if isLast { sections.count > 1 ? patterns.fills[index % patterns.fills.count] : patterns.turn }
            // Halfway there's a small sign of it.
            else if sections.count > 1, place % 4 == 3 { patterns.turn }
            else { patterns.drums[place % patterns.drums.count] }
        var notes = BandPatterns.drums(pattern, style: style, energy: section.energy).flatMap { piece, row in
            Self.hits(row).map { step, velocity in
                BandNote(part: .drums, beat: start + beat(ofStep: step) + (piece == .snare ? patterns.snareDelay : 0), length: 0.25, note: piece.note,
                         velocity: Self.touch(velocity, energy: section.energy, bar, step, piece.note))
            }
        }
        // A chorus in pop opens the hi-hat between the beats.
        if style == .pop, section.energy == .full, !isLast, !pattern.contains(where: { $0.piece == .openHat }) {
            notes += (0..<beatsPerBar).map {
                BandNote(part: .drums, beat: start + Double($0) + 0.5, length: 0.25, note: DrumPiece.openHat.note, velocity: 80)
            }
        }
        // What a fill leads up to.
        if sections.count > 1, place == 0, section.energy > .light {
            notes.append(BandNote(part: .drums, beat: start, length: 0.25, note: DrumPiece.crash.note, velocity: section.energy == .full ? 88 : 64))
        }
        return notes
    }

    private func bass(_ patterns: BandPatterns, bar: Int, energy: BandSection.Energy) -> [BandNote] {
        let chord = chords[bar], next = chords[(bar + 1) % chords.count], start = Double(bar * beatsPerBar)
        return patterns.bass[bar % patterns.bass.count].map { step, length, tone in
            let leads = patterns.bassLeads && step / 4 == beatsPerBar - 1 && next.root.pitchClass != chord.root.pitchClass
            return BandNote(part: .bass, beat: start + beat(ofStep: step), length: length, note: leads ? leadingNote(to: next) : Self.bassNote(tone, of: chord),
                            velocity: Self.touch(step == 0 ? 96 : 84, energy: energy, bar, step, 1))
        }
    }

    /// The bass's rhythm in a bar, for whatever chord there will be.
    func bassHits(bar: Int) -> [(beat: Double, length: Double, tone: BandPatterns.BassTone, velocity: Int)] {
        let patterns = BandPatterns(style, variation: variation), energy = sections[section(ofBar: bar)].energy
        return patterns.bass[bar % patterns.bass.count].map { step, length, tone in
            (beat(ofStep: step), length, tone, Self.touch(step == 0 ? 96 : 84, energy: energy, bar, step, 1))
        }
    }

    /// The scale's note just below the next root, or a half step below where the scale has none that near.
    private func leadingNote(to chord: SpelledChord) -> Int {
        let root = Self.bassNote(.root, of: chord)
        return [root - 1, root - 2].first { scale.degree(of: $0) != nil } ?? root - 1
    }

    private func comping(_ patterns: BandPatterns, bar: Int, energy: BandSection.Energy) -> [BandNote] {
        let start = Double(bar * beatsPerBar)
        var voicing = Self.voicing(of: chords[bar])
        if energy == .full { voicing.append(voicing[0] + 12) }
        if patterns.addsNinths, let ninth = ninth(of: chords[bar]) { voicing.append(ninth) }
        let hits = patterns.comping[bar % patterns.comping.count]
        // Held back, it leaves out every other one.
        let played = energy == .light ? hits.enumerated().filter { $0.offset.isMultiple(of: 2) }.map(\.element) : hits
        return played.flatMap { step, length in
            voicing.enumerated().map { index, note in
                let delay = Double(index) * patterns.strum
                return BandNote(part: .chords, beat: start + beat(ofStep: step) + delay, length: length - delay, note: note,
                                velocity: Self.touch(step == 0 ? 72 : 62, energy: energy, bar, step, note))
            }
        }
    }

    /// A whole step and an octave above the root, if that's a note of the scale.
    private func ninth(of chord: SpelledChord) -> Int? {
        let pitchClass = (chord.root.pitchClass + 2) % 12
        guard Scale(tonic: scale.tonic, type: Self.parent(scale.type)).degree(of: pitchClass) != nil else { return nil }
        return 64 + (pitchClass - 4 + 12) % 12
    }

    /// The two notes that say most about the chord, held above it.
    private func pad(bar: Int, energy: BandSection.Energy) -> [BandNote] {
        guard energy > .light else { return [] }
        return chords[bar].pitchClasses[1...2].map {
            BandNote(part: .pad, beat: Double(bar * beatsPerBar), length: Double(beatsPerBar) - 0.05, note: 64 + ($0 - 4 + 12) % 12,
                     velocity: energy == .full ? 66 : 50)
        }
    }

    /// Nobody plays two notes equally strong. Worked out from where the note is, so a tune is always played the same.
    private static func touch(_ velocity: Int, energy: BandSection.Energy, _ places: Int...) -> Int {
        let mixed = places.reduce(17) { ($0 * 31 + $1 * 13 + 7) % 1009 }
        let level = switch energy { case .light: -14; case .normal: 0; case .full: 8 }
        return (velocity + level + mixed % 13 - 6).clamped(to: 20...120)
    }

    /// A bar of stick clicks to come in on.
    public var countIn: [BandNote] {
        (0..<beatsPerBar).map {
            BandNote(part: .drums, beat: Double($0), length: 0.25, note: DrumPiece.sideStick.note, velocity: $0 == 0 ? 110 : 90)
        }
    }

    /// The beat of a sixteenth step of the bar, swung.
    private func beat(ofStep step: Int) -> Double {
        let within = [0, style.offbeat / 2, style.offbeat, (1 + style.offbeat) / 2]
        return Double(step / 4) + within[step % 4]
    }

    /// "X" is loud, "x" normal and "o" soft.
    private static func hits(_ row: String) -> [(step: Int, velocity: Int)] {
        row.filter { $0 != " " }.enumerated().compactMap { step, mark in
            switch mark {
            case "X": (step, 104)
            case "x": (step, 84)
            case "o": (step, 52)
            default: nil
            }
        }
    }

    /// From F1 up: below the chords and the player's hands.
    private static func bassNote(_ tone: BandPatterns.BassTone, of chord: SpelledChord) -> Int {
        let root = 29 + (chord.root.pitchClass - 5 + 12) % 12
        let tones = chord.quality.template.tones.map(\.semitones)
        return switch tone {
        case .root: root
        case .third: root + tones[1]
        case .fifth: root + tones[2]
        case .octave: root + 12
        }
    }

    /// The chord's notes between E3 and E♭4, so it moves as little as possible from bar to bar.
    static func voicing(of chord: SpelledChord) -> [Int] {
        chord.pitchClasses.map { 52 + ($0 - 4 + 12) % 12 }.sorted()
    }
}

extension SpelledChord {
    /// Its notes in any octave, root first.
    public var pitchClasses: [Int] { quality.template.tones.map { (root.pitchClass + $0.semitones) % 12 } }

    public func contains(_ note: Int) -> Bool { pitchClasses.contains((note % 12 + 12) % 12) }
}

/// The band's settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct BandSettings: Codable, Sendable, Equatable {
    public private(set) var style: BandStyle = .pop
    /// What was chosen; `form` is what's played.
    private var chosenForm = BandForm.loop
    /// Off: drums and bass alone, and the chords are the player's.
    public var playsChords = true
    /// For `BandForm.own`: scale degrees from 1, one for each bar, so they go along to another scale.
    public private(set) var ownChords = usualChords

    public static let usualChords = [1, 5, 6, 4]
    public static let ownLengths = 2...16
    public var bpm = BandStyle.pop.usualTempo
    /// 0…1.
    public var volume = 0.6

    public static let tempoRange = 60...160

    public init() {}

    /// Only what the style has: a blues is never shorter than its twelve bars.
    public var form: BandForm {
        get { BandForm.choices(for: style).contains(chosenForm) ? chosenForm : .twelveBars }
        set { chosenForm = newValue }
    }

    /// Another chord in a bar, by its degree.
    public mutating func setChord(_ degree: Int, inBar bar: Int) {
        guard ownChords.indices.contains(bar), (1...7).contains(degree) else { return }
        ownChords[bar] = degree
    }

    /// More bars start out on the first chord.
    public var ownLength: Int {
        get { ownChords.count }
        set {
            let length = newValue.clamped(to: Self.ownLengths)
            ownChords = Array(ownChords.prefix(length)) + Array(repeating: 1, count: max(0, length - ownChords.count))
        }
    }

    /// Another style, at the tempo that suits it.
    public mutating func choose(_ new: BandStyle) {
        guard new != style else { return }
        style = new
        bpm = new.usualTempo
    }

    private enum CodingKeys: String, CodingKey { case style, bpm, volume, playsChords, ownChords, chosenForm = "form" }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = BandSettings()
        style = (try? c.decodeIfPresent(BandStyle.self, forKey: .style)) ?? d.style
        chosenForm = (try? c.decodeIfPresent(BandForm.self, forKey: .chosenForm)) ?? d.chosenForm
        playsChords = (try? c.decodeIfPresent(Bool.self, forKey: .playsChords)) ?? d.playsChords
        let own = (try? c.decodeIfPresent([Int].self, forKey: .ownChords)) ?? d.ownChords
        ownChords = Self.ownLengths.contains(own.count) && own.allSatisfy((1...7).contains) ? own : d.ownChords
        bpm = ((try? c.decodeIfPresent(Int.self, forKey: .bpm)) ?? style.usualTempo).clamped(to: Self.tempoRange)
        volume = ((try? c.decodeIfPresent(Double.self, forKey: .volume)) ?? d.volume).clamped(to: 0...1)
    }
}
