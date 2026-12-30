/// How many keys the player's keyboard has. Songs that need more are fitted to it.
public enum KeyboardSize: Int, CaseIterable, Codable, Sendable {
    case keys88 = 88, keys76 = 76, keys61 = 61, keys49 = 49, keys37 = 37

    public var title: String { "\(rawValue) Keys" }

    /// The keys such keyboards usually have, as MIDI notes, before any octave buttons are pressed.
    public var range: ClosedRange<Int> {
        switch self {
        case .keys88: 21...108
        case .keys76: 28...103
        case .keys61: 36...96
        case .keys49: 36...84
        case .keys37: 48...84
        }
    }
}

extension Score {
    /// The same music within `range` (at least two octaves). Where a hand goes too far, whole bars move by octaves, so that a melody
    /// keeps its shape; a note that's still outside goes to the nearest octave, or away if the chord has it there already.
    public func fitted(to range: ClosedRange<Int>) -> Score {
        precondition(range.count > 24, "a keyboard has at least two octaves")
        guard events.contains(where: { $0.notes.contains { !range.contains($0.pitch.midiNumber) } }) else { return self }
        // The lower staff first, so the upper one can keep out of its way.
        var fitted: [[Event]] = []
        for staff in clefs.indices.reversed() { fitted.insert(fit(staff: staff, to: range, below: fitted.first ?? []), at: 0) }
        var score = Score(clefs: clefs, key: key, beatsPerBar: beatsPerBar, beatUnit: beatUnit, barLines: barLines,
                          events: fitted.flatMap { Event.withSigns($0, key: key, barLines: barLines) })
        score.dynamics = dynamics
        return score
    }

    private func fit(staff: Int, to range: ClosedRange<Int>, below: [Event]) -> [Event] {
        var bars = Array(repeating: [Event](), count: barCount), others = bars, othersBefore = bars
        for event in events where !event.isBarRest || event.staff == staff {
            if event.staff == staff { bars[bar(of: event)].append(event) }
            if event.staff == staff + 1 { othersBefore[bar(of: event)].append(event) }
        }
        for event in below { others[bar(of: event)].append(event) }

        let shifts = Self.octaves(bars: bars, range: range, isBass: staff > 0 && staff == clefs.count - 1, others: others, othersBefore: othersBefore)
        var result = zip(bars, shifts).flatMap { bar, octaves in bar.map { Self.fit($0, octaves: octaves, to: range) } }

        // A tie whose other end has gone.
        var starts: [Int: Set<Int>] = [:]
        for event in result { starts[event.start, default: []].formUnion(event.notes.map(\.pitch.midiNumber)) }
        for (index, event) in result.enumerated() {
            for note in event.notes.indices where event.notes[note].isTiedToNext {
                let next = starts[event.start + event.symbol.ticks, default: []]
                if !next.contains(event.notes[note].pitch.midiNumber) { result[index].notes[note].isTiedToNext = false }
            }
        }
        return result
    }

    /// By how many octaves to move each bar, so that few notes are left outside, the line seldom jumps and the hands don't cross.
    private static func octaves(bars: [[Event]], range: ClosedRange<Int>, isBass: Bool, others: [[Event]], othersBefore: [[Event]]) -> [Int] {
        let choices = Array(-3...3)
        func crossings(_ upper: [Event], _ lower: [Event], octaves: Int) -> Int {
            upper.reduce(0) { count, event in
                guard let lowest = event.notes.first.map({ $0.pitch.midiNumber + 12 * octaves }) else { return count }
                return count + lower.count {
                    $0.start < event.start + event.symbol.ticks && event.start < $0.start + $0.symbol.ticks
                        && ($0.notes.last.map { $0.pitch.midiNumber >= lowest } ?? false)
                }
            }
        }
        func cost(_ bar: Int, _ octaves: Int) -> Double {
            var cost = 2.5 * Double(abs(octaves))
            for event in bars[bar] {
                let keys = event.notes.map { $0.pitch.midiNumber + 12 * octaves }
                for key in keys where !range.contains(key) {
                    let isDoubled = keys.contains { range.contains($0) && ($0 - key).isMultiple(of: 12) }
                    // Bass notes stand by themselves; elsewhere a note that jumps spoils the line.
                    cost += isDoubled ? 0.5 : isBass && key < range.lowerBound ? 2 : 4
                }
            }
            let more = crossings(bars[bar], others[bar], octaves: octaves) - crossings(bars[bar], othersBefore[bar], octaves: 0)
            return cost + 1.5 * Double(max(0, more))
        }
        // The cheapest way through all bars, one after another.
        var totals = choices.map { cost(0, $0) }, from: [[Int]] = []
        for bar in bars.indices.dropFirst() {
            let isTied = bars[bar - 1].contains { event in
                event.start + event.symbol.ticks == bars[bar].first?.start && event.notes.contains(where: \.isTiedToNext)
            }
            var next: [Double] = [], came: [Int] = []
            for (index, choice) in choices.enumerated() {
                let ways = choices.indices.map { totals[$0] + Double(abs(choices[$0] - choice)) * (isTied ? 1000 : 2) }
                let best = ways.indices.min { ways[$0] < ways[$1] }!
                came.append(best)
                next.append(ways[best] + cost(bar, choices[index]))
            }
            totals = next
            from.append(came)
        }
        var at = totals.indices.min { totals[$0] < totals[$1] }!
        var path = [choices[at]]
        for came in from.reversed() {
            at = came[at]
            path.append(choices[at])
        }
        return path.reversed()
    }

    private static func fit(_ event: Event, octaves: Int, to range: ClosedRange<Int>) -> Event {
        var kept: [Int: Note] = [:], outside: [Note] = []
        for note in event.notes {
            var note = note
            note.sign = nil
            note.pitch = note.pitch.moved(octaves: octaves)
            if range.contains(note.pitch.midiNumber) { kept[note.pitch.midiNumber] = note } else { outside.append(note) }
        }
        for var note in outside {
            while note.pitch.midiNumber < range.lowerBound { note.pitch = note.pitch.moved(octaves: 1) }
            while note.pitch.midiNumber > range.upperBound { note.pitch = note.pitch.moved(octaves: -1) }
            if kept[note.pitch.midiNumber] == nil { kept[note.pitch.midiNumber] = note }
        }
        var event = event
        event.notes = kept.sorted { $0.key < $1.key }.map(\.value)
        event.graces = event.graces.compactMap { note in
            let pitch = note.pitch.moved(octaves: octaves)
            return range.contains(pitch.midiNumber) ? Note(pitch) : nil
        }
        return event
    }
}

extension SpelledPitch {
    func moved(octaves: Int) -> SpelledPitch { SpelledPitch(letter, accidental, octave: octave + octaves) }
}
