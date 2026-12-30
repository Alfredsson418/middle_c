/// Help on the Jam page. Each can be left out, down to playing by ear alone.
public enum JamHint: String, CaseIterable, Codable, Sendable {
    case scaleNotes, keyMarks, outsideNotes, chart, chordNotes, phraseKeys

    public var title: String {
        switch self {
        case .scaleNotes: "Notes that fit"
        case .keyMarks: "Dots on the keyboard"
        case .outsideNotes: "Notes outside the scale"
        case .chart: "The band’s chords"
        case .chordNotes: "Notes of the chord"
        case .phraseKeys: "Keys in Call & Response"
        }
    }

    public var explanation: String {
        switch self {
        case .scaleNotes: "The notes of the scale, above the chords."
        case .keyMarks: "Which keys are in the scale and in the chord."
        case .outsideNotes: "Turns orange when you play one."
        case .chart: "The chart, with the chord being played."
        case .chordNotes: "Their names, when the chords are yours."
        case .phraseKeys: "The first key of a phrase, and all of them when it’s been hard."
        }
    }
}

/// The Jam page: which scale, and with what band. Hand-written decoding with defaults, like `PracticeSettings`.
public struct JamSettings: Codable, Sendable, Equatable {
    /// Always one that can be written: change it with `choose`.
    public private(set) var scale = Scale(tonic: PitchName(letter: .a), type: .minorPentatonic)
    public var band = BandSettings()
    /// While the band rests. Which notes, and how loud, is as in Scale Practice.
    public var droneIsOn = false
    public var hints = Set(JamHint.allCases)

    public init() {}

    /// The tonics to choose from, up the keyboard from C.
    public var tonics: [PitchName] {
        Scale.tonics(for: scale.type).sorted { ($0.pitchClass, $0.accidental.rawValue) < ($1.pitchClass, $1.accidental.rawValue) }
    }

    public mutating func choose(_ new: Scale) {
        if Scale.tonics(for: new.type).contains(new.tonic) { scale = new }
    }

    /// Another kind of scale from the same key, spelled another way if it has to be.
    public mutating func choose(_ type: ScaleType) {
        let tonics = Scale.tonics(for: type)
        guard let tonic = tonics.first(where: { $0 == scale.tonic }) ?? tonics.first(where: { $0.pitchClass == scale.tonic.pitchClass }) else { return }
        scale = Scale(tonic: tonic, type: type)
    }

    /// The same kind of scale from another key, not the ones with the most sharps and flats.
    public mutating func chooseAnotherKey(using rng: inout some RandomNumberGenerator) {
        let others = Scale.tonics(for: scale.type).map { Scale(tonic: $0, type: scale.type) }
            .filter { $0.tonic.pitchClass != scale.tonic.pitchClass && abs($0.accidentalCount) <= 5 }
        if let other = others.randomElement(using: &rng) { scale = other }
    }

    private enum CodingKeys: String, CodingKey { case tonic, type, band, droneIsOn, hints }

    public func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(scale.tonic.ascii, forKey: .tonic)
        try c.encode(scale.type, forKey: .type)
        try c.encode(band, forKey: .band)
        try c.encode(droneIsOn, forKey: .droneIsOn)
        try c.encode(hints.map(\.rawValue).sorted(), forKey: .hints)
    }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = JamSettings()
        if let tonic = (try? c.decodeIfPresent(String.self, forKey: .tonic)).flatMap(PitchName.init),
           let type = try? c.decodeIfPresent(ScaleType.self, forKey: .type) { choose(Scale(tonic: tonic, type: type)) }
        band = (try? c.decodeIfPresent(BandSettings.self, forKey: .band)) ?? d.band
        droneIsOn = (try? c.decodeIfPresent(Bool.self, forKey: .droneIsOn)) ?? d.droneIsOn
        // One by one, so a hint this version doesn't know leaves the others alone.
        hints = (try? c.decodeIfPresent([String].self, forKey: .hints)).map { Set($0.compactMap(JamHint.init)) } ?? d.hints
    }

    /// The band was a part of Scale Practice at first: what was set up there comes along.
    struct Earlier: Decodable { var band: BandSettings? }

    init(_ earlier: Earlier?) {
        if let band = earlier?.band { self.band = band }
    }
}
