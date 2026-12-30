/// A clef's range: a preset, or the custom range (kept even while a preset is selected, so switching back to
/// Custom restores it).
public struct RangeSetting: Codable, Sendable, Hashable {
    public var preset: RangePreset
    public var custom: NoteRange

    public init(preset: RangePreset, custom: NoteRange) {
        self.preset = preset
        self.custom = custom
    }

    public static func `default`(for clef: Clef) -> RangeSetting {
        RangeSetting(preset: .oneLedgerLine, custom: RangePreset.oneLedgerLine.range(for: clef)!)
    }

    public func resolved(for clef: Clef) -> NoteRange {
        preset.range(for: clef) ?? custom
    }
}

/// Everything the user can configure about practice. Codable; stored as JSON in UserDefaults by the app.
///
/// Decoding is hand-written with defaults for every key, so settings saved by an older build still load
/// after new fields are added (synthesized `Codable` would fail on the missing keys and reset everything).
public struct PracticeSettings: Codable, Sendable, Equatable {
    /// Which instrument the app shows.
    public var instrument = Instrument.piano
    /// Bass by default: that's the clef being learned.
    public var clefSetting: ClefSetting = .bass
    public var trebleRange: RangeSetting = .default(for: .treble)
    public var bassRange: RangeSetting = .default(for: .bass)
    public var includeAccidentals = false
    public var includeRareSpellings = false
    public var noteSet: NoteSet = .all
    /// A note's name is shown until the note is learnt.
    public var namesFade = false
    /// Picked in the Statistics heatmap; used when `noteSet` is `.custom`. Kept when switching away.
    public var customNotes: Set<PracticeItem> = []
    public var acceptAnyOctave = false
    public var octaveNaming: OctaveNaming = .scientific
    /// Seconds before the next note. Wrong answers get longer, to take in the correct note.
    public var delayAfterCorrect: Double = 0.8
    public var delayAfterWrong: Double = 2.0
    public var musicalTypingEnabled = true

    /// In a warm-up: only these can be asked, by stats key. Never saved.
    public var onlyItems: Set<String>?

    /// Keyboard Geography's own settings (its own mode, so kept apart).
    public var geography = GeographySettings()
    /// Play It Back's own settings.
    public var playBack = PlayBackSettings()
    /// First Tunes' own settings.
    public var firstTunes = FirstTunesSettings()
    /// Chord Backing's own settings.
    public var backing = BackingSettings()
    /// Loud and Soft's own settings.
    public var dynamics = DynamicsSettings()
    public var connection = ConnectionSettings()
    public var ornaments = OrnamentSettings()
    public var crossRhythm = CrossRhythmSettings()
    public var endless = EndlessSettings()
    /// Interval Reading's own settings.
    public var intervals = IntervalSettings()
    /// Scale Identification's own settings.
    public var scales = ScaleSettings()
    /// Scale Practice's own settings.
    public var scalePractice = ScalePracticeSettings()
    public var jam = JamSettings()
    /// Chord Identification's own settings.
    public var chords = ChordSettings()
    /// Key Signatures' own settings.
    public var keySignatures = KeySignatureSettings()
    /// Sight-Reading Phrases' own settings.
    public var sightReading = SightReadingSettings()
    /// Rhythm Reading's own settings.
    public var rhythm = RhythmSettings()
    /// Finger Drumming's own settings.
    public var drums = DrumSettings()
    /// How songs are played.
    public var songs = SongSettings()
    /// Daily Practice: how long, and which modes.
    public var daily = DailySettings()

    // Sound
    public var soundOutput: SoundOutputKind = .builtInPiano
    public var audioUnit: AudioUnitID?
    public var midiOutputTarget: MIDIOutputTarget = .virtualPort
    /// 1…16, as shown to users.
    public var midiChannel = 1
    public var targetPlayback: TargetPlayback = .afterMistakes
    /// Echo Musical Typing and on-screen keys (they make no sound of their own).
    public var echoComputerInput = true
    /// Off by default: a digital piano already sounds.
    public var echoMIDIInput = false
    /// The one-time hint about `echoMIDIInput` was shown, or isn't needed because echo has been used.
    public var midiEchoHintSeen = false
    /// 0…1, for the built-in piano and Audio Unit instruments.
    public var volume = 0.8
    public var metronome = MetronomeSettings()

    public init() {}

    public func rangeSetting(for clef: Clef) -> RangeSetting {
        clef == .treble ? trebleRange : bassRange
    }

    public mutating func setRangeSetting(_ setting: RangeSetting, for clef: Clef) {
        if clef == .treble { trebleRange = setting } else { bassRange = setting }
    }

    public func range(for clef: Clef) -> NoteRange {
        rangeSetting(for: clef).resolved(for: clef)
    }

    /// Every item in range across the selected clefs, ignoring the note set.
    public func rangeCandidates() -> [PracticeItem] {
        clefSetting.clefs.flatMap { clef in
            range(for: clef)
                .pitches(includeAccidentals: includeAccidentals, includeRareSpellings: includeRareSpellings)
                .map { PracticeItem(pitch: $0, clef: clef) }
        }
    }

    /// The items the note set selects, which can be empty (a custom pick with nothing on this staff).
    public func noteSetCandidates() -> [PracticeItem] {
        switch noteSet {
        case .all, .growing:
            return rangeCandidates()
        case .landmarks:
            return clefSetting.clefs.flatMap { clef in
                NoteSet.landmarks(for: clef).map { PracticeItem(pitch: $0, clef: clef) }
            }
        case .lines:
            return rangeCandidates().filter { $0.clef.isOnLine($0.pitch) }
        case .spaces:
            return rangeCandidates().filter { !$0.clef.isOnLine($0.pitch) }
        case .custom:
            let clefs = Set(clefSetting.clefs)
            return customNotes.filter { clefs.contains($0.clef) }
                .sorted { ($0.clef.rawValue, $0.pitch) < ($1.clef.rawValue, $1.pitch) }
        }
    }

    /// True when the note set selects nothing for the current staff, so practice falls back to all notes.
    public var noteSetIsEmpty: Bool { noteSetCandidates().isEmpty }

    /// Every item that can be asked: the note set, or every note in range if the set is empty.
    public func candidates() -> [PracticeItem] {
        let selected = asking(noteSetCandidates())
        return selected.isEmpty ? rangeCandidates() : selected
    }

    /// What's left of a mode's items in a warm-up; all of them otherwise, or if nothing would be.
    public func asking<Item: QuizItem>(_ items: [Item]) -> [Item] {
        guard let onlyItems else { return items }
        let left = items.filter { onlyItems.contains($0.statsKey) }
        return left.isEmpty ? items : left
    }

    // MARK: Codable with defaults

    private enum CodingKeys: String, CodingKey {
        case instrument, clefSetting, trebleRange, bassRange, includeAccidentals, includeRareSpellings, noteSet, customNotes, acceptAnyOctave
        case octaveNaming, delayAfterCorrect, delayAfterWrong, musicalTypingEnabled, geography, playBack, intervals, scales, chords
        case keySignatures, sightReading, rhythm, drums, songs, daily, scalePractice, jam, firstTunes, namesFade, backing, dynamics, connection, ornaments, crossRhythm, endless
        case soundOutput, audioUnit, midiOutputTarget, midiChannel, targetPlayback, echoComputerInput, echoMIDIInput, volume
        case midiEchoHintSeen, metronome
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = PracticeSettings()
        clefSetting = try c.decodeIfPresent(ClefSetting.self, forKey: .clefSetting) ?? d.clefSetting
        trebleRange = try c.decodeIfPresent(RangeSetting.self, forKey: .trebleRange) ?? d.trebleRange
        bassRange = try c.decodeIfPresent(RangeSetting.self, forKey: .bassRange) ?? d.bassRange
        includeAccidentals = try c.decodeIfPresent(Bool.self, forKey: .includeAccidentals) ?? d.includeAccidentals
        includeRareSpellings = try c.decodeIfPresent(Bool.self, forKey: .includeRareSpellings) ?? d.includeRareSpellings
        noteSet = (try? c.decodeIfPresent(NoteSet.self, forKey: .noteSet)) ?? d.noteSet
        customNotes = try c.decodeIfPresent(Set<PracticeItem>.self, forKey: .customNotes) ?? d.customNotes
        namesFade = (try? c.decodeIfPresent(Bool.self, forKey: .namesFade)) ?? d.namesFade
        acceptAnyOctave = try c.decodeIfPresent(Bool.self, forKey: .acceptAnyOctave) ?? d.acceptAnyOctave
        octaveNaming = try c.decodeIfPresent(OctaveNaming.self, forKey: .octaveNaming) ?? d.octaveNaming
        delayAfterCorrect = try c.decodeIfPresent(Double.self, forKey: .delayAfterCorrect) ?? d.delayAfterCorrect
        delayAfterWrong = try c.decodeIfPresent(Double.self, forKey: .delayAfterWrong) ?? d.delayAfterWrong
        musicalTypingEnabled = try c.decodeIfPresent(Bool.self, forKey: .musicalTypingEnabled) ?? d.musicalTypingEnabled
        geography = try c.decodeIfPresent(GeographySettings.self, forKey: .geography) ?? d.geography
        playBack = try c.decodeIfPresent(PlayBackSettings.self, forKey: .playBack) ?? d.playBack
        firstTunes = (try? c.decodeIfPresent(FirstTunesSettings.self, forKey: .firstTunes)) ?? d.firstTunes
        backing = (try? c.decodeIfPresent(BackingSettings.self, forKey: .backing)) ?? d.backing
        dynamics = (try? c.decodeIfPresent(DynamicsSettings.self, forKey: .dynamics)) ?? d.dynamics
        connection = (try? c.decodeIfPresent(ConnectionSettings.self, forKey: .connection)) ?? d.connection
        ornaments = (try? c.decodeIfPresent(OrnamentSettings.self, forKey: .ornaments)) ?? d.ornaments
        crossRhythm = (try? c.decodeIfPresent(CrossRhythmSettings.self, forKey: .crossRhythm)) ?? d.crossRhythm
        endless = (try? c.decodeIfPresent(EndlessSettings.self, forKey: .endless)) ?? d.endless
        intervals = (try? c.decodeIfPresent(IntervalSettings.self, forKey: .intervals)) ?? d.intervals
        scales = (try? c.decodeIfPresent(ScaleSettings.self, forKey: .scales)) ?? d.scales
        scalePractice = (try? c.decodeIfPresent(ScalePracticeSettings.self, forKey: .scalePractice)) ?? d.scalePractice
        jam = (try? c.decodeIfPresent(JamSettings.self, forKey: .jam)) ?? JamSettings(try? c.decodeIfPresent(JamSettings.Earlier.self, forKey: .scalePractice))
        chords = (try? c.decodeIfPresent(ChordSettings.self, forKey: .chords)) ?? d.chords
        keySignatures = (try? c.decodeIfPresent(KeySignatureSettings.self, forKey: .keySignatures)) ?? d.keySignatures
        sightReading = (try? c.decodeIfPresent(SightReadingSettings.self, forKey: .sightReading)) ?? d.sightReading
        rhythm = (try? c.decodeIfPresent(RhythmSettings.self, forKey: .rhythm)) ?? d.rhythm
        instrument = (try? c.decodeIfPresent(Instrument.self, forKey: .instrument)) ?? d.instrument
        drums = (try? c.decodeIfPresent(DrumSettings.self, forKey: .drums)) ?? d.drums
        songs = (try? c.decodeIfPresent(SongSettings.self, forKey: .songs)) ?? d.songs
        daily = (try? c.decodeIfPresent(DailySettings.self, forKey: .daily)) ?? d.daily
        soundOutput = try c.decodeIfPresent(SoundOutputKind.self, forKey: .soundOutput) ?? d.soundOutput
        audioUnit = try c.decodeIfPresent(AudioUnitID.self, forKey: .audioUnit)
        midiOutputTarget = try c.decodeIfPresent(MIDIOutputTarget.self, forKey: .midiOutputTarget) ?? d.midiOutputTarget
        midiChannel = (try c.decodeIfPresent(Int.self, forKey: .midiChannel) ?? d.midiChannel).clamped(to: 1...16)
        targetPlayback = try c.decodeIfPresent(TargetPlayback.self, forKey: .targetPlayback) ?? d.targetPlayback
        echoComputerInput = try c.decodeIfPresent(Bool.self, forKey: .echoComputerInput) ?? d.echoComputerInput
        echoMIDIInput = try c.decodeIfPresent(Bool.self, forKey: .echoMIDIInput) ?? d.echoMIDIInput
        midiEchoHintSeen = try c.decodeIfPresent(Bool.self, forKey: .midiEchoHintSeen) ?? d.midiEchoHintSeen
        metronome = (try? c.decodeIfPresent(MetronomeSettings.self, forKey: .metronome)) ?? d.metronome
        volume = (try c.decodeIfPresent(Double.self, forKey: .volume) ?? d.volume).clamped(to: 0...1)
    }
}
