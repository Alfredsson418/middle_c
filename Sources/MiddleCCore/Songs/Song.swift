import Foundation

/// A piece to learn, read from a MusicXML file.
public struct Song: Sendable, Equatable {
    public var title: String
    public var composer: String?
    public var score: Score
    /// The file's tempo, in the time signature's beats; nil when it gives none.
    public var bpm: Int?
    /// What the file has that isn't shown or played, in plain words.
    public var omissions: [String]
}

public enum SongImportError: LocalizedError, Equatable {
    case notMusicXML, timewise, noNotes, tooBig
    /// A rhythm that can't be written here yet.
    case unsupportedRhythm(bar: String, what: String)
    case unsupportedMeter(String)

    public var errorDescription: String? {
        switch self {
        case .notMusicXML: "This isn’t a MusicXML file. In your notation program, export the piece as MusicXML."
        case .timewise: "This MusicXML file is ordered bar by bar (“timewise”), which Middle C can’t read. Most programs export the other kind, “partwise”."
        case .noNotes: "There are no notes in this file that Middle C can show."
        case .tooBig: "This file is too big to be a piece of piano music."
        case .unsupportedRhythm(let bar, let what): "Bar \(bar) has \(what), which Middle C can’t show yet."
        case .unsupportedMeter(let meter): "The time signature \(meter) isn’t supported yet."
        }
    }
}

extension Song {
    /// Reads `.musicxml`, `.xml` or `.mxl`. `name` is the title if the file has none.
    public init(data: Data, name: String) throws {
        guard data.count <= ZipArchive.maxSize else { throw SongImportError.tooBig }
        var xml = data
        if data.starts(with: [0x50, 0x4b]) {
            guard let archive = ZipArchive(data), let inner = Self.document(in: archive) else { throw SongImportError.notMusicXML }
            xml = inner
        }
        guard let root = XMLNode.parse(xml) else { throw SongImportError.notMusicXML }
        if root.name == "score-timewise" { throw SongImportError.timewise }
        guard root.name == "score-partwise" else { throw SongImportError.notMusicXML }
        var reader = MusicXMLReader(root)
        self = try reader.song(name: name)
    }

    /// The archive's container file names the score; without one, it's the first XML file.
    private static func document(in archive: ZipArchive) -> Data? {
        func read(_ name: String) -> Data? { archive.entries.first { $0.name == name }.flatMap(archive.contents) }
        let path = read("META-INF/container.xml").flatMap(XMLNode.parse)?["rootfiles", "rootfile"]?.attributes["full-path"]
        if let path, let data = read(path) { return data }
        return archive.entries.first { !$0.name.hasPrefix("META-INF") && ($0.name.hasSuffix(".xml") || $0.name.hasSuffix(".musicxml")) }
            .flatMap(archive.contents)
    }
}

/// Turns MusicXML into a `Score`: one or two staves, two voices on each, down to sixteenths and triplets.
private struct MusicXMLReader {
    private let root: XMLNode
    private var omissions: [String] = []

    init(_ root: XMLNode) { self.root = root }

    private mutating func omit(_ what: String) { if !omissions.contains(what) { omissions.append(what) } }

    mutating func song(name: String) throws -> Song {
        let parts = root.all("part")
        guard let first = parts.first else { throw SongImportError.noNotes }
        // The piano: a part with two staves, or two parts that are a hand each.
        var chosen = [parts.first { Self.staffCount($0) >= 2 } ?? first]
        if Self.staffCount(chosen[0]) == 1, parts.count == 2 { chosen = parts }
        if parts.count > chosen.count { omit("Only the piano is shown, not the other instruments.") }

        var staves: [StaffPart] = []
        for part in chosen { staves += try read(part) }
        if staves.count > 2 { omit("Only the first two staves are shown.") }
        staves = Array(staves.prefix(2))
        guard staves.contains(where: { $0.events.contains { !$0.isRest } }), let lead = staves.first else { throw SongImportError.noNotes }

        var events: [Score.Event] = []
        for (index, staff) in staves.enumerated() {
            events += Score.Event.withSigns(Self.filled(staff, barLines: lead.barLines), key: lead.key, barLines: lead.barLines).map {
                var event = $0
                event.staff = index
                return event
            }
        }
        var score = Score(clefs: staves.map(\.clef), key: lead.key, beatsPerBar: lead.beats, beatUnit: lead.beatUnit,
                          barLines: lead.barLines, events: events.filter { $0.start < lead.barLines.last! })
        // Marks are mostly for both hands. Where a hand has its own, the upper one's count.
        let upper = staves[0].marks, starts = Set(upper.map(\.tick))
        let lower = staves.count > 1 ? staves[1].marks.filter { !upper.contains($0) } : []
        if lower.contains(where: { starts.contains($0.tick) }) { omit("Dynamics of its own for the left hand aren’t shown.") }
        score.dynamics = (upper + lower.filter { !starts.contains($0.tick) }).filter { $0.tick < lead.barLines.last! }
        func text(_ path: XMLNode?) -> String? { path.map(\.string).flatMap { $0.isEmpty ? nil : $0 } }
        let composer = root["identification"]?.all("creator").first { $0.attributes["type"] == "composer" }
        return Song(title: text(root["work", "work-title"]) ?? text(root["movement-title"]) ?? name, composer: text(composer), score: score,
                    bpm: lead.quartersPerMinute.map { Int(($0 * Double(lead.beatUnit) / 4).rounded()).clamped(to: MetronomeSettings.tempoRange) },
                    omissions: omissions)
    }

    private static func staffCount(_ part: XMLNode) -> Int {
        part.all("measure").lazy.compactMap { $0["attributes", "staves"]?.int }.first ?? 1
    }

    /// One staff of the file.
    private struct StaffPart {
        var clef: Clef
        var key: KeySignature
        var beats: Int, beatUnit: Int
        var barLines: [Int]
        var quartersPerMinute: Double?
        var events: [Score.Event] = []
        var marks: [DynamicMark] = []
    }

    // MARK: Reading

    private struct RawNote {
        var staff: Int, voice: String, start: Int
        var symbol: RhythmSymbol?   // nil for a rest that fills the bar
        var notes: [Score.Note]
        var ornament: Ornament?
        var graces: [Score.Note] = []
        var hasCrushedGraces = true
    }

    /// The first sign over a note that there is one for.
    private static func ornament(_ node: XMLNode) -> Ornament? {
        let signs = node.all("notations").flatMap { $0.all("ornaments") }.flatMap(\.children)
        // MusicXML's mordent is the one with the line through it.
        let known: [String: Ornament] = ["trill-mark": .trill, "mordent": .mordent, "inverted-mordent": .upperMordent, "turn": .turn, "delayed-turn": .turn]
        return signs.lazy.compactMap { known[$0.name] }.first
    }

    private mutating func read(_ part: XMLNode) throws -> [StaffPart] {
        var divisions = 1, beats = 4, beatUnit = 4
        var key: KeySignature?, meter: (Int, Int)?, tempo: Double?
        var clefs: [Int: Clef] = [:]
        var barLines = [0]
        var events: [Int: [Score.Event]] = [:]
        var marks: [Int: [DynamicMark]] = [:]
        // Small notes that wait for theirs, by staff and voice.
        var graces: [String: (notes: [Score.Note], isCrushed: Bool)] = [:]
        // Wedges that haven't ended yet, by staff and number.
        var open: [String: (tick: Int, staff: Int, isLouder: Bool)] = [:]
        let measures = part.all("measure")

        for (index, measure) in measures.enumerated() {
            let barStart = barLines.last!, bar = measure.attributes["number"] ?? "\(index + 1)"
            var position = 0, reached = 0, chordStart = 0   // in divisions
            var raw: [RawNote] = []
            func ticks(_ value: Int, _ what: String = "a rhythm finer than sixteenths and triplets") throws -> Int {
                let (ticks, rest) = (value * Score.ticksPerQuarter).quotientAndRemainder(dividingBy: divisions)
                guard rest == 0 else { throw SongImportError.unsupportedRhythm(bar: bar, what: what) }
                return ticks
            }
            var tickReached = 0

            for node in measure.children {
                switch node.name {
                case "attributes":
                    if let new = node["divisions"]?.int, new > 0, new != divisions {
                        // Where we are, counted in the new unit.
                        tickReached = max(tickReached, try ticks(reached))
                        position = position * new / divisions
                        reached = reached * new / divisions
                        divisions = new
                    }
                    if let fifths = node["key", "fifths"]?.int {
                        let new = KeySignature(fifths: fifths) ?? .none
                        if let key, key != new { omit("Changes of key are written with signs in front of the notes.") }
                        key = key ?? new
                    }
                    if let time = node["time"], let top = time["beats"]?.int, let bottom = time["beat-type"]?.int {
                        guard [2, 4, 8].contains(bottom), (1...12).contains(top) else { throw SongImportError.unsupportedMeter("\(top)/\(bottom)") }
                        (beats, beatUnit) = (top, bottom)
                        if let meter, meter != (top, bottom) { omit("Changes of time signature aren’t shown, though every bar has its right length.") }
                        meter = meter ?? (top, bottom)
                    }
                    for clef in node.all("clef") {
                        let staff = clef.attributes["number"].flatMap(Int.init) ?? 1
                        let new: Clef = clef["sign"]?.string == "F" ? .bass : .treble
                        if let old = clefs[staff], old != new { omit("Changes of clef aren’t shown: those notes are written in the staff’s first clef.") }
                        clefs[staff] = clefs[staff] ?? new
                    }
                case "backup": position = max(0, position - (node["duration"]?.int ?? 0))
                case "forward":
                    position += node["duration"]?.int ?? 0
                    reached = max(reached, position)
                case "direction", "sound":
                    // An offset puts it elsewhere than where the file has got to.
                    let shifted = max(0, position + (node["offset"]?.int ?? 0)), staff = node["staff"]?.int ?? 1
                    // It's a place, not a note's length, so the nearest tick will do.
                    let at = barStart + shifted * Score.ticksPerQuarter / divisions
                    for type in node.all("direction-type") {
                        for level in type.all("dynamics").flatMap(\.children).compactMap({ DynamicMark.Level(rawValue: $0.name) }) {
                            marks[staff, default: []].append(DynamicMark(tick: at, .level(level)))
                        }
                        for wedge in type.all("wedge") {
                            let id = wedge.attributes["number"] ?? "1"
                            switch wedge.attributes["type"] {
                            case "crescendo", "diminuendo": open[id] = (at, staff, wedge.attributes["type"] == "crescendo")
                            case "stop":
                                if let from = open.removeValue(forKey: id), from.tick < at {
                                    marks[from.staff, default: []].append(DynamicMark(tick: from.tick, from.isLouder ? .louder(until: at) : .softer(until: at)))
                                }
                            default: break
                            }
                        }
                    }
                    tempo = tempo ?? (node.name == "sound" ? node : node["sound"])?.attributes["tempo"].flatMap(Double.init).flatMap { $0 > 0 ? $0 : nil }
                case "barline":
                    if node["repeat"] != nil || node["ending"] != nil { omit("Repeats aren’t followed: the piece is played once from beginning to end.") }
                case "note":
                    if node["cue"] != nil { omit("Cue notes, for following another player, are left out."); continue }
                    let id = "\(node["staff"]?.int ?? 1) \(node["voice"]?.string ?? "1")"
                    if let grace = node["grace"] {
                        guard node["chord"] == nil else { omit("Of small chords before a note, only one note is shown."); continue }
                        guard let pitch = Self.pitch(node["pitch"]) else { continue }
                        graces[id, default: ([], false)].notes.append(Score.Note(pitch))
                        if grace.attributes["slash"] == "yes" { graces[id]?.isCrushed = true }
                        continue
                    }
                    let duration = node["duration"]?.int ?? 0
                    let isChord = node["chord"] != nil
                    let start = isChord ? chordStart : position
                    if !isChord {
                        chordStart = position
                        position += duration
                        reached = max(reached, position)
                    }
                    let staff = node["staff"]?.int ?? 1, voice = node["voice"]?.string ?? "1"
                    if node["rest"] != nil {
                        guard node.attributes["print-object"] != "no" else { continue }
                        let fills = node["rest"]?.attributes["measure"] == "yes" || node["type"] == nil
                        raw.append(RawNote(staff: staff, voice: voice, start: barStart + (try ticks(start)),
                                           symbol: fills ? nil : try symbol(node, rest: true, bar: bar), notes: []))
                    } else if let pitch = Self.pitch(node["pitch"]) {
                        let note = Score.Note(pitch, isTiedToNext: node.all("tie").contains { $0.attributes["type"] == "start" },
                                              finger: Self.finger(node))
                        let at = barStart + (try ticks(start))
                        let symbol = try symbol(node, rest: false, bar: bar)
                        guard try ticks(duration) == symbol.ticks else {
                            throw SongImportError.unsupportedRhythm(bar: bar, what: "a note that doesn’t last as long as it’s written")
                        }
                        if isChord, let index = raw.lastIndex(where: { $0.staff == staff && $0.voice == voice && $0.start == at && !$0.notes.isEmpty }) {
                            if !raw[index].notes.contains(where: { $0.pitch.midiNumber == pitch.midiNumber }) { raw[index].notes.append(note) }
                        } else {
                            var new = RawNote(staff: staff, voice: voice, start: at, symbol: symbol, notes: [note], ornament: Self.ornament(node))
                            if let small = graces.removeValue(forKey: id) {
                                if small.notes.count > 4 { omit("Of long runs of small notes, the last four are shown.") }
                                // More than one are always quick.
                                (new.graces, new.hasCrushedGraces) = (Array(small.notes.suffix(4)), small.isCrushed || small.notes.count > 1)
                            }
                            raw.append(new)
                        }
                    }
                default: break
                }
            }

            tickReached = max(tickReached, try ticks(reached))
            let full = beats * Score.ticksPerQuarter * 4 / beatUnit
            let mayBeShort = index == 0 || index == measures.count - 1 || measure.attributes["implicit"] == "yes"
            barLines.append(barStart + (tickReached > full || (mayBeShort && tickReached > 0) ? tickReached : full))
            for (staff, notes) in Dictionary(grouping: raw, by: \.staff) { events[staff, default: []] += Self.voiced(notes) }
        }

        if !graces.isEmpty { omit("Small notes at the very end are left out.") }
        guard barLines.count > 1 else { throw SongImportError.noNotes }
        return (1...max(1, Self.staffCount(part))).map { staff in
            StaffPart(clef: clefs[staff] ?? (staff == 1 ? .treble : .bass), key: key ?? .none, beats: meter?.0 ?? 4, beatUnit: meter?.1 ?? 4,
                      barLines: barLines, quartersPerMinute: tempo, events: events[staff] ?? [], marks: marks[staff] ?? [])
        }
    }

    private func symbol(_ node: XMLNode, rest: Bool, bar: String) throws -> RhythmSymbol {
        let types: [String: RhythmSymbol.Value] = ["whole": .whole, "half": .half, "quarter": .quarter, "eighth": .eighth, "16th": .sixteenth]
        let type = node["type"]?.string ?? ""
        guard let value = types[type] else {
            throw SongImportError.unsupportedRhythm(bar: bar, what: type.isEmpty ? "a note without a written length" : "\(type) notes")
        }
        let dots = node.all("dot").count
        guard dots < 2, !(dots == 1 && value == .sixteenth) else {
            throw SongImportError.unsupportedRhythm(bar: bar, what: dots > 1 ? "double dots" : "dotted sixteenths")
        }
        var isTriplet = false
        if let tuplet = node["time-modification"], let actual = tuplet["actual-notes"]?.int, let normal = tuplet["normal-notes"]?.int, actual != normal {
            guard actual * 2 == normal * 3, !(value == .sixteenth && dots > 0) else {
                throw SongImportError.unsupportedRhythm(bar: bar, what: "\(actual) notes in the time of \(normal)")
            }
            isTriplet = true
        }
        return RhythmSymbol(value, dotted: dots == 1, rest: rest, triplet: isTriplet)
    }

    /// The first one, where there's a change on the held key.
    private static func finger(_ node: XMLNode) -> Int? {
        node.all("notations").flatMap { $0.all("technical") }.flatMap { $0.all("fingering") }.compactMap(\.int).first { (1...5).contains($0) }
    }

    /// Double sharps and flats are written as the note they sound as.
    private static func pitch(_ node: XMLNode?) -> SpelledPitch? {
        guard let node, let step = node["step"]?.string.first, let letter = Letter(name: step), let octave = node["octave"]?.int else { return nil }
        let alter = Int((node["alter"]?.double ?? 0).rounded())
        let pitch = Accidental(rawValue: alter).map { SpelledPitch(letter, $0, octave: octave) }
            ?? SpelledPitch(midi: SpelledPitch(letter, octave: octave).midiNumber + alter, preferring: alter > 0 ? .sharp : .flat)
        return pitch.midiNote == nil ? nil : pitch
    }

    // MARK: Tidying

    /// One staff of one bar, its voices numbered 0 and 1. Voices that only rest go when another has notes.
    private static func voiced(_ raw: [RawNote]) -> [Score.Event] {
        let sounding = Set(raw.filter { !$0.notes.isEmpty }.map(\.voice))
        var kept = raw.filter { sounding.isEmpty || sounding.contains($0.voice) }
        // MusicXML numbers a staff's voices from the top.
        let order = Set(kept.map(\.voice)).sorted { (Int($0) ?? 0, $0) < (Int($1) ?? 0, $1) }
        if sounding.isEmpty { kept = kept.filter { $0.voice == order.first } }
        return kept.map { note in
            var event = Score.Event(staff: 0, start: note.start, symbol: note.symbol ?? RhythmSymbol(.whole, rest: true),
                                    notes: note.notes.sorted { $0.pitch.midiNumber < $1.pitch.midiNumber }, isBarRest: note.symbol == nil,
                                    voice: min(1, order.firstIndex(of: note.voice) ?? 0))
            (event.ornament, event.graces, event.hasCrushedGraces) = (note.ornament, note.graces, note.hasCrushedGraces)
            return event
        }
    }

    /// With a rest in every bar that has nothing.
    private static func filled(_ staff: StaffPart, barLines: [Int]) -> [Score.Event] {
        let events = staff.events
        let empty = zip(barLines, barLines.dropFirst()).filter { start, end in !events.contains { (start..<end).contains($0.start) } }
        return events + empty.map { Score.Event(staff: 0, start: $0.0, symbol: RhythmSymbol(.whole, rest: true), notes: [], isBarRest: true) }
    }
}

extension Score.Event {
    /// Signs as they're printed: they last to the end of the bar, for that line or space. Worked out here, also for
    /// files that have their own, so they fit the key signature that's shown.
    static func withSigns(_ events: [Score.Event], key: KeySignature, barLines: [Int]) -> [Score.Event] {
        var events = events.sorted { ($0.start, $0.voice) < ($1.start, $1.voice) }
        var written: [Int: Accidental] = [:], held: Set<Int> = [], bar = 0
        for index in events.indices {
            while bar + 1 < barLines.count - 1, events[index].start >= barLines[bar + 1] {
                bar += 1
                written = [:]
            }
            for note in events[index].graces.indices {
                let pitch = events[index].graces[note].pitch
                guard pitch.accidental != written[pitch.diatonicIndex] ?? key.accidental(for: pitch.letter) else { continue }
                events[index].graces[note].sign = AccidentalSign(pitch.accidental) ?? .natural
                written[pitch.diatonicIndex] = pitch.accidental
            }
            for note in events[index].notes.indices {
                let pitch = events[index].notes[note].pitch
                // The end of a tie isn't written again.
                let isHeld = held.remove(pitch.midiNumber) != nil
                if events[index].notes[note].isTiedToNext { held.insert(pitch.midiNumber) }
                guard !isHeld, pitch.accidental != written[pitch.diatonicIndex] ?? key.accidental(for: pitch.letter) else { continue }
                events[index].notes[note].sign = AccidentalSign(pitch.accidental) ?? .natural
                written[pitch.diatonicIndex] = pitch.accidental
            }
        }
        return events
    }
}
