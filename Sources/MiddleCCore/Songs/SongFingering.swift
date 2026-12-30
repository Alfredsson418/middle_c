/// Fingers for a whole piece: those written in it, and suggestions for the rest.
///
/// A suggestion is the sequence with the least effort, where effort is stretching, crossing, moving the hand and putting a short finger
/// on a black key. That suits an average hand, and knows nothing about how a passage should sound, so call it a suggestion wherever it's shown.
/// The upper staff is taken to be the right hand's.
public struct SongFingering: Sendable, Equatable {
    /// A finger for every key that goes down, by the note that's written for it.
    public let fingers: [SongPassage.NoteRef: Int]
    /// The ones worth writing down: where the hand moves, and those that the piece has itself. In between, the next key gets the next finger.
    public let shown: [SongPassage.NoteRef: Int]

    public init(_ score: Score) {
        var fingers: [SongPassage.NoteRef: Int] = [:], shown: [SongPassage.NoteRef: Int] = [:]
        for staff in score.clefs.indices {
            let hands: SongHands = score.clefs.count == 1 ? .both : staff == 0 ? .right : .left
            let isLeft = score.clefs.count == 1 ? score.clefs[0] == .bass : staff == 1
            let hand = Hand(SongPassage(score, hands: hands), isLeft: isLeft)
            fingers.merge(hand.fingers) { $1 }
            shown.merge(hand.shown) { $1 }
        }
        self.fingers = fingers
        self.shown = shown
    }

    // MARK: Effort

    /// How far apart two fingers are at rest, comfortably and at most, in half steps from the lower to the higher one (as a right hand;
    /// less than nothing means crossed).
    private struct Reach {
        let rest: ClosedRange<Int>, comfortable: ClosedRange<Int>, possible: ClosedRange<Int>
    }

    /// By lower and higher finger.
    private static let reaches: [[Int]: Reach] = [
        [1, 2]: Reach(rest: 1...5, comfortable: -3...8, possible: -5...11),
        [1, 3]: Reach(rest: 3...7, comfortable: -2...10, possible: -4...12),
        [1, 4]: Reach(rest: 5...9, comfortable: -2...12, possible: -3...14),
        [1, 5]: Reach(rest: 7...12, comfortable: 3...13, possible: 1...16),
        [2, 3]: Reach(rest: 1...2, comfortable: 1...3, possible: 1...5),
        [2, 4]: Reach(rest: 3...4, comfortable: 2...5, possible: 2...7),
        [2, 5]: Reach(rest: 5...7, comfortable: 3...9, possible: 2...11),
        [3, 4]: Reach(rest: 1...2, comfortable: 1...3, possible: 1...4),
        [3, 5]: Reach(rest: 3...4, comfortable: 2...5, possible: 2...7),
        [4, 5]: Reach(rest: 1...2, comfortable: 1...3, possible: 1...5),
    ]

    /// Two fingers on two keys, `distance` half steps from the lower finger to the higher.
    static func stretch(_ lower: Int, _ higher: Int, distance: Int) -> Double {
        guard let reach = reaches[[lower, higher]] else { return 0 }
        func outside(_ range: ClosedRange<Int>) -> Double { Double(max(0, range.lowerBound - distance, distance - range.upperBound)) }
        return (lower == 1 ? 0.4 : 0.8) * outside(reach.rest) + 1.5 * outside(reach.comfortable) + 8 * outside(reach.possible)
    }

    /// Also for keys mirrored for the left hand, which are below zero.
    private static func isBlack(_ key: Int) -> Bool { [1, 3, 6, 8, 10].contains(abs(key) % 12) }

    // MARK: One hand

    private struct Hand {
        /// What the hand holds at one moment, from the thumb's side: keys that go down now, and those still held.
        private struct Moment {
            var tick: Int
            /// Mirrored for the left hand, so that a higher finger is always on a higher number.
            var keys: [Int]
            var isNew: [Bool]
            var refs: [SongPassage.NoteRef?]
            var written: [Int?]
            /// Ticks since the last note ended: time for the hand to move.
            var rest: Int
        }

        private(set) var fingers: [SongPassage.NoteRef: Int] = [:]
        private(set) var shown: [SongPassage.NoteRef: Int] = [:]

        /// Beyond a move the hand has to make anyway, the exact fingers before it matter little.
        private static let mostForMoving = 9.0

        init(_ passage: SongPassage, isLeft: Bool) {
            let moments = Self.moments(passage, isLeft: isLeft)
            guard !moments.isEmpty else { return }
            let choices = moments.map(Self.choices)
            var costs = choices[0].map { Self.effort(moments[0], $0) }
            var from: [[Int]] = [[]]
            for index in moments.indices.dropFirst() {
                var next: [Double] = [], best: [Int] = []
                for choice in choices[index] {
                    let totals = choices[index - 1].indices.map {
                        costs[$0] + Self.moving(from: moments[index - 1], choices[index - 1][$0], to: moments[index], choice)
                    }
                    let least = totals.indices.min { totals[$0] < totals[$1] }!
                    best.append(least)
                    next.append(totals[least] + Self.effort(moments[index], choice))
                }
                costs = next
                from.append(best)
            }
            var at = costs.indices.min { costs[$0] < costs[$1] }!
            var chosen = Array(repeating: [Int](), count: moments.count)
            for index in moments.indices.reversed() {
                chosen[index] = choices[index][at]
                if index > 0 { at = from[index][at] }
            }
            note(moments, chosen, score: passage.score)
        }

        private static func moments(_ passage: SongPassage, isLeft: Bool) -> [Moment] {
            var held: [(key: Int, end: Int)] = [], end = 0
            return passage.moments.map { moment in
                let new = zip(moment.keys, zip(moment.notes, moment.ticks)).map { (key: isLeft ? -$0 : $0, ref: $1.0[0], ticks: $1.1) }
                held.removeAll { old in old.end <= moment.tick || new.contains { $0.key == old.key } }
                // More than a hand can hold: the pedal does it, or the other hand.
                func fits() -> Bool {
                    let keys = held.map(\.key) + new.map(\.key)
                    return keys.count <= 5 && keys.max()! - keys.min()! <= 14
                }
                while !held.isEmpty, !fits() { held.removeFirst() }
                let keys = (held.map { (key: $0.key, ref: SongPassage.NoteRef?.none) } + new.map { (key: $0.key, ref: $0.ref) }).sorted { $0.key < $1.key }
                let rest = max(0, moment.tick - end)
                held += new.map { (key: $0.key, end: moment.tick + $0.ticks) }
                end = max(end, new.map { moment.tick + $0.ticks }.max() ?? 0)
                return Moment(tick: moment.tick, keys: keys.map(\.key), isNew: keys.map { $0.ref != nil }, refs: keys.map(\.ref),
                              written: keys.map { key in key.ref.flatMap { passage.score.events[$0.event].notes[$0.note].finger } }, rest: rest)
            }
        }

        /// Which fingers, thumb first. More than five keys at once can't be fingered: the thumb takes two of them, and so on.
        private static func choices(_ moment: Moment) -> [[Int]] {
            func rows(_ count: Int, from first: Int) -> [[Int]] {
                guard count > 0 else { return [[]] }
                guard first <= 5 else { return [] }
                return (first...5).flatMap { finger in rows(count - 1, from: finger + 1).map { [finger] + $0 } }
            }
            let count = moment.keys.count
            guard count <= 5 else { return [(0..<count).map { min(5, max(1, $0 - (count - 5) + 1)) }] }
            let all = rows(count, from: 1)
            // What the piece says goes, unless it can't be done with one hand.
            let written = all.filter { row in zip(row, moment.written).allSatisfy { $1 == nil || $0 == $1 } }
            return written.isEmpty ? all : written
        }

        private static func effort(_ moment: Moment, _ fingers: [Int]) -> Double {
            var effort = 0.0
            for index in fingers.indices {
                if moment.isNew[index] {
                    let isChord = fingers.count > 1
                    if isBlack(moment.keys[index]) { effort += fingers[index] == 1 ? isChord ? 0.6 : 2 : fingers[index] == 5 ? isChord ? 0.3 : 1 : 0 }
                    if fingers[index] == 4 { effort += 0.3 }
                    if fingers[index] == 5 { effort += 0.1 }
                }
                if index > 0 { effort += stretch(fingers[index - 1], fingers[index], distance: moment.keys[index] - moment.keys[index - 1]) }
            }
            if fingers.count > 2 { effort += 0.5 * stretch(fingers[0], fingers.last!, distance: moment.keys.last! - moment.keys[0]) }
            return effort
        }

        private static func moving(from old: Moment, _ before: [Int], to new: Moment, _ after: [Int]) -> Double {
            var effort = 0.0
            // A key that's still down keeps its finger.
            for (index, key) in new.keys.enumerated() where !new.isNew[index] {
                if let was = old.keys.firstIndex(of: key), before[was] != after[index] { effort += 12 }
            }
            guard old.keys != new.keys else { return effort + (before == after ? 0 : 4) }
            var moves = 0.0, count = 0
            for (index, key) in new.keys.enumerated() where new.isNew[index] {
                for (was, oldKey) in old.keys.enumerated() {
                    count += 1
                    let (from, to, distance) = (before[was], after[index], key - oldKey)
                    if from == to {
                        // The same finger has to jump, though not far for a neighbour.
                        moves += distance == 0 ? 0 : min(mostForMoving, 5.5 + 0.3 * Double(abs(distance)))
                    } else {
                        let apart = from < to ? distance : -distance
                        let crosses = apart < 0
                        // The thumb crosses onto a white key, best from a black one.
                        let crossing: Double = !crosses ? 0 : from == 1 || to == 1 ? 1 + (isBlack(from == 1 ? oldKey : key) ? 3 : 0) : 6
                        moves += min(mostForMoving, stretch(min(from, to), max(from, to), distance: apart) + crossing)
                    }
                }
            }
            effort += count > 0 ? moves / Double(count) * (old.keys.count > 1 || new.keys.count > 1 ? 1.3 : 1) : 0
            return effort * (new.rest >= Score.ticksPerQuarter ? 0.3 : new.rest > 0 ? 0.6 : 1)
        }

        /// Which are worth writing down.
        private mutating func note(_ moments: [Moment], _ chosen: [[Int]], score: Score) {
            /// White-key steps, as it's written.
            func place(_ ref: SongPassage.NoteRef) -> Int { score.events[ref.event].notes[ref.note].pitch.diatonicIndex }
            var last: (refs: [SongPassage.NoteRef], fingers: [Int], keys: [Int])?
            var bar = -1
            for (moment, row) in zip(moments, chosen) {
                let new = row.indices.filter { moment.isNew[$0] }
                let refs = new.compactMap { moment.refs[$0] }, now = new.map { row[$0] }, keys = new.map { moment.keys[$0] }
                for (ref, finger) in zip(refs, now) { fingers[ref] = finger }
                let isExpected: Bool = {
                    guard let last, moment.rest < Score.ticksPerQuarter else { return false }
                    if last.keys == keys { return last.fingers == now }
                    // A note at a time in one position: each finger over its own white key.
                    guard last.refs.count == 1, refs.count == 1 else { return false }
                    return abs(place(refs[0]) - place(last.refs[0])) == abs(now[0] - last.fingers[0])
                        && (keys[0] > last.keys[0]) == (now[0] > last.fingers[0]) && now[0] != last.fingers[0]
                }()
                let isNewLine = score.bar(atTick: moment.tick) >= bar + 4
                for (index, ref) in refs.enumerated() where !isExpected || isNewLine || score.events[ref.event].notes[ref.note].finger != nil {
                    shown[ref] = now[index]
                    bar = score.bar(atTick: moment.tick)
                }
                last = (refs, now, keys)
            }
        }
    }
}
