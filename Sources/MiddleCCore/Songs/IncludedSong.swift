/// A piece that comes with the app, written as text. Only music that is free of copyright, in arrangements of our own or as
/// its composer wrote it.
///
/// Notes are separated by spaces and bars by `|`. A note is its name and octave (`F#4`; without an octave, that of the note
/// before), then how long it lasts: nothing for a quarter, `'` an eighth, `''` a sixteenth, `-` a half, `=` a whole, and `.`
/// after it for a dot, or `t` for one of a triplet. `C3+E+G-` is a chord, `~` at the end ties it to the next (a chord’s notes that come again), and `r` is a rest.
/// `s` is a gap where nothing is written, for a second voice that comes and goes. A bar with only `r` rests throughout, and with
/// only `s` stays empty. Every sign is written out, whatever the key: a B♭ in F major is `Bb`.
/// `:tr`, `:m`, `:i` and `:s` after the length are a trill, a mordent, one upside down, and a turn. Small notes stand in front:
/// `(D4)E4` is crushed in, `{F4}E4` leans on the note, and `(D4,E4)F4` are two.
///
/// `dynamics` are the composer's, by bar and beat: `1p 5<7:3 9:2f` (see `Score.dynamics(from:)`).
public struct IncludedSong: Identifiable, Sendable {
    public enum Level: Int, CaseIterable, Sendable {
        case easy, medium, hard

        public var title: String {
            switch self {
            case .easy: "Easy"
            case .medium: "A Little Harder"
            case .hard: "Harder"
            }
        }
    }

    struct NotationError: Error, Equatable { var hand: String, bar: Int, text: String }

    /// Names its best runs, so it stays the same.
    public let id: String
    public let title: String
    public let composer: String
    public let level: Level
    /// Sharps, or flats when negative.
    let fifths: Int
    let meter: (beats: Int, unit: Int)
    /// In the time signature's beats.
    let bpm: Int
    let right: String, left: String
    /// The lower of two voices in a hand.
    let rightLower: String?, leftLower: String?
    /// What the composer wrote that isn't here, for the player to read.
    let omissions: [String]
    let dynamics: String

    init(_ id: String, _ title: String, _ composer: String, _ level: Level, fifths: Int = 0, _ beats: Int = 4, _ unit: Int = 4, bpm: Int,
         right: String, rightLower: String? = nil, left: String, leftLower: String? = nil, dynamics: String = "",
         omissions: [String] = []) {
        self.id = "included:\(id)"
        self.title = title
        self.composer = composer
        self.level = level
        self.fifths = fifths
        meter = (beats, unit)
        self.bpm = bpm
        self.right = right
        self.rightLower = rightLower
        self.left = left
        self.leftLower = leftLower
        self.omissions = omissions
        self.dynamics = dynamics
    }

    /// Read from the text. The first and the last bar can be short, and the hands always have to agree.
    public func song() throws -> Song {
        guard let key = KeySignature(fifths: fifths) else { throw NotationError(hand: "key", bar: 0, text: "\(fifths)") }
        let upper = try Self.read(right, hand: "right")
        let full = meter.beats * Score.ticksPerQuarter * 4 / meter.unit
        var barLines = [0]
        for (index, bar) in upper.enumerated() {
            let length = bar.tokens.isEmpty ? full : bar.tokens.reduce(0) { $0 + $1.symbol.ticks }
            guard length == full || (length < full && (index == 0 || index == upper.count - 1)) else {
                throw NotationError(hand: "right", bar: index + 1, text: "\(length) ticks of \(full)")
            }
            barLines.append(barLines[index] + length)
        }
        var events = try Self.events(upper, staff: 0, voice: 0, barLines: barLines, hand: "right")
        if let rightLower { events += try Self.events(try Self.read(rightLower, hand: "right lower"), staff: 0, voice: 1, barLines: barLines, hand: "right lower") }
        events = Score.Event.withSigns(events, key: key, barLines: barLines)
        var lower = try Self.events(try Self.read(left, hand: "left"), staff: 1, voice: 0, barLines: barLines, hand: "left")
        if let leftLower { lower += try Self.events(try Self.read(leftLower, hand: "lower"), staff: 1, voice: 1, barLines: barLines, hand: "lower") }
        events += Score.Event.withSigns(lower, key: key, barLines: barLines)
        events = Self.tied(events)
        var score = Score(clefs: [.treble, .bass], key: key, beatsPerBar: meter.beats, beatUnit: meter.unit, barLines: barLines, events: events)
        guard let marks = Score.dynamics(from: dynamics, barLines: barLines, ticksPerBeat: score.ticksPerBeat, hasPickup: score.hasPickup) else {
            throw NotationError(hand: "dynamics", bar: 0, text: dynamics)
        }
        score.dynamics = marks
        return Song(title: title, composer: composer, score: score, bpm: bpm, omissions: omissions)
    }

    /// A chord's tie is for the notes that are there again; for none of them it's a mistake, and stays.
    private static func tied(_ events: [Score.Event]) -> [Score.Event] {
        events.map { event in
            guard event.notes.contains(where: \.isTiedToNext) else { return event }
            let next = events.filter { $0.staff == event.staff && $0.start == event.start + event.symbol.ticks }.flatMap { $0.notes.map(\.pitch) }
            guard event.notes.contains(where: { next.contains($0.pitch) }) else { return event }
            var event = event
            for index in event.notes.indices where !next.contains(event.notes[index].pitch) { event.notes[index].isTiedToNext = false }
            return event
        }
    }

    private struct Token { var symbol: RhythmSymbol, notes: [Score.Note], isGap = false, ornament: Ornament?, graces: [Score.Note] = [], isCrushed = true }

    /// Without tokens it lasts the whole bar: a rest, or nothing at all.
    private struct Bar { var tokens: [Token] = [], isGap = false }

    private static func read(_ text: String, hand: String) throws -> [Bar] {
        var octave = 4
        return try text.split(separator: "|", omittingEmptySubsequences: false).enumerated().map { index, bar in
            let words = bar.split(whereSeparator: \.isWhitespace)
            if words == ["r"] || words == ["s"] { return Bar(isGap: words == ["s"]) }
            guard !words.isEmpty else { throw NotationError(hand: hand, bar: index + 1, text: "nothing") }
            return Bar(tokens: try words.map { word in
                guard let token = token(word, octave: &octave) else { throw NotationError(hand: hand, bar: index + 1, text: String(word)) }
                return token
            })
        }
    }

    private static func token(_ word: Substring, octave: inout Int) -> Token? {
        var names = word
        func cut(_ ending: String) -> Bool {
            guard names.hasSuffix(ending) else { return false }
            names.removeLast(ending.count)
            return true
        }
        var graces: [Score.Note] = [], isCrushed = true
        if let first = names.first, first == "(" || first == "{" {
            guard let end = names.firstIndex(of: first == "(" ? ")" : "}") else { return nil }
            isCrushed = first == "("
            for name in names[names.index(after: names.startIndex)..<end].split(separator: ",", omittingEmptySubsequences: false) {
                guard let pitch = SpelledPitch(String(name)), pitch.midiNote != nil else { return nil }
                graces.append(Score.Note(pitch))
            }
            names = names[names.index(after: end)...]
        }
        let isTied = cut("~")
        let ornament: Ornament? = cut(":tr") ? .trill : cut(":m") ? .mordent : cut(":i") ? .upperMordent : cut(":s") ? .turn : nil
        let isTriplet = cut("t"), isDotted = cut(".")
        let value: RhythmSymbol.Value = cut("''") ? .sixteenth : cut("'") ? .eighth : cut("-") ? .half : cut("=") ? .whole : .quarter
        guard !(isDotted && (isTriplet || value == .sixteenth)) else { return nil }
        if names == "r" || names == "s" {
            return isTied || ornament != nil || !graces.isEmpty ? nil : Token(symbol: RhythmSymbol(value, dotted: isDotted, rest: true, triplet: isTriplet), notes: [], isGap: names == "s", ornament: nil)
        }
        var notes: [Score.Note] = []
        for name in names.split(separator: "+", omittingEmptySubsequences: false) {
            let hasOctave = name.last.map(\.isNumber) ?? false
            guard let pitch = SpelledPitch(hasOctave ? String(name) : "\(name)\(octave)"), pitch.midiNote != nil else { return nil }
            octave = pitch.octave
            notes.append(Score.Note(pitch, isTiedToNext: isTied))
        }
        guard zip(notes, notes.dropFirst()).allSatisfy({ $0.pitch.midiNumber < $1.pitch.midiNumber }) else { return nil }
        return Token(symbol: RhythmSymbol(value, dotted: isDotted, triplet: isTriplet), notes: notes, ornament: ornament, graces: graces, isCrushed: isCrushed)
    }

    private static func events(_ bars: [Bar], staff: Int, voice: Int, barLines: [Int], hand: String) throws -> [Score.Event] {
        guard bars.count == barLines.count - 1 else { throw NotationError(hand: hand, bar: bars.count, text: "\(barLines.count - 1) bars in the right hand") }
        return try bars.enumerated().flatMap { index, bar in
            var start = barLines[index]
            if bar.tokens.isEmpty {
                return bar.isGap ? [] : [Score.Event(staff: staff, start: start, symbol: RhythmSymbol(.whole, rest: true), notes: [], isBarRest: true, voice: voice)]
            }
            let events = bar.tokens.compactMap { token in
                defer { start += token.symbol.ticks }
                var event = Score.Event(staff: staff, start: start, symbol: token.symbol, notes: token.notes, voice: voice)
                event.ornament = token.ornament
                event.graces = token.graces
                event.hasCrushedGraces = token.isCrushed
                return token.isGap ? nil : event
            }
            guard start == barLines[index + 1] else {
                throw NotationError(hand: hand, bar: index + 1, text: "\(start - barLines[index]) ticks of \(barLines[index + 1] - barLines[index])")
            }
            return events
        }
    }
}
