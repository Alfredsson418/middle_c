extension LearningPath {
    /// In the order they're shown: the shared start, then the paths for different kinds of player.
    public static let all = [firstSteps, producing]

    public static func stage(id: String) -> PathStage? { all.lazy.flatMap(\.stages).first { $0.id == id } }

    /// What every other path builds on.
    public static let firstSteps = LearningPath(
        id: "firstSteps", title: "First Steps", summary: "The keys, the staff and the beat. Start here if you’re new to the piano.",
        stages: [
            PathStage("keys", "Finding Your Way on the Keys", lessons: ["geography.groups", "geography.cAndF"],
                      practice: .geography("White keys")),
            PathStage("bassClef", "The Staff and the Bass Clef", lessons: ["noteID.staff", "noteID.bassClef"],
                      practice: .notes("Notes on the bass staff", clef: .bass)),
            PathStage("trebleClef", "The Treble Clef", lessons: ["noteID.trebleClef"],
                      practice: .notes("Notes on the treble staff", clef: .treble)),
            PathStage("beats", "Beats and Bars", lessons: ["rhythm.beats", "rhythm.bars"],
                      practice: .rhythm("Quarters and halves", level: .quarters)),
            PathStage("accidentals", "Sharps and Flats", lessons: ["geography.blackKeys", "noteID.sharpsAndFlats"],
                      practice: .geography("All keys", accidentals: true)),
        ])

    /// For making music in a DAW: keys, chords and rhythm on the grid; little staff reading.
    public static let producing = LearningPath(
        id: "producing", title: "Producing", summary: "Build chords and melodies in a key, and place them on the grid.",
        stages: [
            PathStage("octaves", "Octaves and Semitones", lessons: ["geography.octaves", "intervals.counting"],
                      practice: .geography("White keys in two octaves", octaves: 3...4)),
            PathStage("offBeats", "Eighths and Off-Beats", lessons: ["rhythm.eighths", "rhythm.offBeats"],
                      practice: .rhythm("Eighths, dots and off-beats", level: .offbeats)),
            PathStage("majorScales", "Major Scales", lessons: ["scales.steps", "scales.major", "scales.oneAccidental"],
                      practice: .scales("C, G and F major", types: [.major], maxAccidentals: 1)),
            PathStage("byEar", "Finding Notes by Ear", lessons: ["playBack.highLow", "playBack.stepsFromC"],
                      practice: PathPractice("playBack", "White keys by ear") { $0.playBack = PlayBackSettings() }),
            PathStage("triads", "Major and Minor Chords", lessons: ["intervals.small", "chords.triads", "chords.majorMinor"],
                      practice: .chords("Major and minor chords", qualities: [.major, .minor])),
            PathStage("grid", "Rhythm on the Grid", lessons: ["rhythm.sixteenths", "rhythm.grid"],
                      practice: .rhythm("Sixteenths", level: .sixteenths)),
            PathStage("minorKeys", "Keys and Minor Scales", lessons: ["keySignatures.what", "scales.minor"],
                      practice: .scales("Major and minor scales", types: [.major, .naturalMinor], maxAccidentals: 1)),
            PathStage("chordsInKey", "Chords in a Key", lessons: ["chords.dimAug", "chords.inKey"],
                      practice: .chords("Major, minor and diminished chords", qualities: [.major, .minor, .diminished])),
            PathStage("sevenths", "Inversions and Seventh Chords", lessons: ["chords.inversions", "chords.sevenths"],
                      practice: .chords("Seventh chords", qualities: [.dominant7, .major7, .minor7])),
            PathStage("producingScales", "Scales for Producing",
                      lessons: ["scales.pentatonic", "scales.blues", "scales.modes", "scales.using"],
                      practice: .scales("Pentatonic scales", types: [.majorPentatonic, .minorPentatonic], maxAccidentals: 1)),
        ])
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

    /// The naturals on one staff, without ledger lines.
    static func notes(_ title: String, clef: Clef) -> PathPractice {
        PathPractice("noteID", title) { settings in
            settings.clefSetting = clef == .bass ? .bass : .treble
            settings.noteSet = .all
            settings.includeAccidentals = false
            settings.includeRareSpellings = false
            settings.acceptAnyOctave = false
            settings.setRangeSetting(RangeSetting(preset: .staffOnly, custom: settings.rangeSetting(for: clef).custom), for: clef)
        }
    }

    /// In 4/4, at the player's own tempo and calibration.
    static func rhythm(_ title: String, level: RhythmLevel) -> PathPractice {
        PathPractice("rhythm", title) { settings in
            settings.rhythm.level = level
            settings.rhythm.beatsPerBar = 4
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
}
