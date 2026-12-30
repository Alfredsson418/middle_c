/// Writes exercises as MusicXML 4.0 (one part, partwise), which notation programs and many DAWs open.
public enum MusicXML {
    /// A rhythm on a one-line percussion staff, with its tempo.
    public static func document(for pattern: RhythmPattern, bpm: Int, title: String) -> String {
        var measures: [String] = []
        for bar in pattern.bars.indices {
            var lines: [String] = []
            if bar == 0 {
                lines += attributes(divisions: Score.ticksPerQuarter, beats: pattern.timeSignature.top, beatType: pattern.timeSignature.bottom, clef: "<sign>percussion</sign>",
                                    after: ["<staff-details>", "  <staff-lines>1</staff-lines>", "</staff-details>"])
                if pattern.feel.isSwung {
                    lines += ["<direction placement=\"above\">", "  <direction-type>", "    <words font-weight=\"bold\">\(pattern.feel.title)</words>",
                              "  </direction-type>", "</direction>"]
                }
                lines += ["<direction placement=\"above\">", "  <direction-type>", "    <metronome>",
                          "      <beat-unit>quarter</beat-unit>"] + (pattern.isCompound ? ["      <beat-unit-dot/>"] : []) + ["      <per-minute>\(bpm)</per-minute>", "    </metronome>",
                          "  </direction-type>"] + sound(bpm: pattern.isCompound ? Double(bpm) * 1.5 : Double(bpm), pattern.feel) + ["</direction>"]
            }
            for figure in pattern.bars[bar] {
                for (index, symbol) in figure.symbols.enumerated() { lines += note(symbol, at: index, in: figure) }
            }
            measures.append(measure(bar + 1, lines, isLast: bar == pattern.bars.count - 1))
        }
        // A wood block on the percussion channel, so the rhythm sounds like one when played back.
        // (`midi-unpitched` counts from 1: 77 is note 76.)
        return score(title: title, partName: "Rhythm", instrument: [
            "<score-instrument id=\"P1-I1\">", "  <instrument-name>Wood Block</instrument-name>", "</score-instrument>",
            "<midi-instrument id=\"P1-I1\">", "  <midi-channel>10</midi-channel>", "  <midi-unpitched>77</midi-unpitched>",
            "</midi-instrument>",
        ], measures: measures)
    }

    /// The tempo, and how eighths are swung when it's played back.
    private static func sound(bpm quarters: Double, _ feel: RhythmFeel) -> [String] {
        let bpm = quarters == quarters.rounded() ? "\(Int(quarters))" : "\(quarters)"
        guard feel.isSwung else { return ["  <sound tempo=\"\(bpm)\"/>"] }
        return ["  <sound tempo=\"\(bpm)\">", "    <swing>", "      <first>\(feel.ratio.long)</first>", "      <second>\(feel.ratio.short)</second>",
                "      <swing-type>eighth</swing-type>", "    </swing>", "  </sound>"]
    }

    /// A phrase as quarter notes in 4/4, the last bar filled up with rests.
    public static func document(for phrase: PhraseItem, title: String) -> String {
        if let score = phrase.score { return document(for: score, title: title) }
        let beats = 4
        let barCount = (phrase.pitches.count + beats - 1) / beats
        let clef = sign(phrase.clef)
        let measures = (0..<barCount).map { bar in
            var lines = bar == 0 ? attributes(divisions: 1, fifths: phrase.key.fifths, beats: beats, clef: clef) : []
            for index in bar * beats..<(bar + 1) * beats {
                lines.append("<note>")
                if phrase.pitches.indices.contains(index) {
                    lines += pitch(phrase.pitches[index]).map { "  " + $0 }
                } else {
                    lines.append("  <rest/>")
                }
                lines += ["  <duration>1</duration>", "  <voice>1</voice>", "  <type>quarter</type>", "</note>"]
            }
            return measure(bar + 1, lines, isLast: bar == barCount - 1)
        }
        return score(title: title, partName: "Piano", instrument: [], measures: measures)
    }

    /// Music with note values, on one staff or two.
    public static func document(for score: Score, title: String) -> String {
        let clefs = score.clefs.enumerated().flatMap { staff, clef in
            ["<clef\(score.clefs.count > 1 ? " number=\"\(staff + 1)\"" : "")>\(sign(clef))</clef>"]
        }
        let stems = score.stems()
        var beams: [Int: [String]] = [:]
        for group in score.beamGroups {
            for (index, event) in group.events.enumerated() { beams[event] = beamTags(group.beams, at: index) }
        }
        let measures = (0..<score.barCount).map { bar in
            var lines: [String] = []
            if bar == 0 {
                lines += ["<attributes>", "  <divisions>\(Score.ticksPerQuarter)</divisions>", "  <key><fifths>\(score.key.fifths)</fifths></key>",
                          "  <time><beats>\(score.beatsPerBar)</beats><beat-type>4</beat-type></time>"]
                    + (clefs.count > 1 ? ["  <staves>\(clefs.count)</staves>"] : []) + clefs.map { "  " + $0 } + ["</attributes>"]
            }
            for staff in score.clefs.indices {
                if staff > 0 { lines += ["<backup>", "  <duration>\(score.ticksPerBar)</duration>", "</backup>"] }
                for index in score.events.indices where score.events[index].staff == staff && score.bar(of: score.events[index]) == bar {
                    lines += notes(of: index, in: score, stem: stems[index], beams: beams[index] ?? [])
                }
            }
            return measure(bar + 1, lines, isLast: bar == score.barCount - 1)
        }
        return self.score(title: title, partName: "Piano", instrument: [], measures: measures)
    }

    /// A chord is a note, then more marked as sounding with it. The order of the elements is the schema's.
    private static func notes(of index: Int, in score: Score, stem: StemDirection, beams: [String]) -> [String] {
        let event = score.events[index]
        let duration = "<duration>\(score.length(of: event))</duration>"
        let staff = score.clefs.count > 1 ? ["<staff>\(event.staff + 1)</staff>"] : []
        let voice = "<voice>\(event.staff + 1)</voice>"
        let value = event.isBarRest ? [] : ["<type>\(typeName(event.symbol.value))</type>"] + (event.symbol.isDotted ? ["<dot/>"] : [])
        guard !event.isRest else {
            return element("note", [event.isBarRest ? "<rest measure=\"yes\"/>" : "<rest/>", duration, voice] + value + staff)
        }
        return event.notes.enumerated().flatMap { place, note in
            let isTied = score.events.contains { before in
                before.staff == event.staff && before.start + score.length(of: before) == event.start
                    && before.notes.contains { $0.pitch == note.pitch && $0.isTiedToNext }
            }
            let ties = (isTied ? ["stop"] : []) + (note.isTiedToNext ? ["start"] : [])
            var lines = (place > 0 ? ["<chord/>"] : []) + pitch(note.pitch) + [duration] + ties.map { "<tie type=\"\($0)\"/>" }
            lines += [voice] + value
            if let sign = note.sign {
                let name = switch sign { case .sharp: "sharp"; case .flat: "flat"; case .natural: "natural" }
                // After the dots, before the stem.
                lines.append("<accidental>\(name)</accidental>")
            }
            if event.symbol.value != .whole { lines.append("<stem>\(stem == .up ? "up" : "down")</stem>") }
            lines += staff + (place == 0 ? beams : [])
            if !ties.isEmpty { lines += element("notations", ties.map { "<tied type=\"\($0)\"/>" }) }
            return element("note", lines)
        }
    }

    // MARK: Pieces

    private static func element(_ name: String, _ lines: [String]) -> [String] {
        ["<\(name)>"] + lines.map { "  " + $0 } + ["</\(name)>"]
    }

    private static func sign(_ clef: Clef) -> String {
        clef == .treble ? "<sign>G</sign><line>2</line>" : "<sign>F</sign><line>4</line>"
    }

    private static func beamTags(_ beams: [RhythmBeam], at index: Int) -> [String] {
        beams.filter { ($0.first...$0.last).contains(index) }.map { beam in
            let kind = switch beam.stubPointsRight {
            case true?: "forward hook"
            case false?: "backward hook"
            case nil: index == beam.first ? "begin" : index == beam.last ? "end" : "continue"
            }
            return "<beam number=\"\(beam.level)\">\(kind)</beam>"
        }
    }

    private static func score(title: String, partName: String, instrument: [String], measures: [String]) -> String {
        """
        <?xml version="1.0" encoding="UTF-8" standalone="no"?>
        <!DOCTYPE score-partwise PUBLIC "-//Recordare//DTD MusicXML 4.0 Partwise//EN" "http://www.musicxml.org/dtds/partwise.dtd">
        <score-partwise version="4.0">
          <work>
            <work-title>\(escaped(title))</work-title>
          </work>
          <identification>
            <encoding>
              <software>Middle C</software>
            </encoding>
          </identification>
          <part-list>
            <score-part id="P1">
              <part-name>\(partName)</part-name>\(instrument.map { "\n      " + $0 }.joined())
            </score-part>
          </part-list>
          <part id="P1">
        \(measures.joined(separator: "\n"))
          </part>
        </score-partwise>

        """
    }

    private static func measure(_ number: Int, _ lines: [String], isLast: Bool) -> String {
        let end = isLast ? ["<barline location=\"right\">", "  <bar-style>light-heavy</bar-style>", "</barline>"] : []
        return (["    <measure number=\"\(number)\">"] + (lines + end).map { "      " + $0 } + ["    </measure>"])
            .joined(separator: "\n")
    }

    private static func attributes(divisions: Int, fifths: Int = 0, beats: Int, beatType: Int = 4, clef: String, after: [String] = []) -> [String] {
        ["<attributes>"] + ([
            "<divisions>\(divisions)</divisions>", "<key><fifths>\(fifths)</fifths></key>",
            "<time><beats>\(beats)</beats><beat-type>\(beatType)</beat-type></time>", "<clef>\(clef)</clef>",
        ] + after).map { "  " + $0 } + ["</attributes>"]
    }

    private static func pitch(_ pitch: SpelledPitch) -> [String] {
        let alter = pitch.accidental.offset
        return ["<pitch>", "  <step>\(pitch.letter.name)</step>"]
            + (alter == 0 ? [] : ["  <alter>\(alter)</alter>"])
            + ["  <octave>\(pitch.octave)</octave>", "</pitch>"]
    }

    private static func note(_ symbol: RhythmSymbol, at index: Int, in figure: RhythmFigure) -> [String] {
        // On a one-line staff the line is written as E4.
        let sounding = symbol.isRest ? ["<rest/>"] : ["<unpitched>", "  <display-step>E</display-step>",
                                                     "  <display-octave>4</display-octave>", "</unpitched>"]
        var lines = sounding + ["<duration>\(symbol.ticks)</duration>"]
        if !symbol.isRest { lines.append("<instrument id=\"P1-I1\"/>") }
        lines += ["<voice>1</voice>", "<type>\(typeName(symbol.value))</type>"]
        if symbol.isDotted { lines.append("<dot/>") }
        if symbol.isTriplet {
            lines += ["<time-modification>", "  <actual-notes>3</actual-notes>", "  <normal-notes>2</normal-notes>", "</time-modification>"]
        }
        if !symbol.isRest {
            if symbol.value != .whole { lines.append("<stem>up</stem>") }
            lines += beamTags(figure.beams, at: index)
            if symbol.isTriplet, index == 0 || index == figure.symbols.count - 1 {
                lines += ["<notations>", "  <tuplet type=\"\(index == 0 ? "start" : "stop")\"/>", "</notations>"]
            }
        }
        return ["<note>"] + lines.map { "  " + $0 } + ["</note>"]
    }

    private static func typeName(_ value: RhythmSymbol.Value) -> String {
        switch value {
        case .sixteenth: "16th"
        case .eighth: "eighth"
        case .quarter: "quarter"
        case .half: "half"
        case .whole: "whole"
        }
    }

    static func escaped(_ text: String) -> String {
        text.replacing("&", with: "&amp;").replacing("<", with: "&lt;").replacing(">", with: "&gt;")
    }
}
