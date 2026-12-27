/// Writes exercises as MusicXML 4.0 (one part, partwise), which notation programs and many DAWs open.
public enum MusicXML {
    /// A rhythm on a one-line percussion staff, with its tempo.
    public static func document(for pattern: RhythmPattern, bpm: Int, title: String) -> String {
        var measures: [String] = []
        for bar in pattern.bars.indices {
            var lines: [String] = []
            if bar == 0 {
                lines += attributes(divisions: 4, beats: pattern.beatsPerBar, clef: "<sign>percussion</sign>",
                                    after: ["<staff-details>", "  <staff-lines>1</staff-lines>", "</staff-details>"])
                lines += ["<direction placement=\"above\">", "  <direction-type>", "    <metronome>",
                          "      <beat-unit>quarter</beat-unit>", "      <per-minute>\(bpm)</per-minute>", "    </metronome>",
                          "  </direction-type>", "  <sound tempo=\"\(bpm)\"/>", "</direction>"]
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

    /// A phrase as quarter notes in 4/4, the last bar filled up with rests.
    public static func document(for phrase: PhraseItem, title: String) -> String {
        let beats = 4
        let barCount = (phrase.pitches.count + beats - 1) / beats
        let clef = phrase.clef == .treble ? "<sign>G</sign><line>2</line>" : "<sign>F</sign><line>4</line>"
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

    // MARK: Pieces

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

    private static func attributes(divisions: Int, fifths: Int = 0, beats: Int, clef: String, after: [String] = []) -> [String] {
        ["<attributes>"] + ([
            "<divisions>\(divisions)</divisions>", "<key><fifths>\(fifths)</fifths></key>",
            "<time><beats>\(beats)</beats><beat-type>4</beat-type></time>", "<clef>\(clef)</clef>",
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
        var lines = sounding + ["<duration>\(symbol.length)</duration>"]
        if !symbol.isRest { lines.append("<instrument id=\"P1-I1\"/>") }
        lines += ["<voice>1</voice>", "<type>\(typeName(symbol.value))</type>"]
        if symbol.isDotted { lines.append("<dot/>") }
        if !symbol.isRest {
            if symbol.value != .whole { lines.append("<stem>up</stem>") }
            for beam in figure.beams where (beam.first...beam.last).contains(index) {
                let kind = switch beam.stubPointsRight {
                case true?: "forward hook"
                case false?: "backward hook"
                case nil: index == beam.first ? "begin" : index == beam.last ? "end" : "continue"
                }
                lines.append("<beam number=\"\(beam.level)\">\(kind)</beam>")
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
