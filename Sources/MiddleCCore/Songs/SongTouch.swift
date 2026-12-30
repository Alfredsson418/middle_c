/// How strong the notes of a song were, once through: whether the top line stood out, whether the music went anywhere, and
/// whether the signs on the page could be heard. It describes, and leaves the judging to the player: how to play a piece is theirs.
public struct SongTouch: Sendable, Equatable {
    public struct Note: Sendable, Equatable {
        public let tick: Int
        /// 0 is softly and 1 strongly, for this player.
        public let level: Double
        /// The highest note of the upper staff, or of the only hand that played.
        public let isTop: Bool
    }

    public struct Comment: Sendable, Equatable {
        public let text: String
        /// Something that came out well, not something to try.
        public let isGood: Bool
    }

    public let notes: [Note]
    public let comments: [Comment]
    /// Of the signs on the page; nil without any that could be judged.
    public let signs: (heard: Int, all: Int)?

    public static func == (a: SongTouch, b: SongTouch) -> Bool { a.notes == b.notes && a.comments == b.comments }

    /// `velocities`: for each moment of the passage, by key. Nil when too little was played to say anything about.
    public init?(_ passage: SongPassage, velocities: [Int: [Int: Int]], range: TouchRange) {
        let score = passage.score
        var notes: [Note] = [], balance: [Balance.Note] = []
        for (index, moment) in passage.moments.enumerated() {
            guard let played = velocities[index] else { continue }
            let upper = zip(moment.keys, moment.notes).filter { _, refs in refs.contains { score.events[$0.event].staff == 0 } }.map(\.0)
            let top = passage.hands == .left ? moment.keys.max() : upper.max()
            for key in moment.keys.sorted() {
                guard let velocity = played[key] else { continue }
                let level = range.level(velocity)
                notes.append(Note(tick: moment.tick, level: level, isTop: key == top))
                balance.append(Balance.Note(level: level, moment: index, isMelody: key == top))
            }
        }
        guard notes.count >= Self.least else { return nil }
        self.notes = notes
        if Set(velocities.values.flatMap(\.values)).count == 1 {
            comments = [Comment(text: "Every note was equally strong. If they always are, your keyboard may not sense how hard you press.", isGood: false)]
            signs = nil
            return
        }
        let between = Balance(balance), voices = between.shared >= 3 ? [Self.comment(on: between)] : []
        let (onSigns, heard, all) = Self.commentsOnSigns(of: passage, notes)
        signs = all > 0 ? (heard, all) : nil
        comments = onSigns + voices + (onSigns.isEmpty ? [Self.commentOnShape(of: passage, notes)].compactMap(\.self) : [])
    }

    private static let least = 6
    /// Less than this between two places, and it's the same strength to the ear.
    private static let audible = 0.1

    private static func mean(_ notes: [Note]) -> Double? { notes.isEmpty ? nil : notes.reduce(0) { $0 + $1.level } / Double(notes.count) }

    /// The top line's strength, or the rest's, bar by bar: places along the score in bars, counted from the first.
    public func line(top: Bool, in score: Score) -> [(bar: Double, level: Double)] {
        // A few bars are shown note by note.
        let isShort = Set(notes.map { score.bar(atTick: $0.tick) }).count <= 4
        let groups = Dictionary(grouping: notes.filter { $0.isTop == top }) { isShort ? $0.tick : score.barLines[score.bar(atTick: $0.tick)] }
        return groups.sorted { $0.key < $1.key }.map { tick, notes in (score.position(ofTick: tick) + (isShort ? 0 : 0.5), Self.mean(notes)!) }
    }

    // MARK: In words

    private static func comment(on balance: Balance) -> Comment {
        switch balance.difference {
        case Balance.clear...: Comment(text: "The top line stood out over the rest.", isGood: true)
        case 0.08..<Balance.clear: Comment(text: "The top line was a little stronger than the rest. If it’s the melody, let the rest go further back.", isGood: false)
        case ..<(-0.08): Comment(text: "The lower notes were stronger than the top line. That’s right if they have the melody; if not, play them lighter.", isGood: false)
        default: Comment(text: "The top line and the rest were about as strong. If it’s the melody, play the rest lighter.", isGood: false)
        }
    }

    /// Without signs to go by: whether it went anywhere.
    private static func commentOnShape(of passage: SongPassage, _ notes: [Note]) -> Comment? {
        let score = passage.score
        let bars = Dictionary(grouping: notes) { score.bar(atTick: $0.tick) }.compactMapValues(mean)
        guard bars.count >= 4, let soft = bars.min(by: { ($0.value, $0.key) < ($1.value, $1.key) }), let strong = bars.max(by: { ($0.value, -$0.key) < ($1.value, -$1.key) }) else { return nil }
        guard strong.value - soft.value >= 0.15 else {
            return Comment(text: "Every bar was about as strong. Choose the place it all leads to, and let it grow until there.", isGood: false)
        }
        return Comment(text: "Strongest in bar \(score.number(ofBar: strong.key)), softest in bar \(score.number(ofBar: soft.key)). Is that where you want them?", isGood: true)
    }

    /// Letters are compared with the one before, as only the difference can be heard; wedges, their beginning with their end.
    private static func commentsOnSigns(of passage: SongPassage, _ notes: [Note]) -> (comments: [Comment], heard: Int, all: Int) {
        let score = passage.score, last = score.barLines[passage.bars.upperBound]
        func place(_ tick: Int) -> String { "bar \(score.number(ofBar: score.bar(atTick: tick)))" }
        var heard = 0, missed: [String] = []
        // A letter is judged on the bars right after it, up to the next sign: what comes later has a shape of its own.
        let marks = score.dynamics.sorted { $0.tick < $1.tick }
        var before: (level: DynamicMark.Level, mean: Double)?
        for (index, mark) in marks.enumerated() where mark.tick < last {
            switch mark.kind {
            case .level(let level):
                let next = marks[(index + 1)...].first { $0.tick > mark.tick }?.tick ?? last
                let end = min(next, mark.tick + 4 * score.ticksPerBar, last)
                let here = notes.filter { (mark.tick..<end).contains($0.tick) }
                guard here.count >= 3, let mean = mean(here) else { continue }
                if let before, before.level != level {
                    let isLouder = level.amount > before.level.amount
                    if (mean - before.mean) * (isLouder ? 1 : -1) >= audible { heard += 1 } else {
                        missed.append("The \(level.rawValue) in \(place(mark.tick)) wasn’t \(isLouder ? "stronger" : "softer") than the \(before.level.rawValue) before it.")
                    }
                }
                before = (level, mean)
            case .louder(let end), .softer(let end):
                let here = notes.filter { (mark.tick..<end).contains($0.tick) }, ticks = Set(here.map(\.tick)).sorted()
                guard ticks.count >= 4 else { continue }
                let third = max(1, ticks.count / 3)
                guard let first = mean(here.filter { $0.tick <= ticks[third - 1] }), let end = mean(here.filter { $0.tick >= ticks[ticks.count - third] }) else { continue }
                let isLouder = if case .louder = mark.kind { true } else { false }
                if (end - first) * (isLouder ? 1 : -1) >= audible { heard += 1 } else {
                    missed.append("The wedge in \(place(mark.tick)) means \(isLouder ? "louder: start it softer" : "softer: let the end go further back").")
                }
            }
        }
        let all = heard + missed.count
        guard all > 0 else { return ([], 0, 0) }
        if missed.isEmpty { return ([Comment(text: heard == 1 ? "The sign on the page could be heard." : "All \(heard) signs on the page could be heard.", isGood: true)], heard, all) }
        // Two at a time are enough to work on.
        return ((heard > 0 ? [Comment(text: "\(heard) of \(all) signs on the page could be heard.", isGood: true)] : [])
            + missed.prefix(2).map { Comment(text: $0, isGood: false) }, heard, all)
    }
}

extension Score {
    /// As printed: a pickup is bar 0.
    public func number(ofBar bar: Int) -> Int { bar + (hasPickup ? 0 : 1) }

    /// In bars from the beginning, with parts of one.
    public func position(ofTick tick: Int) -> Double {
        let bar = min(bar(atTick: tick), barCount - 1)
        return Double(bar) + Double(tick - barLines[bar]) / Double(barLines[bar + 1] - barLines[bar])
    }
}
