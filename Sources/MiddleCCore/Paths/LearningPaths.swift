extension LearningPath {
    /// In the order they're shown: the shared start, then the paths for different kinds of player.
    public static let all = [firstSteps, sheetMusic, goingFurther, improvising, producing]

    public static func stage(id: String) -> PathStage? { all.lazy.flatMap(\.stages).first { $0.id == id } }

    /// What every other path builds on.
    public static let firstSteps = LearningPath(
        id: "firstSteps", title: "First Steps", summary: "The keys, the staff and the beat. Start here if you’re new to the piano.",
        stages: [
            PathStage("keys", "Finding Your Way on the Keys", lessons: ["geography.groups", "geography.cAndF"],
                      practice: .geography("White keys")),
            PathStage("firstTunes", "Your First Tunes", lessons: ["technique.sitting", "firstTunes.hand", "firstTunes.answering"],
                      practice: .tunes("Tunes with three notes", level: .threeNotes)),
            PathStage("bassClef", "The Staff and the Bass Clef", lessons: ["noteID.staff", "noteID.bassClef"],
                      practice: .notes("Notes on the bass staff", on: .bass, isFirst: true)),
            PathStage("trebleClef", "The Treble Clef", lessons: ["noteID.trebleClef"],
                      practice: .notes("Notes on the treble staff", on: .treble, isFirst: true)),
            PathStage("fiveFingers", "Tunes with Five Fingers", lessons: ["firstTunes.fiveFingers"],
                      practice: .tunes("Tunes with four or five notes", level: .fiveNotes)),
            PathStage("beats", "Beats and Bars", lessons: ["rhythm.beats", "rhythm.bars"],
                      practice: .rhythm("Quarters and halves", level: .quarters)),
            PathStage("newPositions", "Other Places for Your Hand", lessons: ["firstTunes.positions"],
                      practice: .tunes("Tunes from G, D and A", level: .newPositions)),
            PathStage("accidentals", "Sharps and Flats", lessons: ["geography.blackKeys", "noteID.sharpsAndFlats"],
                      practice: .geography("All keys", accidentals: true)),
            PathStage("bothHands", "Both Hands Together", lessons: ["firstTunes.bothHands"],
                      practice: .tunes("Tunes over long notes", level: .threeNotes, hand: .both)),
        ])

    /// For playing from notation: both staves, reading by shape, keys, melodies and chords as they're written.
    public static let sheetMusic = LearningPath(
        id: "sheetMusic", title: "Sheet Music", summary: "Read melodies and chords from the page, in both clefs.",
        stages: [
            PathStage("grandStaff", "The Whole Staff", lessons: ["noteID.grandStaff", "noteID.ledgerLines"],
                      practice: .notes("Both staves and a ledger line", on: .grand, range: .oneLedgerLine)),
            .offBeats,
            PathStage("intervalShapes", "Reading by Shape", lessons: ["intervals.counting", "intervals.small", "intervals.middle"],
                      practice: .intervals("Seconds to fifths", numbers: [2, 3, 4, 5])),
            .majorScales,
            PathStage("evenScales", "Playing a Scale Evenly", lessons: ["technique.looseHands", "scalePractice.evenly"],
                      practice: .evenScales("C, G and F major, up and down")),
            PathStage("signatures", "Key Signatures", lessons: ["keySignatures.what", "keySignatures.naming"],
                      practice: .keySignatures("Major keys, up to two signs", qualities: [.major], tasks: [.name, .read])),
            PathStage("firstMelodies", "Your First Melodies", lessons: ["sightReading.shape", "sightReading.before", "technique.practising"],
                      practice: .melodies("Short melodies in bass clef", clef: .bass, length: .short, maxAccidentals: 1)),
            .loudSoft,
            .joined,
            PathStage("wideIntervals", "Wider Shapes", lessons: ["intervals.large"],
                      practice: .intervals("Sixths to octaves", numbers: [6, 7, 8])),
            PathStage("trebleMelodies", "How Melodies Move", lessons: ["sightReading.melodies", "technique.fingers"],
                      practice: .melodies("Melodies in treble clef", clef: .treble, length: .mixed, maxAccidentals: 1)),
            PathStage("writtenChords", "Chords on the Staff", lessons: ["chords.triads", "chords.majorMinor"],
                      practice: .writtenChords("Major and minor chords", qualities: [.major, .minor], inversions: false)),
            .shaping,
            .pedal,
            PathStage("minorSignatures", "Minor Keys", lessons: ["scales.minor", "keySignatures.minor"],
                      practice: .keySignatures("Major and minor keys", qualities: [.major, .minor], tasks: [.name])),
            PathStage("writtenSixteenths", "Sixteenth Notes", lessons: ["rhythm.sixteenths"],
                      practice: .rhythm("Sixteenths", level: .sixteenths)),
            // Reading it is what matters here, so without the lesson on how much.
            PathStage("writtenSwing", "Swung Eighths", lessons: ["rhythm.swing"],
                      practice: .rhythm("Eighths and off-beats with swing", level: .offbeats, feel: .swing)),
            PathStage("writtenInversions", "Inversions", lessons: ["chords.dimAug", "chords.inversions"],
                      practice: .writtenChords("Chords and their inversions", qualities: [.major, .minor, .diminished], inversions: true)),
            PathStage("longMelodies", "Longer Melodies", lessons: ["scales.twoAccidentals"],
                      practice: .melodies("Long melodies, up to two signs", clef: .bass, length: .long, maxAccidentals: 2)),
        ])

    /// After Sheet Music: technique and theory for real pieces.
    public static let goingFurther = LearningPath(
        id: "goingFurther", title: "Going Further", summary: "After Sheet Music: the technique, rhythm and harmony of longer pieces, and pieces to use them in.",
        stages: [
            PathStage("bothHandsReading", "Reading with Both Hands", lessons: ["sightReading.bothHands"],
                      practice: .bothHands("Melodies that move between the hands", hands: .turns), songs: ["saints", "largo"]),
            PathStage("blackKeyScales", "Scales with Black Keys", lessons: ["scalePractice.everyKey"],
                      practice: .evenScales("Major scales, up to three signs, each hand", maxAccidentals: 3, hands: [.right, .left]), songs: ["noel"]),
            .cadences,
            PathStage("compound", "Six Eighths in a Bar", lessons: ["rhythm.compound"],
                      practice: .rhythm("Rhythms in 6/8", level: .compound, beatsPerBar: 2), songs: ["row-2", "silent-2"]),
            .arpeggios,
            PathStage("bothHandsScales", "Scales with Both Hands", lessons: ["scalePractice.together"],
                      practice: .evenScales("Major and minor scales, hands together", types: [.major, .harmonicMinor], hands: [.both]), songs: ["musette"]),
            PathStage("bothHandsTogether", "Two Lines at Once", lessons: ["sightReading.together"],
                      practice: .bothHands("Both hands at the same time", hands: .together), songs: ["candeur", "minuet"]),
            PathStage("balance", "Melody and Accompaniment", lessons: ["dynamics.balance"],
                      practice: .dynamics("One voice in front of the others", shapings: Set(Shaping.balances)), songs: ["lullaby-2", "swan-2"]),
            .triplets,
            PathStage("melodicMinor", "Melodic Minor", lessons: ["scales.melodicMinor"],
                      practice: .evenScales("Melodic minor scales, each hand", types: [.melodicMinor], maxAccidentals: 3, hands: [.right, .left]), songs: ["greensleeves-2", "invention-13"]),
            PathStage("crossRhythm", "Two Against Three", lessons: ["crossRhythm.twoAgainstThree", "crossRhythm.inMusic"],
                      practice: .crossRhythms("Two against three, either way round", rhythms: [.wideThreeRight, .wideThreeLeft, .threeRight, .threeLeft])),
            PathStage("ornaments", "Ornaments", lessons: ["ornaments.smallNotes", "ornaments.signs", "ornaments.trills"],
                      practice: .ornaments("Small notes, mordents, turns and trills"), songs: ["pastorale"]),
            PathStage("harderTechnique", "Thirds, Octaves and Repeated Notes", lessons: ["scalePractice.twoAtOnce"],
                      practice: .evenScales("C, G and F major in thirds, in octaves and with repeated notes", figures: [.thirds, .octaves, .repeated], hands: [.right, .left]), songs: ["prelude-c-minor"]),
            .borrowed,
            .changingKey,
            PathStage("musicality", "From Notes to Music", lessons: ["technique.interpreting", "technique.styles", "technique.memory"],
                      practice: .dynamics("Every shape, and the balance", shapings: Set(Shaping.allCases)), songs: ["prelude-e-minor", "gymnopedie", "ballade", "prelude-b-minor", "sonata-g"]),
        ])

    /// For playing without a page: the ear first, then the scales and chords to play with.
    public static let improvising = LearningPath(
        id: "improvising", title: "Improvising", summary: "Play what you hear, and find the notes that fit.",
        stages: [
            .byEar,
            .offBeats,
            PathStage("hearIntervals", "Hearing Intervals", lessons: ["intervals.counting", "playBack.intervals"],
                      practice: .ear("3rds, 4ths and 5ths by ear") {
                          $0.exercise = .interval
                          $0.intervals = [3, 4, 5, 7]
                          $0.directions = [.up, .down]
                      }),
            .majorScales,
            .triads,
            PathStage("hearMelodies", "Playing Tunes Back", lessons: ["playBack.melodies"],
                      practice: .ear("Short melodies by ear") {
                          $0.exercise = .melody
                          $0.melodyLengths = [3, 4, 5]
                      }),
            .chordsInKey,
            PathStage("hearChords", "Chords by Ear", lessons: ["playBack.chords"],
                      practice: .ear("Major, minor and diminished by ear") {
                          $0.exercise = .chord
                          $0.chordQualities = [.major, .minor, .diminished]
                      }),
            .swing,
            .backing,
            PathStage("pentatonics", "Notes That Fit", lessons: ["scales.pentatonic"],
                      practice: .scales("Pentatonic scales", types: [.majorPentatonic, .minorPentatonic], maxAccidentals: 1)),
            .shaping,
            .sevenths,
            .smallMoves,
            .arpeggios,
            .colours,
            .cadences,
            .pedal,
            PathStage("bluesAndModes", "Blues and Modes", lessons: ["scales.blues", "scales.modes"],
                      practice: .scales("Blues, Dorian and Mixolydian", types: [.blues, .dorian, .mixolydian], maxAccidentals: 1)),
            .ninths,
            .triplets,
            .borrowed,
            .changingKey,
            PathStage("improvise", "Making It Up", lessons: ["scales.using", "scalePractice.drone"],
                      practice: .ear("Longer melodies by ear") {
                          $0.exercise = .melody
                          $0.melodyLengths = [4, 5, 6]
                      }),
        ])

    /// For making music in a DAW: keys, chords and rhythm on the grid; little staff reading.
    public static let producing = LearningPath(
        id: "producing", title: "Producing", summary: "Build chords and melodies in a key, and place them on the grid.",
        stages: [
            PathStage("octaves", "Octaves and Semitones", lessons: ["geography.octaves", "intervals.counting"],
                      practice: .geography("White keys in two octaves", octaves: 3...4)),
            .offBeats,
            .majorScales,
            .byEar,
            .triads,
            PathStage("grid", "Rhythm on the Grid", lessons: ["rhythm.sixteenths", "rhythm.grid"],
                      practice: .rhythm("Sixteenths", level: .sixteenths)),
            .swing,
            .loudSoft,
            PathStage("minorKeys", "Keys and Minor Scales", lessons: ["keySignatures.what", "scales.minor"],
                      practice: .scales("Major and minor scales", types: [.major, .naturalMinor], maxAccidentals: 1)),
            .chordsInKey,
            .backing,
            .sevenths,
            .smallMoves,
            .colours,
            .cadences,
            .triplets,
            PathStage("producingScales", "Scales for Producing",
                      lessons: ["scales.pentatonic", "scales.blues", "scales.modes", "scales.using"],
                      practice: .scales("Pentatonic scales", types: [.majorPentatonic, .minorPentatonic], maxAccidentals: 1)),
            .ninths,
            .borrowed,
            .changingKey,
        ])
}

/// Stages in more than one path.
extension PathStage {
    static let byEar = PathStage("byEar", "Finding Notes by Ear", lessons: ["playBack.highLow", "playBack.stepsFromC"],
        practice: PathPractice("playBack", "White keys by ear") { $0.playBack = PlayBackSettings() })
    static let triads = PathStage("triads", "Major and Minor Chords", lessons: ["intervals.small", "chords.triads", "chords.majorMinor"],
        practice: .chords("Major and minor chords", qualities: [.major, .minor]))
    static let chordsInKey = PathStage("chordsInKey", "Chords in a Key", lessons: ["chords.dimAug", "chords.inKey"],
        practice: .chords("Major, minor and diminished chords", qualities: [.major, .minor, .diminished]))
    static let sevenths = PathStage("sevenths", "Inversions and Seventh Chords", lessons: ["chords.inversions", "chords.sevenths"],
        practice: .chords("Seventh chords", qualities: [.dominant7, .major7, .minor7]))
    static let colours = PathStage("colours", "Suspended and Added Notes", lessons: ["chords.suspended", "chords.added"],
        practice: .chords("Suspended and added-ninth chords", qualities: [.suspended4, .suspended2, .added9]))
    static let ninths = PathStage("ninths", "Ninths and Chord Symbols", lessons: ["chords.ninths", "chords.rareSevenths", "chords.symbols"],
        practice: .chords("Ninth chords", qualities: [.dominant9, .major9, .minor9]))
    static let backing = PathStage("backing", "Chords Behind a Melody", lessons: ["backing.behind"],
        practice: .backing("Four chords with the band", level: .fourChords))
    static let smallMoves = PathStage("smallMoves", "Small Moves", lessons: ["backing.smallMoves"],
        practice: .backing("Seventh chords, close together", level: .sevenths, shape: .close))
    static let loudSoft = PathStage("loudSoft", "Loud and Soft", lessons: ["dynamics.softLoud"],
        practice: .dynamics("Soft, strong and an echo", shapings: [.soft, .loud, .echo]))
    static let shaping = PathStage("shaping", "Shaping a Line", lessons: ["dynamics.shaping"],
        practice: .dynamics("Louder, softer and accents", shapings: [.louder, .softer, .swell, .accents]))
    static let joined = PathStage("joined", "Legato and Staccato", lessons: ["connection.joining"],
        practice: .connection("Joined, short, and two and two", joinings: [.legato, .staccato, .slurs, .mixed]))
    static let pedal = PathStage("pedal", "The Sustain Pedal", lessons: ["connection.pedal", "connection.changing"],
        practice: .connection("Pedal with each harmony", joinings: [.ring, .changes, .bass]))
    static let cadences = PathStage("cadences", "Home and Away", lessons: ["chords.cadences"],
        practice: .backing("Cadences with the band", level: .cadences, shape: .close), songs: ["joy-2"])
    static let borrowed = PathStage("borrowed", "Chords from Outside the Key", lessons: ["chords.borrowed"],
        practice: .backing("Sevenths that lead on", level: .borrowed, shape: .close), songs: ["prelude", "entertainer"])
    static let changingKey = PathStage("changingKey", "Changing Key", lessons: ["keySignatures.changing"],
        practice: .backing("Backings that change key", level: .changingKey, shape: .close), songs: ["sonatina"])
    static let triplets = PathStage("triplets", "Triplets", lessons: ["rhythm.triplets"],
        practice: .rhythm("Triplets among quarters and eighths", level: .triplets), songs: ["elise-2", "adieu"])
    static let arpeggios = PathStage("arpeggios", "Arpeggios", lessons: ["scalePractice.arpeggios"],
        practice: .evenScales("Arpeggios and broken chords", types: [.major, .naturalMinor], figures: [.arpeggio, .brokenChords]))
    static let offBeats = PathStage("offBeats", "Eighths and Off-Beats", lessons: ["rhythm.eighths", "rhythm.offBeats"],
        practice: .rhythm("Eighths, dots and off-beats", level: .offbeats))
    static let swing = PathStage("swing", "Playing with Swing", lessons: ["rhythm.swing", "rhythm.swingAmount"],
        practice: .rhythm("Eighths and off-beats with swing", level: .offbeats, feel: .swing))
    static let majorScales = PathStage("majorScales", "Major Scales", lessons: ["scales.steps", "scales.major", "scales.oneAccidental"],
        practice: .scales("C, G and F major", types: [.major], maxAccidentals: 1))
}

extension PathPractice {
    /// White keys anywhere, unless told otherwise.
    static func geography(_ title: String, accidentals: Bool = false, octaves: ClosedRange<Int>? = nil) -> PathPractice {
        PathPractice("geography", title) { settings in
            settings.geography = GeographySettings()
            settings.geography.includeAccidentals = accidentals
            guard let octaves else { return }
            settings.geography.octaveMode = .given
            settings.geography.lowestOctave = octaves.lowerBound
            settings.geography.highestOctave = octaves.upperBound
        }
    }

    /// With the right hand unless told otherwise, the next key lit and its finger shown.
    static func tunes(_ title: String, level: TuneLevel, hand: TuneHands = .right) -> PathPractice {
        PathPractice(TuneItem.mode, title) { settings in
            let own = settings.firstTunes
            settings.firstTunes = FirstTunesSettings()
            settings.firstTunes.level = level
            settings.firstTunes.hand = hand
            settings.firstTunes.bpm = own.bpm
            settings.firstTunes.bandVolume = own.bandVolume
            settings.firstTunes.tempoFollows = own.tempoFollows
        }
    }

    /// The keys of each chord lit, at the player's own tempo.
    static func backing(_ title: String, level: BackingLevel, shape: BackingShape = .rootPosition) -> PathPractice {
        PathPractice(BackingItem.mode, title) { settings in
            let own = settings.backing
            settings.backing = BackingSettings()
            settings.backing.level = level
            settings.backing.shape = shape
            settings.backing.bpm = own.bpm
            settings.backing.bandVolume = own.bandVolume
            settings.backing.tempoFollows = own.tempoFollows
        }
    }

    /// On the player's own touch.
    static func dynamics(_ title: String, shapings: Set<Shaping>) -> PathPractice {
        PathPractice(DynamicsItem.mode, title) { settings in settings.dynamics.shapings = shapings }
    }

    static func crossRhythms(_ title: String, rhythms: Set<CrossRhythm>) -> PathPractice {
        PathPractice(CrossRhythmItem.mode, title) { settings in settings.crossRhythm.rhythms = rhythms }
    }

    static func ornaments(_ title: String, kinds: Set<OrnamentKind> = Set(OrnamentKind.allCases)) -> PathPractice {
        PathPractice(OrnamentItem.mode, title) { settings in settings.ornaments.kinds = kinds }
    }

    static func connection(_ title: String, joinings: Set<Joining>) -> PathPractice {
        PathPractice(ConnectionItem.mode, title) { settings in settings.connection.joinings = joinings }
    }

    /// One octave up and down, over a drone as loud as the player has it.
    static func evenScales(_ title: String, types: Set<ScaleType> = [.major], maxAccidentals: Int = 1, figures: Set<RunFigure> = [.scale],
                           hands: Set<RunHands> = [.right]) -> PathPractice {
        PathPractice(ScaleRunItem.mode, title) { settings in
            let own = settings.scalePractice
            settings.scalePractice = ScalePracticeSettings()
            settings.scalePractice.types = types
            settings.scalePractice.maxAccidentals = maxAccidentals
            settings.scalePractice.figures = figures
            settings.scalePractice.hands = hands
            settings.scalePractice.showsFingers = own.showsFingers
            settings.scalePractice.droneIsOn = own.droneIsOn
            settings.scalePractice.droneVolume = own.droneVolume
        }
    }

    /// Play It Back, from its defaults: the octave above middle C, white keys, any octave.
    static func ear(_ title: String, _ change: @escaping @Sendable (inout PlayBackSettings) -> Void) -> PathPractice {
        PathPractice("playBack", title) { settings in
            settings.playBack = PlayBackSettings()
            change(&settings.playBack)
        }
    }

    /// The naturals on one staff or both, without ledger lines unless told otherwise. The first time, a few notes at a
    /// time, with names that fade.
    static func notes(_ title: String, on staff: ClefSetting, range: RangePreset = .staffOnly, isFirst: Bool = false) -> PathPractice {
        PathPractice("noteID", title) { settings in
            settings.clefSetting = staff
            settings.noteSet = isFirst ? .growing : .all
            settings.namesFade = isFirst
            settings.includeAccidentals = false
            settings.includeRareSpellings = false
            settings.acceptAnyOctave = false
            for clef in Clef.allCases { settings.setRange(range, for: clef) }
        }
    }

    /// Stacked and upward, in both clefs.
    static func intervals(_ title: String, numbers: Set<Int>) -> PathPractice {
        PathPractice("intervals", title) { settings in
            settings.intervals = IntervalSettings()
            settings.intervals.numbers = numbers
            settings.intervals.clef = .grand
        }
    }

    /// Up to two sharps or flats, in both clefs.
    static func keySignatures(_ title: String, qualities: Set<KeyQuality>, tasks: Set<KeySignatureTaskKind>) -> PathPractice {
        PathPractice("keySignatures", title) { settings in
            settings.keySignatures = KeySignatureSettings()
            settings.keySignatures.qualities = qualities
            settings.keySignatures.tasks = tasks
            settings.keySignatures.clef = .grand
        }
    }

    /// Phrases take their keys from Key Signatures and their range from Note Identification.
    static func melodies(_ title: String, clef: Clef, length: PhraseLength, maxAccidentals: Int) -> PathPractice {
        PathPractice("sightReading", title) { settings in
            settings.sightReading.clef = clef
            settings.sightReading.hands = .one
            settings.sightReading.length = length
            settings.sightReading.tempo.isOn = false
            settings.sightReading.rhythm = nil
            settings.keySignatures = KeySignatureSettings()
            settings.keySignatures.maxAccidentals = maxAccidentals
            settings.setRange(.oneLedgerLine, for: clef)
        }
    }

    /// Written for both hands, in keys with up to one sign, in quarters and halves.
    static func bothHands(_ title: String, hands: PhraseHands) -> PathPractice {
        PathPractice("sightReading", title) { settings in
            settings.sightReading.hands = hands
            settings.sightReading.length = .mixed
            settings.sightReading.tempo.isOn = false
            settings.sightReading.rhythm = .quarters
            settings.keySignatures = KeySignatureSettings()
            settings.keySignatures.maxAccidentals = 1
            for clef in [Clef.treble, .bass] { settings.setRange(.staffOnly, for: clef) }
        }
    }

    /// In 4/4 unless told otherwise, at the player's own tempo and calibration.
    static func rhythm(_ title: String, level: RhythmLevel, feel: RhythmFeel = .straight, beatsPerBar: Int = 4) -> PathPractice {
        PathPractice("rhythm", title) { settings in
            settings.rhythm.level = level
            settings.rhythm.feel = feel
            settings.rhythm.beatsPerBar = beatsPerBar
            settings.rhythm.bars = 2
        }
    }

    static func scales(_ title: String, types: Set<ScaleType>, maxAccidentals: Int) -> PathPractice {
        PathPractice("scales", title) { settings in
            settings.scales = ScaleSettings()
            settings.scales.types = types
            settings.scales.maxAccidentals = maxAccidentals
        }
    }

    /// From chord symbols, on white-key roots.
    static func chords(_ title: String, qualities: Set<ChordQuality>) -> PathPractice {
        PathPractice("chords", title) { settings in
            settings.chords = ChordSettings()
            settings.chords.qualities = qualities
            settings.chords.presentations = [.symbol]
        }
    }
    /// Notes on the staff, in both clefs, on white-key roots. (Statistics are per chord, whichever way up it is.)
    static func writtenChords(_ title: String, qualities: Set<ChordQuality>, inversions: Bool) -> PathPractice {
        PathPractice("chords", title) { settings in
            settings.chords = ChordSettings()
            settings.chords.qualities = qualities
            settings.chords.presentations = [.staff]
            settings.chords.clef = .grand
            settings.chords.inversions = inversions
        }
    }
}

extension PracticeSettings {
    /// Keeps the player's custom range for when they go back to it.
    mutating func setRange(_ preset: RangePreset, for clef: Clef) {
        setRangeSetting(RangeSetting(preset: preset, custom: rangeSetting(for: clef).custom), for: clef)
    }
}
