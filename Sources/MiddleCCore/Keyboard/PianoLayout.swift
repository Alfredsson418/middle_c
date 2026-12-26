/// Horizontal layout of a piano keyboard, in units of one white-key width. Drawing and hit-testing
/// scale it to points.
public struct PianoLayout: Sendable, Equatable {
    public struct Key: Sendable, Hashable, Identifiable {
        public let midi: UInt8
        public let isBlack: Bool
        /// Left edge, in white-key widths from the keyboard's left edge.
        public let x: Double
        public let width: Double
        public var id: UInt8 { midi }
    }

    public static let blackKeyWidth = 0.58
    /// Black keys cover this fraction of the keyboard's height. Shared by drawing and hit-testing.
    public static let blackKeyHeightFraction = 0.62
    /// Real pianos don't centre black keys on the gaps: C♯/D♯ and F♯/G♯/A♯ spread outward within their
    /// groups. Small offsets in white-key widths, by pitch class.
    static let blackKeyOffsets: [Int: Double] = [1: -0.06, 3: 0.06, 6: -0.08, 8: 0, 10: 0.08]

    /// Expanded so it starts and ends on white keys.
    public let range: ClosedRange<Int>
    public let whiteKeyCount: Int
    /// White keys first, then black keys: the order to draw them in.
    public let keys: [Key]

    public init(range requested: ClosedRange<Int>) {
        var low = max(0, requested.lowerBound)
        var high = min(127, requested.upperBound)
        if Self.isBlack(low) { low -= 1 }
        if Self.isBlack(high) { high += 1 }
        range = low...high

        var white: [Key] = []
        var black: [Key] = []
        var whiteIndex = 0
        for midi in range {
            if Self.isBlack(midi) {
                let center = Double(whiteIndex) + (Self.blackKeyOffsets[midi % 12] ?? 0)
                black.append(Key(midi: UInt8(midi), isBlack: true,
                                 x: center - Self.blackKeyWidth / 2, width: Self.blackKeyWidth))
            } else {
                white.append(Key(midi: UInt8(midi), isBlack: false, x: Double(whiteIndex), width: 1))
                whiteIndex += 1
            }
        }
        whiteKeyCount = whiteIndex
        keys = white + black
    }

    public static func isBlack(_ midi: Int) -> Bool {
        [1, 3, 6, 8, 10].contains(((midi % 12) + 12) % 12)
    }

    /// The key at a point in white-key units, where `yFraction` is 0 at the top of the keys and 1 at the
    /// bottom. Black keys cover the top `blackKeyHeight` fraction, and they win over white keys there.
    public func key(atX x: Double, yFraction: Double, blackKeyHeight: Double) -> UInt8? {
        if yFraction <= blackKeyHeight,
           let black = keys.last(where: { $0.isBlack && x >= $0.x && x < $0.x + $0.width }) {
            return black.midi
        }
        return keys.first { !$0.isBlack && x >= $0.x && x < $0.x + 1 }?.midi
    }
}

extension PianoLayout {
    /// A tight range for an illustration: from the lowest to the highest of `keys`, one white key beyond each
    /// end, widened (alternately up and down) to at least `minimumWhiteKeys`, inside the 88 keys. Starts and
    /// ends on white keys.
    public static func snugRange(around keys: Set<Int>, minimumWhiteKeys: Int = 10) -> ClosedRange<Int> {
        guard var low = keys.min(), var high = keys.max() else { return 60...76 }
        low = max(21, low)
        high = min(108, max(low, high))
        if isBlack(low) { low -= 1 }
        if isBlack(high) { high += 1 }
        func whiteBelow(_ key: Int) -> Int? {
            var key = key - 1
            while key >= 21, isBlack(key) { key -= 1 }
            return key >= 21 ? key : nil
        }
        func whiteAbove(_ key: Int) -> Int? {
            var key = key + 1
            while key <= 108, isBlack(key) { key += 1 }
            return key <= 108 ? key : nil
        }
        if let below = whiteBelow(low) { low = below }
        if let above = whiteAbove(high) { high = above }
        var upNext = true
        while (low...high).filter({ !isBlack($0) }).count < minimumWhiteKeys {
            let above = whiteAbove(high), below = whiteBelow(low)
            if upNext, let above { high = above } else if let below { low = below } else if let above { high = above } else { break }
            upNext.toggle()
        }
        return low...high
    }

    /// A display range covering all of `ranges`, widened to whole octaves (C to B), at least `minimumOctaves`
    /// wide, and inside the 88 keys.
    public static func displayRange(covering ranges: [ClosedRange<Int>], minimumOctaves: Int = 3) -> ClosedRange<Int> {
        let low = ranges.map(\.lowerBound).min() ?? 48
        let high = ranges.map(\.upperBound).max() ?? 83
        var start = low - ((low % 12) + 12) % 12          // down to C
        var end = high + (11 - ((high % 12) + 12) % 12)   // up to B
        while (end - start + 1) / 12 < minimumOctaves {
            if start - 12 >= 21 { start -= 12 } else { end += 12 }
        }
        return max(21, start)...min(108, end)
    }
}
