/// Which key a signature names: its major key or its relative minor.
public enum KeyQuality: String, CaseIterable, Codable, Sendable {
    case major, minor

    public var title: String { rawValue }
}

/// The two exercises, as chosen in settings.
public enum KeySignatureTaskKind: String, CaseIterable, Codable, Sendable {
    /// A signature alone: play the major (or minor) key's tonic, in any octave.
    case name
    /// A signature and a note with no sign: play the note as the key makes it (F on the top line in G major is
    /// F♯5), at the written pitch.
    case read

    public var title: String {
        switch self {
        case .name: "Name the Key"
        case .read: "Read in the Key"
        }
    }
}

/// Key Signatures: name the key a signature stands for, or read a note in it. Both are answered with one key.
/// Stats are keyed per signature (written as its major key) and task: `keySignatures:name-major-Eb`,
/// `keySignatures:name-minor-Eb` (C minor), `keySignatures:read-Eb`. Every note read in a key shares the key's
/// entry, so the heatmap and adaptive selection work per signature.
public struct KeySignatureItem: QuizItem {
    public enum Task: Hashable, Sendable {
        case name(KeyQuality)
        /// The pitch the note is read as in the key, and the staff it's on.
        case read(SpelledPitch, Clef)
    }

    public var key: KeySignature
    public var task: Task

    public static let statsPrefix = "keySignatures:"

    public init(key: KeySignature, task: Task) {
        self.key = key
        self.task = task
    }

    /// The staff the item is shown on: the note's for reading, nil for naming (shown on the practice clef).
    public var clef: Clef? {
        if case .read(_, let clef) = task { clef } else { nil }
    }

    /// The key named: G major, or E minor for the same signature.
    public var tonic: PitchName? {
        guard case .name(let quality) = task else { return nil }
        return quality == .major ? key.majorTonic : key.minorTonic
    }

    /// The answer: the tonic near middle C (any octave counts), or the note read.
    public var pitch: SpelledPitch {
        switch task {
        case .name: tonic!.pitch(octave: 4)
        case .read(let pitch, _): pitch
        }
    }

    /// Naming takes the tonic in any octave; reading takes the written pitch. The mode's own rule, whatever
    /// `acceptAnyOctave` says.
    public func expectation(acceptAnyOctave: Bool) -> ExpectedAnswer {
        switch task {
        case .name: .note(pitch.midiNumber, anyOctave: true)
        case .read: .note(pitch.midiNumber, anyOctave: false)
        }
    }

    /// Octave matters only when reading.
    public var octaveMatters: Bool {
        if case .read = task { true } else { false }
    }

    public var statsKey: String {
        switch task {
        case .name(let quality): Self.statsKey(key, .name, quality)
        case .read: Self.statsKey(key, .read)
        }
    }

    /// `keySignatures:name-major-Eb`, `keySignatures:read-Eb`. The signature is written as its major key.
    public static func statsKey(_ key: KeySignature, _ kind: KeySignatureTaskKind, _ quality: KeyQuality = .major) -> String {
        switch kind {
        case .name: "\(statsPrefix)name-\(quality.rawValue)-\(key.majorTonic.ascii)"
        case .read: "\(statsPrefix)read-\(key.majorTonic.ascii)"
        }
    }

    /// "G major", "E minor", "F♯5".
    public func spokenName(_ naming: OctaveNaming) -> String {
        switch task {
        case .name(let quality): "\(tonic!) \(quality.title)"
        case .read(let pitch, _): pitch.name(naming)
        }
    }

    /// What the prompt asks: "Major key?", "Play this note in G major".
    public var question: String {
        switch task {
        case .name(let quality): quality == .major ? "Major key?" : "Minor key?"
        case .read: "Play this note in \(key.majorTonic) major"
        }
    }
}

/// Key Signatures' settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct KeySignatureSettings: Codable, Sendable, Equatable {
    public var tasks: Set<KeySignatureTaskKind> = [.name, .read]
    /// Which key a signature is named as. Major first: minor keys come after the relative-minor lesson.
    public var qualities: Set<KeyQuality> = [.major]
    /// Signatures with up to this many sharps or flats (1…7). Two by default: C, G, D, F and B♭ major, the
    /// keys Scale Identification starts with.
    public var maxAccidentals = 2
    /// Staff for both exercises.
    public var clef: ClefSetting = .treble
    /// Reading asks only notes whose letter the signature changes (every F in G major). Off: every note in the
    /// key, so you also have to know which ones stay natural.
    public var alteredNotesOnly = false

    public static let accidentalRange = 1...7
    /// Staff positions a note to read may use: the staff plus one ledger line each side.
    public static let positions = -2...10

    public init() {}

    /// From most flats to most sharps, within `maxAccidentals`.
    public var signatures: [KeySignature] {
        let limit = maxAccidentals.clamped(to: Self.accidentalRange)
        return (-limit...limit).compactMap { KeySignature(fifths: $0) }
    }

    public func candidates() -> [KeySignatureItem] {
        var items: [KeySignatureItem] = []
        for key in signatures {
            if tasks.contains(.name) {
                for quality in KeyQuality.allCases where qualities.contains(quality) {
                    items.append(KeySignatureItem(key: key, task: .name(quality)))
                }
            }
            // Reading with no sharps or flats is plain Note Identification.
            guard tasks.contains(.read), key != .none else { continue }
            for clef in clef.clefs {
                for position in Self.positions {
                    let pitch = key.pitch(atStaffPosition: position, clef: clef)
                    if alteredNotesOnly && pitch.accidental == .natural { continue }
                    items.append(KeySignatureItem(key: key, task: .read(pitch, clef)))
                }
            }
        }
        return items
    }

    private enum CodingKeys: String, CodingKey { case tasks, qualities, maxAccidentals, clef, alteredNotesOnly }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = KeySignatureSettings()
        let tasks = (try? c.decodeIfPresent([String].self, forKey: .tasks))?.compactMap(KeySignatureTaskKind.init(rawValue:))
        self.tasks = tasks.flatMap { $0.isEmpty ? nil : Set($0) } ?? d.tasks
        let qualities = (try? c.decodeIfPresent([String].self, forKey: .qualities))?.compactMap(KeyQuality.init(rawValue:))
        self.qualities = qualities.flatMap { $0.isEmpty ? nil : Set($0) } ?? d.qualities
        maxAccidentals = ((try? c.decodeIfPresent(Int.self, forKey: .maxAccidentals)) ?? d.maxAccidentals)
            .clamped(to: Self.accidentalRange)
        clef = (try? c.decodeIfPresent(ClefSetting.self, forKey: .clef)) ?? d.clef
        alteredNotesOnly = (try? c.decodeIfPresent(Bool.self, forKey: .alteredNotesOnly)) ?? d.alteredNotesOnly
    }
}
