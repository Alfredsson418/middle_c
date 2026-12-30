/// How long the band goes on before it comes round, and what happens on the way.
public enum BandForm: String, CaseIterable, Codable, Sendable {
    /// A few chords, round and round.
    case loop
    /// Twelve bars, played twice: the second time fuller, and with other chords here and there.
    case twelveBars
    /// Eight bars, the same again, eight others, and the first once more.
    case aaba
    case verseChorus

    public var title: String {
        switch self {
        case .loop: "Short Loop"
        case .twelveBars: "12-Bar Blues"
        case .aaba: "AABA"
        case .verseChorus: "Verse & Chorus"
        }
    }

    public var explanation: String {
        switch self {
        case .loop: "The same few chords, round and round."
        case .twelveBars: "Twelve bars, twice: the second time is fuller."
        case .aaba: "Eight bars, twice, then eight that go somewhere else, and home again."
        case .verseChorus: "A quiet verse, a full chorus, a bridge, and the chorus again."
        }
    }

    /// A blues is twelve bars to begin with, so it has no shorter loop to choose.
    public static func choices(for style: BandStyle) -> [BandForm] { style == .blues ? [.twelveBars, .aaba, .verseChorus] : allCases }
}

/// A stretch of the form that belongs together.
public struct BandSection: Sendable, Equatable {
    public enum Energy: Int, Sendable, Comparable {
        case light, normal, full

        public static func < (a: Energy, b: Energy) -> Bool { a.rawValue < b.rawValue }
    }

    /// "Verse". Nil where the form is one section.
    public let title: String?
    /// Its bars in the form.
    public let bars: Range<Int>
    public let energy: Energy
}

extension BandForm {
    /// Sections as scale degrees from 1, one for each bar.
    func plan(_ type: ScaleType, _ style: BandStyle) -> [(title: String?, energy: BandSection.Energy, degrees: [Int])] {
        switch self {
        case .loop:
            return [(nil, .normal, style == .blues ? Self.twelve(type, isVaried: false) : Self.fourBars(type, style))]
        case .twelveBars:
            return [("First Time", .normal, Self.twelve(type, isVaried: false)), ("Second Time", .full, Self.twelve(type, isVaried: true))]
        case .aaba:
            let a = Self.fourBars(type, style) + Self.fourBars(type, style)
            return [("A", .light, a), ("A", .normal, a), ("B", .normal, Self.bridge(type)), ("A", .full, a)]
        case .verseChorus:
            let chorus = Self.chorus(type)
            return [("Verse", .normal, Self.fourBars(type, style) + Self.fourBars(type, style)), ("Chorus", .full, chorus),
                    ("Bridge", .light, Self.bridge(type)), ("Chorus", .full, chorus)]
        }
    }

    /// `isVaried`: to the 4 and back in the second bar, as many blues do.
    private static func twelve(_ type: ScaleType, isVaried: Bool) -> [Int] {
        // Phrygian's 5 and Lydian's 4 are diminished chords, so a neighbour stands in.
        let four = type == .lydian ? 2 : 4, five = type == .phrygian ? 2 : 5
        return [1, isVaried ? four : 1, 1, 1, four, four, 1, 1, five, four, 1, five]
    }

    private static func fourBars(_ type: ScaleType, _ style: BandStyle) -> [Int] {
        switch type {
        case .major, .majorPentatonic: style.usesTriads ? [1, 5, 6, 4] : [1, 6, 2, 5]
        case .naturalMinor, .minorPentatonic, .blues: style.usesTriads ? [1, 6, 3, 7] : [1, 4, 6, 5]
        case .harmonicMinor: style.usesTriads ? [1, 6, 4, 5] : [1, 6, 2, 5]
        case .dorian: style.usesTriads ? [1, 7, 4, 1] : [1, 4, 1, 4]
        case .phrygian: style.usesTriads ? [1, 2, 3, 2] : [1, 2, 1, 2]
        case .lydian: style.usesTriads ? [1, 2, 3, 2] : [1, 2, 1, 2]
        case .mixolydian: style.usesTriads ? [1, 7, 4, 1] : [1, 5, 7, 4]
        }
    }

    /// Starts away from home, and ends on what leads back there.
    private static func chorus(_ type: ScaleType) -> [Int] {
        switch type {
        case .major, .majorPentatonic: [4, 5, 1, 6, 4, 5, 1, 5]
        case .naturalMinor, .minorPentatonic, .blues: [6, 7, 1, 1, 6, 7, 1, 5]
        case .harmonicMinor: [6, 4, 1, 1, 6, 4, 1, 5]
        case .dorian: [4, 4, 1, 1, 3, 7, 4, 1]
        case .phrygian: [2, 3, 1, 1, 2, 3, 1, 2]
        case .lydian: [2, 2, 1, 1, 2, 5, 1, 2]
        case .mixolydian: [7, 4, 1, 1, 7, 4, 5, 1]
        }
    }

    /// Two bars to a chord, and hardly ever the first one.
    private static func bridge(_ type: ScaleType) -> [Int] {
        switch type {
        case .major, .majorPentatonic: [6, 6, 4, 4, 2, 2, 5, 5]
        case .naturalMinor, .minorPentatonic, .blues: [4, 4, 1, 1, 6, 6, 7, 7]
        case .harmonicMinor: [4, 4, 1, 1, 6, 6, 5, 5]
        case .dorian: [3, 3, 7, 7, 4, 4, 5, 5]
        case .phrygian: [4, 4, 3, 3, 6, 6, 2, 2]
        case .lydian: [6, 6, 3, 3, 5, 5, 2, 2]
        case .mixolydian: [4, 4, 7, 7, 2, 2, 5, 5]
        }
    }
}
