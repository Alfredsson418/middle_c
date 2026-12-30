/// How long the band goes on before it comes round, and what happens on the way.
public enum BandForm: String, CaseIterable, Codable, Sendable {
    /// A few chords, round and round.
    case loop
    /// Twelve bars, played twice: the second time fuller, and with other chords here and there.
    case twelveBars
    /// Eight bars, the same again, eight others, and the first once more.
    case aaba
    case verseChorus
    /// The player's own chords, round and round.
    case own
    /// No chords at all: the band goes along with the player's.
    case follow

    public var title: String {
        switch self {
        case .loop: "Short Loop"
        case .twelveBars: "12-Bar Blues"
        case .aaba: "AABA"
        case .verseChorus: "Verse & Chorus"
        case .own: "My Chords"
        case .follow: "Follow Me"
        }
    }

    public var explanation: String {
        switch self {
        case .loop: "The same few chords, round and round."
        case .twelveBars: "Twelve bars, twice: the second time is fuller."
        case .aaba: "Eight bars, twice, then eight that go somewhere else, and home again."
        case .verseChorus: "A quiet verse, a full chorus, a bridge, and the chorus again."
        case .own: "A chord of your choice for each bar."
        case .follow: "Play any chords, whenever you like. The bass goes along."
        }
    }

    /// A blues is twelve bars to begin with, so it has no shorter loop to choose.
    public static func choices(for style: BandStyle) -> [BandForm] { style == .blues ? [.twelveBars, .aaba, .verseChorus, .own, .follow] : allCases }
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
    func plan(_ type: ScaleType, _ style: BandStyle, variation: Int = 0, own: [Int]) -> [(title: String?, energy: BandSection.Energy, degrees: [Int])] {
        switch self {
        case .loop:
            return [(nil, .normal, style == .blues ? Self.twelve(type, variation, isVaried: false) : Self.fourBars(type, style, variation))]
        case .follow:
            // Only for the drums, which end every eight bars with a fill.
            return Array(repeating: (nil, .normal, Array(repeating: 1, count: 8)), count: 2)
        case .own:
            return [(nil, .normal, own)]
        case .twelveBars:
            return [("First Time", .normal, Self.twelve(type, variation, isVaried: false)), ("Second Time", .full, Self.twelve(type, variation, isVaried: true))]
        case .aaba:
            let a = Self.fourBars(type, style, variation) + Self.fourBars(type, style, variation)
            return [("A", .light, a), ("A", .normal, a), ("B", .normal, Self.bridge(type)), ("A", .full, a)]
        case .verseChorus:
            let chorus = Self.chorus(type)
            return [("Verse", .normal, Self.fourBars(type, style, variation) + Self.fourBars(type, style, variation)), ("Chorus", .full, chorus),
                    ("Bridge", .light, Self.bridge(type)), ("Chorus", .full, chorus)]
        }
    }

    /// `isVaried`: to the 4 and back in the second bar, as many blues do.
    private static func twelve(_ type: ScaleType, _ variation: Int, isVaried: Bool) -> [Int] {
        // Phrygian's 5 and Lydian's 4 are diminished chords, so a neighbour stands in.
        let four = type == .lydian ? 2 : 4, five = type == .phrygian ? 2 : 5
        let ending = [[five, four, 1, five], [five, four, 1, 1], [five, five, 1, five], [five, four, 1, four]][variation % 4]
        return [1, isVaried || variation % 2 == 1 ? four : 1, 1, 1, four, four, 1, 1] + ending
    }

    /// The first is the usual one.
    private static func fourBars(_ type: ScaleType, _ style: BandStyle, _ variation: Int) -> [Int] {
        let all: [[Int]] = switch (type, style.usesTriads) {
        case (.major, true), (.majorPentatonic, true): [[1, 5, 6, 4], [1, 6, 4, 5], [6, 4, 1, 5], [1, 4, 6, 5]]
        case (.major, false), (.majorPentatonic, false): [[1, 6, 2, 5], [2, 5, 1, 6], [4, 3, 2, 1], [1, 4, 3, 6]]
        case (.naturalMinor, true), (.minorPentatonic, true), (.blues, true): [[1, 6, 3, 7], [1, 7, 6, 7], [1, 4, 6, 5], [6, 7, 1, 1]]
        case (.naturalMinor, false), (.minorPentatonic, false), (.blues, false): [[1, 4, 6, 5], [6, 5, 1, 1], [1, 3, 4, 5], [4, 1, 6, 5]]
        case (.harmonicMinor, true): [[1, 6, 4, 5], [1, 4, 1, 5], [1, 1, 4, 5], [6, 4, 1, 5]]
        case (.harmonicMinor, false): [[1, 6, 2, 5], [1, 4, 2, 5], [1, 4, 6, 5], [6, 5, 1, 1]]
        case (.melodicMinor, _): [[1, 4, 5, 1], [1, 2, 5, 1], [1, 4, 1, 5], [1, 5, 4, 5]]
        case (.dorian, true): [[1, 7, 4, 1], [1, 4, 1, 4], [1, 3, 7, 4], [1, 2, 3, 4]]
        case (.dorian, false): [[1, 4, 1, 4], [1, 2, 3, 2], [1, 3, 4, 1], [2, 1, 4, 1]]
        case (.phrygian, true): [[1, 2, 3, 2], [1, 2, 1, 2], [1, 7, 2, 1], [1, 6, 2, 1]]
        case (.phrygian, false): [[1, 2, 1, 2], [1, 3, 2, 1], [1, 7, 2, 1], [6, 2, 1, 1]]
        case (.lydian, true): [[1, 2, 3, 2], [1, 2, 1, 2], [1, 2, 6, 2], [1, 5, 2, 1]]
        case (.lydian, false): [[1, 2, 1, 2], [1, 7, 2, 1], [1, 3, 2, 1], [6, 2, 1, 1]]
        case (.mixolydian, true): [[1, 7, 4, 1], [1, 4, 7, 4], [1, 5, 7, 4], [1, 7, 1, 4]]
        case (.mixolydian, false): [[1, 5, 7, 4], [1, 7, 1, 7], [1, 4, 1, 7], [1, 2, 7, 1]]
        }
        return all[variation % all.count]
    }

    /// Starts away from home, and ends on what leads back there.
    private static func chorus(_ type: ScaleType) -> [Int] {
        switch type {
        case .major, .majorPentatonic: [4, 5, 1, 6, 4, 5, 1, 5]
        case .naturalMinor, .minorPentatonic, .blues: [6, 7, 1, 1, 6, 7, 1, 5]
        case .harmonicMinor: [6, 4, 1, 1, 6, 4, 1, 5]
        case .melodicMinor: [4, 5, 1, 1, 4, 5, 1, 5]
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
        case .melodicMinor: [4, 4, 1, 1, 2, 2, 5, 5]
        case .dorian: [3, 3, 7, 7, 4, 4, 5, 5]
        case .phrygian: [4, 4, 3, 3, 6, 6, 2, 2]
        case .lydian: [6, 6, 3, 3, 5, 5, 2, 2]
        case .mixolydian: [4, 4, 7, 7, 2, 2, 5, 5]
        }
    }
}
