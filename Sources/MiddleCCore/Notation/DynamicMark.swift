/// How strong music is meant to be from a place on: a letter, or a wedge to somewhere.
public struct DynamicMark: Sendable, Hashable {
    public enum Level: String, CaseIterable, Sendable {
        case ppp, pp, p, mp, mf, f, ff, fff

        /// Roughly, from soft (0) to strong (1).
        public var amount: Double { Double(Self.allCases.firstIndex(of: self)!) / Double(Self.allCases.count - 1) }
    }

    public enum Kind: Sendable, Hashable {
        case level(Level)
        /// Up to a tick, which isn't part of it.
        case louder(until: Int)
        case softer(until: Int)
    }

    /// Where it begins.
    public var tick: Int
    public var kind: Kind

    public init(tick: Int, _ kind: Kind) {
        self.tick = tick
        self.kind = kind
    }

    /// Of a wedge.
    public var end: Int? {
        switch kind {
        case .level: nil
        case .louder(let end), .softer(let end): end
        }
    }
}

extension Score {
    /// Marks from text, as in `IncludedSong`: `1p` is soft from bar 1, `9:2f` strong from the second beat of bar 9, and `5<7:3` louder from
    /// bar 5 to the third beat of bar 7. Bars are numbered as printed, so a pickup is bar 0. Nil if some of it can't be read.
    static func dynamics(from text: String, barLines: [Int], ticksPerBeat: Int, hasPickup: Bool) -> [DynamicMark]? {
        func tick(_ text: some StringProtocol) -> Int? {
            let parts = text.split(separator: ":", omittingEmptySubsequences: false)
            guard parts.count <= 2, let number = Int(parts[0]), let beat = parts.count == 2 ? Double(parts[1]) : 1, beat >= 1 else { return nil }
            let bar = hasPickup ? number : number - 1
            guard barLines.indices.contains(bar) else { return nil }
            let tick = barLines[bar] + Int(((beat - 1) * Double(ticksPerBeat)).rounded())
            return tick <= (bar + 1 < barLines.count ? barLines[bar + 1] : barLines[bar]) ? tick : nil
        }
        var marks: [DynamicMark] = []
        for word in text.split(whereSeparator: \.isWhitespace) {
            if let sign = word.firstIndex(where: { $0 == "<" || $0 == ">" }) {
                guard let from = tick(word[..<sign]), let to = tick(word[word.index(after: sign)...]), from < to else { return nil }
                marks.append(DynamicMark(tick: from, word[sign] == "<" ? .louder(until: to) : .softer(until: to)))
            } else {
                guard let start = word.firstIndex(where: \.isLetter), let level = DynamicMark.Level(rawValue: String(word[start...])),
                      let from = tick(word[..<start]), from < barLines.last! else { return nil }
                marks.append(DynamicMark(tick: from, .level(level)))
            }
        }
        return marks
    }
}
