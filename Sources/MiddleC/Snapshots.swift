import AppKit
import MiddleCCore
import SwiftUI

/// Renders the custom-drawn views to PNG files (`MiddleC --snapshot <dir>`), in light and dark mode.
/// With a word after the folder, only the sheets whose names begin with it.
@MainActor
enum Snapshots {
    static func render(to directory: URL, only prefix: String = "") {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let sheets: [(String, AnyView)] = [("sheet", AnyView(sheet)), ("stats", AnyView(statsSheet)),
                                           ("harmony", AnyView(harmonySheet)), ("sprint", AnyView(sprintSheet)),
                                           ("lesson", AnyView(lessonSheet)), ("lesson-keys", AnyView(lessonKeysSheet)),
                                           ("chords", AnyView(chordSheet)), ("intervals", AnyView(intervalSheet)),
                                           ("scales", AnyView(scaleSheet)),
                                           ("scale-practice", AnyView(scaleRunSheet)), ("first-tunes", AnyView(firstTunesSheet)), ("backing", AnyView(backingSheet)), ("dynamics", AnyView(dynamicsSheet)), ("connection", AnyView(connectionSheet)), ("ornaments", AnyView(ornamentSheet)), ("cross-rhythm", AnyView(crossRhythmSheet)), ("look-back", AnyView(lookBackSheet)), ("endless", AnyView(endlessSheet)), ("endless-more", AnyView(endlessMoreSheet)), ("new-names", AnyView(newNameSheet)),
                                           ("chord-mode", AnyView(chordModeSheet)),
                                           ("cheatsheets", AnyView(cheatSheetSheet(
                                               NoteIdentificationLessons.all + KeyboardGeographyLessons.all
                                                   + PlayBackLessons.all + IntervalLessons.all + ScaleLessons.all))),
                                           ("cheatsheets-2", AnyView(cheatSheetSheet(
                                               ChordLessons.all + KeySignatureLessons.all + SightReadingLessons.all))),
                                           ("cheatsheets-3", AnyView(cheatSheetSheet(
                                               ScalePracticeLessons.all + DrumLessons.all + FirstTunesLessons.all + BackingLessons.all + DynamicsLessons.all + ConnectionLessons.all + TechniqueLessons.all))),
                                           ("cheatsheets-4", AnyView(cheatSheetSheet(RhythmLessons.all + OrnamentLessons.all + CrossRhythmLessons.all))),
                                           ("lesson-scores", AnyView(lessonScoreSheet)),
                                           ("keys", AnyView(keySignatureSheet)),
                                           ("key-mode", AnyView(keySignatureModeSheet)),
                                           ("phrases", AnyView(phraseSheet)), ("score", AnyView(scoreSheet)), ("hands", AnyView(handsSheet)), ("song", AnyView(songSheet)), ("song-touch", AnyView(songTouchSheet)), ("drums", AnyView(drumSheet)),
                                           ("rhythm", AnyView(rhythmSheet)), ("rhythm-mode", AnyView(rhythmModeSheet)),
                                           ("today", AnyView(todaySheet)), ("progress", AnyView(progressSheet))] + includedSongs + [("songs-fitted", AnyView(fittedSong)), ("songs-fingers", AnyView(fingeredSongs))]
        // The printed page, US Letter, for checking the print layout.
        if let pdf = CheatSheetPrinter.pdf(for: NoteIdentificationLessons.bassClef, paper: CGSize(width: 612, height: 792)) {
            let url = directory.appendingPathComponent("cheatsheet-print.pdf")
            do { try pdf.write(to: url); print("Wrote \(url.path)") } catch { print("cheatsheet-print.pdf: \(error)") }
        }
        // MusicXML exports, for opening in a notation program or checking against the schema.
        var rng = SeededRandomNumberGenerator(seed: 4)
        let scores = [("rhythm-figures", ExportableScore(RhythmPattern(beatsPerBar: 4, bars: [
            [.quarter, .quarterRest, .half], [.dottedHalf, .quarter], [.whole], [.eighths, .offbeatEighth, .dottedQuarterEighth],
            [.eighthQuarterEighth, .sixteenths, .eighthTwoSixteenths],
            [.twoSixteenthsEighth, .dottedEighthSixteenth, .sixteenthEighthSixteenth, .quarter]])!, bpm: 70)),
            ("rhythm-triplets", ExportableScore(RhythmPattern(beatsPerBar: 4, bars: [[.eighthTriplet, .quarterEighthTriplet, .quarterTriplet]])!, bpm: 70)),
            ("rhythm-6-8", ExportableScore(RhythmPattern(beatsPerBar: 2, bars: [[.compoundEighths, .compoundLongShort], [.compoundDotted, .compoundRest]])!, bpm: 55)),
            ("rhythm-3-4", ExportableScore(RhythmGenerator(level: .sixteenths, beatsPerBar: 3, barCount: 4)
                .pattern(stats: StatsBook(), excluding: nil, using: &rng), bpm: 90)),
            ("phrase", ExportableScore(PhraseItem(clef: .bass, key: KeySignature(fifths: 1)!,
                                                  pitches: "D3 E3 F#3 G3 B2 A2 G2".split(separator: " ").map { p(String($0)) }))),
            ("both-hands", ExportableScore(handsPhrase(.turns, seed: 1))),
            ("two-staves", ExportableScore(twoStaves, title: "Two staves")),
            ("phrase-rhythm", ExportableScore(melody(.bass, 1, "D3 E3 F#3 G3 B2 A2 G2", [[.quarter, .eighths, .half], [.dottedQuarterEighth, .half]]))),
            ("phrase-flats", ExportableScore(PhraseItem(clef: .treble, key: KeySignature(fifths: -3)!,
                                                        pitches: "G4 Ab4 Bb4 Eb4".split(separator: " ").map { p(String($0)) })))]
        for (name, score) in scores {
            let url = directory.appendingPathComponent("\(name).musicxml")
            do { try score.xml.write(to: url, atomically: true, encoding: .utf8); print("Wrote \(url.path)") } catch { print("\(name): \(error)") }
        }
        for (sheetName, content) in sheets where sheetName.hasPrefix(prefix) {
        for scheme in [ColorScheme.light, .dark] {
            let name = "\(sheetName)-\(scheme == .light ? "light" : "dark").png"
            let view = content
                .padding(20)
                .frame(width: 900)
                .background(Color(nsColor: .windowBackgroundColor))
                .environment(\.colorScheme, scheme)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            guard let image = renderer.nsImage,
                  let tiff = image.tiffRepresentation,
                  let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else {
                print("Could not render \(name)")
                continue
            }
            let url = directory.appendingPathComponent(name)
            do { try png.write(to: url); print("Wrote \(url.path)") } catch { print("\(name): \(error)") }
        }
        }
    }

    /// Today: a year of made-up practice (the oldest days from before times were kept), and a first day.
    private static var todaySheet: some View {
        var rng = SeededRandomNumberGenerator(seed: 12)
        let calendar = Calendar.current, today = Date.now
        var days: [String: [String: PracticeActivity]] = [:]
        for back in 0..<330 where Double.random(in: 0..<1, using: &rng) < (back < 60 ? 0.8 : 0.45) {
            var activity = PracticeActivity()
            if back < 250 {
                activity.answers = Int.random(in: 5...150, using: &rng)
                activity.seconds = Double(activity.answers) * Double.random(in: 3...12, using: &rng)
            }
            days[PracticeDay(calendar.date(byAdding: .day, value: -back, to: today)!, calendar: calendar).id] = ["noteID": activity]
        }
        let year = (try? JSONDecoder().decode(PracticeHistory.self, from: JSONEncoder().encode(days))) ?? PracticeHistory()
        var first = PracticeHistory()
        first.record(mode: "noteID", seconds: 40, on: PracticeDay(today, calendar: calendar))
        return VStack(spacing: 40) {
            TodayContent(history: year, today: today)
            TodayContent(history: first, today: today)
        }
    }

    /// Progress: every mode over a month and a year (results kept only lately), and nothing at all.
    private static var progressSheet: some View {
        var rng = SeededRandomNumberGenerator(seed: 30)
        let calendar = Calendar.current, today = Date.now
        var days: [String: [String: PracticeActivity]] = [:]
        var book = StatsBook()
        for (index, mode) in PracticeMode.practised(on: .piano).dropLast(2).enumerated() {
            for back in 0..<(max(30, 330 - index * 40)) where Double.random(in: 0..<1, using: &rng) < 0.3 {
                var activity = PracticeActivity()
                activity.answers = Int.random(in: 5...60, using: &rng)
                activity.seconds = Double(activity.answers) * Double.random(in: 3...12, using: &rng)
                if back < 150 {
                    activity.judged = activity.answers
                    activity.correct = Int(Double(activity.answers) * (0.92 - Double(back) / 400) * Double.random(in: 0.85...1, using: &rng))
                }
                days[PracticeDay(calendar.date(byAdding: .day, value: -back, to: today)!, calendar: calendar).id, default: [:]][mode.id] = activity
            }
            for item in 0..<20 {
                var stats = NoteStats()
                stats.attempts = Int.random(in: 1...25, using: &rng)
                stats.correct = Int.random(in: stats.attempts / 2...stats.attempts, using: &rng)
                stats.averageResponseTime = Double.random(in: 1...4, using: &rng)
                book.entries["\(mode.id):item\(item)"] = stats
            }
        }
        book.history = (try? JSONDecoder().decode(PracticeHistory.self, from: JSONEncoder().encode(days))) ?? PracticeHistory()
        book.keep(Array(Milestone.all.prefix(2)), on: nil)
        book.keep(Array(Milestone.all.prefix(5)), on: PracticeDay(today, calendar: calendar))
        return VStack(spacing: 40) {
            MilestoneCard(milestone: Milestone.all[2])
            ForEach([true, false], id: \.self) { isReached in
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(52)), count: 14)) {
                    ForEach(Milestone.all) { MilestoneBadge(milestone: $0, isReached: isReached) }
                }
            }
            MilestoneSection(book: book, instrument: .piano, showsAll: true)
            ProgressContent(book: book, instrument: .piano, period: .month, mode: .constant(""), today: today)
            ProgressContent(book: book, instrument: .piano, period: .year, mode: .constant("noteID"), today: today)
            ProgressContent(book: StatsBook(), instrument: .drums, period: .quarter, mode: .constant(""), today: today)
        }
    }

    /// Rhythm Reading's lesson drawings and statistics.
    private static var rhythmModeSheet: some View {
        var rng = SeededRandomNumberGenerator(seed: 21)
        var book = StatsBook()
        for key in RhythmLevel.offbeats.figures.map(\.statsKey) + RhythmFigure.swung.map({ $0.statsKey(.swing) }) {
            var stats = NoteStats()
            stats.attempts = Int.random(in: 3...20, using: &rng)
            stats.correct = Int.random(in: 0...stats.attempts, using: &rng)
            stats.averageResponseTime = Double.random(in: 0.01...0.09, using: &rng)
            book.entries[key] = stats
        }
        var settings = RhythmSettings()
        (settings.level, settings.feel) = (.offbeats, .swing)
        let drawings = RhythmLessons.all.flatMap { lesson in
            lesson.steps.enumerated().compactMap { index, step in step.rhythm.map { ("\(lesson.title) \(index + 1)", $0) } }
        }
        return VStack(alignment: .leading, spacing: 20) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(drawings.indices, id: \.self) { i in
                    VStack(spacing: 2) {
                        Text(drawings[i].0).font(.caption2).foregroundStyle(.secondary)
                        RhythmStaffView(pattern: drawings[i].1.pattern, labels: drawings[i].1.labels).frame(height: 110)
                    }
                    .background(.background, in: .rect(cornerRadius: 6))
                }
            }
            RhythmHeatmap(settings: settings, book: book)
        }
    }

    /// Rhythm Reading: every figure, the practice sizes, and a played rhythm with each kind of result.
    private static var rhythmSheet: some View {
        let patterns: [(String, RhythmPattern)] = [
            ("Quarters, halves, rests", RhythmPattern(beatsPerBar: 4, bars: [[.quarter, .quarterRest, .half], [.dottedHalf, .quarter]])!),
            ("Whole, eighths", RhythmPattern(beatsPerBar: 4, bars: [[.whole], [.eighths, .offbeatEighth, .quarter, .eighths]])!),
            ("Dotted and off-beat", RhythmPattern(beatsPerBar: 4, bars: [[.dottedQuarterEighth, .eighthQuarterEighth],
                                                                         [.eighthQuarterEighth, .quarterRest, .quarter]])!),
            ("Sixteenths, 3/4", RhythmPattern(beatsPerBar: 3, bars: [[.sixteenths, .eighthTwoSixteenths, .twoSixteenthsEighth],
                                                                     [.dottedEighthSixteenth, .sixteenthEighthSixteenth, .quarter]])!),
            ("Swing, two lines", RhythmPattern(beatsPerBar: 4, bars: [[.quarter, .eighths, .half], [.dottedQuarterEighth, .half], [.quarter, .eighths, .half], [.offbeatEighth, .eighths, .half]], feel: .swing)!),
            ("Light swing", RhythmPattern(beatsPerBar: 4, bars: [[.eighths, .eighths, .eighths, .quarter]], feel: .light)!),
            ("2/4", RhythmPattern(beatsPerBar: 2, bars: [[.quarter, .eighths], [.half]])!),
            ("Densest: sixteenths throughout", RhythmPattern(beatsPerBar: 4, bars: Array(repeating: Array(repeating: .sixteenths, count: 4), count: 2))!),
            ("Triplets", RhythmPattern(beatsPerBar: 4, bars: [[.eighthTriplet, .quarterEighthTriplet, .quarterTriplet], [.eighths, .eighthTriplet, .half]])!),
            ("6/8", RhythmPattern(beatsPerBar: 2, bars: [[.compoundEighths, .compoundLongShort], [.compoundDotted, .compoundRest]])!),
            ("12/8", RhythmPattern(beatsPerBar: 4, bars: [[.compoundHold, .compoundBeat, .compoundEighths]])!),
            ("Four bars", RhythmPattern(beatsPerBar: 4, bars: [[.quarter, .eighths, .half], [.sixteenths, .quarter, .quarterRest, .quarter],
                                                                [.dottedQuarterEighth, .half], [.eighths, .eighths, .half]])!),
        ]
        let played = RhythmPattern(beatsPerBar: 4, bars: [[.quarter, .eighths, .offbeatEighth, .quarter], [.dottedQuarterEighth, .half]])!
        func run(offsets: [Double?], extra: [Double] = []) -> RhythmRun {
            let start = ContinuousClock.now
            var run = RhythmRun(pattern: played, grid: BeatGrid(start: start, bpm: 60))
            let taps = zip(played.onsets, offsets).compactMap { beat, offset in offset.map { beat + $0 } } + extra
            for tap in taps.sorted() { run.handle(noteOnAt: start + .seconds(tap)) }
            run.advance(to: run.end + .seconds(1))
            return run
        }
        let runs = [run(offsets: [0, 0.01, -0.02, 0, 0.03, 0, 0.01, 0]),
                    run(offsets: [0, -0.1, 0.02, nil, 0.09, 0, 0.12, 0.05], extra: [2.02])]
        return VStack(alignment: .leading, spacing: 14) {
            ForEach(patterns.indices, id: \.self) { i in
                VStack(alignment: .leading, spacing: 2) {
                    Text(patterns[i].0).font(.caption).foregroundStyle(.secondary)
                    RhythmStaffView(pattern: patterns[i].1)
                        .frame(height: patterns[i].1.bars.count > 2 ? 280 : 140).background(.quaternary.opacity(0.3))
                }
            }
            ForEach(runs.indices, id: \.self) { i in
                VStack(spacing: 8) {
                    RhythmStaffView(pattern: played, results: runs[i].judge.results).frame(height: 140)
                    RhythmFeedback(run: runs[i])
                }
            }
        }
    }

    /// Music with note values: melodies as Sight-Reading Phrases asks them, then what only two staves and chords need.
    static func melody(_ clef: Clef, _ fifths: Int, _ names: String, beats: Int = 4, _ bars: [[RhythmFigure]]) -> PhraseItem {
        PhraseItem(clef: clef, key: KeySignature(fifths: fifths)!, pitches: names.split(separator: " ").map { p(String($0)) },
                   rhythm: RhythmPattern(beatsPerBar: beats, bars: bars)!)
    }

    /// Both hands, with chords, ties, a dotted chord, a rest for a whole bar and signs.
    static let twoStaves: Score = {
        @MainActor func event(_ staff: Int, _ start: Int, _ symbol: RhythmSymbol, _ names: String = "", tied: Bool = false, sign: AccidentalSign? = nil) -> Score.Event {
            Score.Event(staff: staff, start: start, symbol: symbol,
                        notes: names.split(separator: " ").map { Score.Note(p(String($0)), sign: sign, isTiedToNext: tied) })
        }
        let rest = RhythmSymbol(.whole, rest: true)
        return Score(clefs: [.treble, .bass], key: KeySignature(fifths: -1)!, beatsPerBar: 4, barCount: 4, events: [
            event(0, 0, .init(.quarter), "F4 A4 C5"), event(0, 12, .init(.eighth), "D5"), event(0, 18, .init(.eighth), "C5"),
            event(0, 24, .init(.half, dotted: false), "Bb4", tied: true),
            event(1, 0, .init(.half), "F2 C3"), event(1, 24, .init(.half), "G2 Bb2"),
            event(0, 48, .init(.half, dotted: true), "Bb4 E5"), event(0, 84, .init(.quarter), "F#5", sign: .sharp),
            event(1, 48, .init(.eighth), "C3"), event(1, 54, .init(.eighth), "E3"), event(1, 60, .init(.eighth), "G3"), event(1, 66, .init(.eighth), "E3"),
            event(1, 72, .init(.half), "C3"),
            event(0, 96, .init(.sixteenth), "G5"), event(0, 99, .init(.sixteenth), "F5"), event(0, 102, .init(.eighth), "E5"),
            event(0, 108, .init(.eighth, rest: true)), event(0, 114, .init(.eighth), "D4"), event(0, 120, .init(.half), "E4 F4 G4"),
            Score.Event(staff: 1, start: 96, symbol: rest, notes: [], isBarRest: true),
            event(0, 144, .init(.whole), "F4 A4"), event(1, 144, .init(.whole), "F2 F3"),
        ])
    }()

    private static var scoreSheet: some View {
        let phrases = [
            melody(.bass, 1, "D3 E3 F#3 G3 B2 A2 G2", [[.quarter, .eighths, .half], [.dottedQuarterEighth, .half]]),
            melody(.treble, -3, "G4 Ab4 Bb4 C5 D5 Eb5", beats: 3, [[.offbeatEighth, .eighths, .quarter], [.dottedHalf], [.dottedHalf]]),
            melody(.bass, 0, "E2 G2 C3 A3 C4 B3 C4", [[.eighthQuarterEighth, .quarterRest, .quarter], [.quarter, .quarter, .half]]),
        ]
        let marks: [TempoResult.Mark?] = [.right, .early, .late, .wrongKey, .missed, .right, nil]
        return VStack(spacing: 14) {
            PhraseStaff(item: phrases[0], played: [50, 52], isFinished: false).frame(height: 200)
            ScoreView(score: phrases[0].score!, colors: colors(marks, in: phrases[0].score!),
                      symbols: symbols(marks, in: phrases[0].score!)).frame(height: 200)
            ForEach(1..<3, id: \.self) { ScoreView(score: phrases[$0].score!).frame(height: 180) }
            ScoreView(score: twoStaves, cursor: 60).frame(height: 300)
            ScoreView(score: twoStaves, spacing: 10).frame(width: 460, height: 640)
        }
    }

    /// Made up.
    private static var drumBook: StatsBook {
        var rng = SeededRandomNumberGenerator(seed: 3)
        var book = StatsBook()
        func add(_ key: String, _ seconds: ClosedRange<Double>, offset: Double? = nil) {
            var stats = NoteStats()
            for _ in 0..<10 {
                stats.record(isCorrect: Int.random(in: 0..<5, using: &rng) > 0, responseTime: .seconds(.random(in: seconds, using: &rng)),
                             offset: offset.map { .seconds($0) }, at: .now)
            }
            book.entries[key] = stats
        }
        for piece in DrumKitSize.common.pieces.prefix(8) { add(DrumPieceItem.statsKey(piece), 0.8...4) }
        for groove in Groove.all.prefix(6) { add(groove.statsKey, 0.01...0.07) }
        for (piece, offset) in [(DrumPiece.kick, -0.002), (.snare, 0.024), (.closedHat, -0.017), (.clap, 0.009)] {
            add(Groove.hitKey(piece), 0.01...0.05, offset: offset)
        }
        return book
    }

    /// Finger Drumming's two screens: looking for a pad, and a groove halfway through with mistakes.
    private static var drumSheet: some View {
        let layout = PadLayout.generalMIDI
        let groove = Groove.groove(id: "rockPush")!
        let marks: [Groove.Cell: TempoResult.Mark] = Dictionary(uniqueKeysWithValues: groove.hits.filter { $0.step < 9 }.map {
            ($0, $0 == .init(.snare, 4) ? .late : $0 == .init(.closedHat, 6) ? .missed : .right)
        })
        let keys = Dictionary(uniqueKeysWithValues: groove.pieces.compactMap { piece in
            layout.pad(for: piece).map { (piece, PadTypingKeyboard.labels[$0]) }
        })
        return VStack(spacing: 24) {
            VStack(spacing: 18) {
                Text("Open Hi-Hat").font(.system(size: 72, weight: .semibold, design: .rounded))
                Text(layout.hint(for: .openHat, hit: .clap, isShown: true)).font(.title3).foregroundStyle(.secondary)
                Divider()
                PadGridView(layout: layout, marks: [.openHat: .green], showsNames: false).frame(width: 460, height: 230)
            }
            Divider().padding(.vertical, 12)
            VStack(spacing: 18) {
                Text(groove.title).font(.title2.weight(.semibold))
                StepGridView(groove: groove, marks: marks, playhead: 9, keyLabels: keys)
                HStack(spacing: 10) {
                    Button("Stop", systemImage: "stop.fill") {}
                    Button("75 BPM", systemImage: "metronome") {}
                    Button("Listen", systemImage: "speaker.wave.2") {}
                }
                Divider()
                PadGridView(layout: layout, heldNotes: [42]).frame(width: 460, height: 230)
            }
            StepGridView(groove: Groove.groove(id: "tomFill")!, playhead: 20, keyLabels: keys, rowHeight: 20).frame(width: 690)
            VStack(alignment: .leading, spacing: 24) {
                PadHeatmap(book: drumBook)
                GrooveHeatmaps(book: drumBook)
            }.frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// What only songs have: a pickup, 6/8, two voices on a staff, triplets with and without a beam, a tie over a line break.
    /// Signs on the page, over line breaks too, and how strong a run was.
    private static var songTouchSheet: some View {
        let pieces = ["included:prelude-e-minor", "included:candeur"].compactMap { id in try? IncludedSong.all.first { $0.id == id }?.song() }
        return VStack(alignment: .leading, spacing: 30) {
            ForEach(pieces, id: \.title) { song in
                let engraver = ScoreEngraver(score: song.score), systems = Array(engraver.systems(width: 96))
                VStack(spacing: 0) {
                    ForEach(0..<min(5, systems.count), id: \.self) { ScoreLineView(engraver: engraver, systems: systems, index: $0, spacing: 9) }
                }
            }
            if let score = pieces.first?.score, let touch = playedTouch(score) { SongTouchView(touch: touch, score: score).frame(width: 440) }
        }
        .frame(width: 900)
    }

    /// Louder and louder, with the left hand well back, whatever the signs say.
    private static func playedTouch(_ score: Score) -> SongTouch? {
        let passage = SongPassage(score)
        let velocities = passage.moments.enumerated().map { index, moment in
            (index, Dictionary(uniqueKeysWithValues: moment.keys.map { ($0, 40 + 30 * index / passage.moments.count + ($0 == moment.keys.max() ? 25 : 0) + index % 5) }))
        }
        return SongTouch(passage, velocities: Dictionary(uniqueKeysWithValues: velocities), range: .usual)
    }

    private static var songSheet: some View {
        @MainActor func event(_ staff: Int, _ start: Int, _ symbol: RhythmSymbol, _ names: String = "", voice: Int = 0, tied: Bool = false) -> Score.Event {
            Score.Event(staff: staff, start: start, symbol: symbol,
                        notes: names.split(separator: " ").map { Score.Note(p(String($0)), isTiedToNext: tied) }, voice: voice)
        }
        let eighth = RhythmSymbol(.eighth), triplet = RhythmSymbol(.eighth, triplet: true), wide = RhythmSymbol(.quarter, triplet: true)
        let rest = RhythmSymbol(.whole, rest: true)
        let voices = Score(clefs: [.treble, .bass], key: KeySignature(fifths: 2)!, beatsPerBar: 4, beatUnit: 4, barLines: [0, 12, 60, 108, 156], events: [
            event(0, 0, eighth, "A4"), event(0, 6, eighth, "B4"),
            Score.Event(staff: 1, start: 0, symbol: rest, notes: [], isBarRest: true),
            event(0, 12, .init(.half), "D5"), event(0, 36, .init(.quarter), "E5"), event(0, 48, .init(.quarter, rest: true)),
            event(0, 12, .init(.quarter), "F#4", voice: 1), event(0, 24, .init(.quarter, rest: true), voice: 1), event(0, 36, .init(.half), "G4", voice: 1),
            event(1, 12, .init(.whole), "D3 A3"),
            event(0, 60, triplet, "F#4"), event(0, 64, triplet, "A4"), event(0, 68, triplet, "D5"), event(0, 72, .init(.quarter), "F#5"),
            event(0, 84, wide, "E5"), event(0, 92, wide, "D5"), event(0, 100, wide, "C#5"),
            event(1, 60, .init(.whole), "A2 E3", tied: true), event(1, 108, .init(.whole), "A2 E3"), event(0, 108, .init(.whole), "C#5 E5 A5"),
        ])
        let six = Score(clefs: [.treble], key: .none, beatsPerBar: 6, beatUnit: 8, barLines: [0, 36, 72], events:
            zip(0..., ["G4", "C5", "E5", "G5", "E5", "C5"]).map { event(0, $0 * 6, eighth, $1) } + [event(0, 36, .init(.half, dotted: true), "D5")])
        let engraver = ScoreEngraver(score: voices)
        let systems = [0..<3, 3..<4]
        return VStack(spacing: 14) {
            ScoreView(score: voices).frame(height: 280)
            ForEach(0..<2, id: \.self) {
                ScoreLineView(engraver: engraver, systems: systems, index: $0, cursor: 60, passage: 1..<2, spacing: 9)
            }
            ScoreView(score: six).frame(height: 170)
        }
    }

    /// The songs that come with the app, whole, smaller than in the window. A few to a sheet: an image can be at most 16384 pixels tall.
    private static var includedSongs: [(String, AnyView)] {
        let spacing: CGFloat = 5
        return SongLibrary.included.flatMap { level, items in
            var pages: [[SongLibrary.Item]] = [], room: CGFloat = 0
            for item in items {
                let height = ScoreEngraver(score: item.song.score).height(width: 860, spacing: spacing) + 70
                if height > room { pages.append([]); room = 7500 }
                pages[pages.count - 1].append(item)
                room -= height
            }
            return pages.enumerated().map { ("songs-\(level)-\($0 + 1)", AnyView(songSheet($1, spacing: spacing))) }
        }
    }

    /// Für Elise as written, and for 49 keys.
    private static var fittedSong: some View {
        let item = SongLibrary.included.flatMap(\.items).first { $0.id == "included:elise-2" }!
        var song = item.song
        song.score = song.score.fitted(to: KeyboardSize.keys49.range)
        return songSheet([item, SongLibrary.Item(id: "fitted", url: nil, song: song)], spacing: 5)
    }

    /// Suggested fingers: an easy one, chords, and something fast.
    private static var fingeredSongs: some View {
        let ids = ["twinkle-2", "minuet", "elise-2"]
        let items = SongLibrary.included.flatMap(\.items)
        return songSheet(ids.compactMap { id in items.first { $0.id == "included:\(id)" } }, spacing: 7, showsFingers: true)
    }

    private static func songSheet(_ items: [SongLibrary.Item], spacing: CGFloat, showsFingers: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            ForEach(items) { item in
                let engraver = ScoreEngraver(score: item.song.score, fingers: showsFingers ? SongFingering(item.song.score).shown : nil)
                let systems = engraver.systems(width: 860 / spacing - 1)
                SongRow(item: item, best: nil)
                VStack(spacing: 0) {
                    ForEach(systems.indices, id: \.self) { ScoreLineView(engraver: engraver, systems: systems, index: $0, spacing: spacing) }
                }
            }
        }
    }

    /// Phrases for both hands, made up as in practice.
    private static func handsPhrase(_ hands: PhraseHands, seed: UInt64, rhythm: RhythmLevel? = nil, signs: Int = 2) -> PhraseItem {
        var settings = PracticeSettings()
        settings.sightReading.hands = hands
        settings.sightReading.rhythm = rhythm
        settings.keySignatures.maxAccidentals = signs
        var rng = SeededRandomNumberGenerator(seed: seed)
        return settings.nextPhrase(stats: StatsBook(), excluding: nil, using: &rng)!
    }

    private static var handsSheet: some View {
        let turns = handsPhrase(.turns, seed: 1), together = handsPhrase(.together, seed: 2, rhythm: .eighths)
        var wrong = together.pitches.map(\.midiNumber)
        wrong.insert(wrong[1] + 2, at: 1)
        let states: [(String, PhraseItem, [Int], Bool)] = [
            ("Taking turns", turns, turns.pitches.prefix(3).map(\.midiNumber), false),
            ("Together, finished after a slip", together, wrong, true),
            ("Together, half of the first notes played", handsPhrase(.together, seed: 5, signs: 4),
             [handsPhrase(.together, seed: 5, signs: 4).pitches[0].midiNumber], false),
            ("Taking turns, off the beat", handsPhrase(.turns, seed: 8, rhythm: .offbeats), [], false),
        ]
        return VStack(alignment: .leading, spacing: 14) {
            ForEach(states.indices, id: \.self) { i in
                Text(states[i].0).font(.caption).foregroundStyle(.secondary)
                PhraseStaff(item: states[i].1, played: states[i].2, isFinished: states[i].3).frame(height: 280)
            }
        }
    }

    private static func noteEvents(_ score: Score) -> [Int] { score.events.indices.filter { !score.events[$0].isRest } }
    private static func colors(_ marks: [TempoResult.Mark?], in score: Score) -> [Int: [Color]] {
        Dictionary(uniqueKeysWithValues: zip(noteEvents(score), marks.map { [$0?.color ?? .primary] }))
    }
    private static func symbols(_ marks: [TempoResult.Mark?], in score: Score) -> [Int: String] {
        Dictionary(uniqueKeysWithValues: zip(noteEvents(score), marks).compactMap { event, mark in mark?.symbol.map { (event, $0) } })
    }

    /// Sight-Reading Phrases: waiting, part way with a missed note, finished; long phrases with wide signatures.
    private static var phraseSheet: some View {
        func phrase(_ clef: Clef, _ fifths: Int, _ names: String) -> PhraseItem {
            PhraseItem(clef: clef, key: KeySignature(fifths: fifths)!, pitches: names.split(separator: " ").map { p(String($0)) })
        }
        let g = phrase(.bass, 1, "D3 E3 F#3 G3 B2 A2 G2")
        let states: [(String, PhraseItem, [Int], Bool)] = [
            ("Waiting", g, [], false),
            ("Two right, third missed, still waiting for it", g, [50, 52, 53], false),
            ("Moved on: the missed note is orange", g, [50, 52, 53, 54, 55], false),
            ("Finished with every note right", g, g.pitches.map(\.midiNumber), true),
            ("Four notes, C major, treble", phrase(.treble, 0, "E4 D4 E4 C4"), [], false),
            ("Eight notes, 7 flats, ledger lines", phrase(.bass, -7, "Eb2 Fb2 Gb2 Bb2 Cb3 Ab3 Bb3 Cb4"), [39], false),
        ]
        var rng = SeededRandomNumberGenerator(seed: 21)
        var book = StatsBook()
        for fifths in -2...2 {
            var stats = NoteStats()
            stats.attempts = Int.random(in: 3...20, using: &rng)
            stats.correct = Int.random(in: 0...stats.attempts, using: &rng)
            book.entries[PhraseItem.statsKey(clef: .bass, key: KeySignature(fifths: fifths)!)] = stats
        }
        return VStack(alignment: .leading, spacing: 20) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ForEach(states.indices, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(states[i].0).font(.caption).foregroundStyle(.secondary)
                        PhraseStaff(item: states[i].1, played: states[i].2, isFinished: states[i].3)
                            .frame(height: 180).background(.quaternary.opacity(0.3))
                    }
                }
            }
            lessonStaffs(SightReadingLessons.all)
            PhraseHeatmap(settings: PracticeSettings(), book: book)
        }
    }

    /// Every major key's signature in both clefs (sharps, then flats), and notes written in a key: signs only
    /// where the key doesn't supply them, naturals where a note leaves it.
    private static var keySignatureSheet: some View {
        let keys = (0...7).map { KeySignature(fifths: $0)! } + (1...7).map { KeySignature(fifths: -$0)! }
        func pitches(_ names: String...) -> [StaffNote] { names.map { StaffNote(pitch: SpelledPitch($0)!) } }
        let g = KeySignature(fifths: 1)!, eFlat = KeySignature(fifths: -3)!
        return VStack(spacing: 12) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 6) {
                ForEach(keys, id: \.fifths) { key in
                    VStack(spacing: 0) {
                        Text(verbatim: "\(key.majorTonic) major · \(key.minorTonic) minor").font(.caption2).foregroundStyle(.secondary)
                        StaffView(kind: .single(.treble), events: [], key: key).frame(height: 70)
                        StaffView(kind: .single(.bass), events: [], key: key).frame(height: 70)
                    }
                    .padding(4)
                    .background(.background, in: .rect(cornerRadius: 6))
                }
            }
            HStack(spacing: 12) {
                VStack(spacing: 2) {
                    Text("G major: F♯ (no sign), F (♮), C♯, G").font(.caption2).foregroundStyle(.secondary)
                    StaffView(kind: .single(.treble),
                              events: [StaffEvent(clef: .treble, notes: pitches("F#5")), StaffEvent(clef: .treble, notes: pitches("F5")),
                                       StaffEvent(clef: .treble, notes: pitches("C#5")), StaffEvent(clef: .treble, notes: pitches("G4"))],
                              key: g)
                }
                VStack(spacing: 2) {
                    Text("E♭ major: E♭ G B♭, then B♮ D F in the bass").font(.caption2).foregroundStyle(.secondary)
                    StaffView(kind: .single(.bass),
                              events: [StaffEvent(clef: .bass, notes: pitches("Eb3", "G3", "Bb3")),
                                       StaffEvent(clef: .bass, notes: pitches("B2", "D3", "F3"))],
                              key: eFlat)
                }
            }
            .frame(height: 150)
            HStack(spacing: 12) {
                VStack(spacing: 2) {
                    Text("Grand staff, D major, F♯ middle C area").font(.caption2).foregroundStyle(.secondary)
                    StaffView(kind: .grand, note: PracticeItem(pitch: SpelledPitch("F#4")!, clef: .treble),
                              key: KeySignature(fifths: 2)!)
                }
                VStack(spacing: 2) {
                    Text("Grand staff, C♭ major (7 flats)").font(.caption2).foregroundStyle(.secondary)
                    StaffView(kind: .grand, note: PracticeItem(pitch: SpelledPitch("Cb3")!, clef: .bass),
                              key: KeySignature(fifths: -7)!)
                }
            }
            .frame(height: 260)
        }
    }

    /// Key Signatures mode: its lesson staffs (signatures drawn by the lesson staff) and the heatmap with
    /// random stats.
    private static var keySignatureModeSheet: some View {
        var rng = SeededRandomNumberGenerator(seed: 21)
        var book = StatsBook()
        var settings = KeySignatureSettings()
        settings.qualities = [.major, .minor]
        for fifths in -4...4 {
            let key = KeySignature(fifths: fifths)!
            for stat in [KeySignatureItem.statsKey(key, .name, .major), KeySignatureItem.statsKey(key, .name, .minor),
                         KeySignatureItem.statsKey(key, .read)] where Int.random(in: 0..<3, using: &rng) > 0 {
                var stats = NoteStats()
                stats.attempts = Int.random(in: 3...20, using: &rng)
                stats.correct = Int.random(in: 0...stats.attempts, using: &rng)
                book.entries[stat] = stats
            }
        }
        return VStack(alignment: .leading, spacing: 20) {
            lessonStaffs(KeySignatureLessons.all)
            KeySignatureHeatmap(settings: settings, book: book)
        }
    }

    /// The lessons' cheat sheets, two to a row. Split over two sheets: an image can be at most 16384 pixels tall.
    private static func cheatSheetSheet(_ all: [Lesson]) -> some View {
        let lessons = all.filter { $0.cheatSheet != nil }
        return LazyVGrid(columns: [GridItem(.flexible(), alignment: .top), GridItem(.flexible(), alignment: .top)], spacing: 12) {
            ForEach(lessons) { lesson in
                CheatSheetCard(lesson: lesson, sheet: lesson.cheatSheet!)
                    .font(.callout)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
                    .background(.background, in: .rect(cornerRadius: 8))
            }
        }
    }

    /// Lesson steps with music for both hands.
    private static var lessonScoreSheet: some View {
        let steps = (DynamicsLessons.all + OrnamentLessons.all + CrossRhythmLessons.all + ScalePracticeLessons.all + SightReadingLessons.all).flatMap { lesson in
            lesson.steps.enumerated().compactMap { index, step in step.score.map { ("\(lesson.title) \(index + 1)", $0) } }
        }
        return VStack(spacing: 12) {
            ForEach(steps.indices, id: \.self) { i in
                Text(steps[i].0).font(.caption2).foregroundStyle(.secondary)
                ScoreView(score: steps[i].1.score).frame(height: 220)
            }
        }
    }

    private static var lessonSheet: some View { lessonStaffs(NoteIdentificationLessons.all) }

    /// Every staff illustration in the given lessons (step text abbreviated).
    private static func lessonStaffs(_ lessons: [Lesson]) -> some View {
        let steps = lessons.flatMap { lesson in
            lesson.steps.enumerated().compactMap { index, step in
                (step.staff ?? step.grandStaff.map { _ in StaffIllustration() }).map { _ in ("\(lesson.title) \(index + 1)", step) }
            }
        }
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 8) {
            ForEach(Array(steps.enumerated()), id: \.offset) { _, entry in
                VStack(spacing: 2) {
                    Text(entry.0).font(.caption2).foregroundStyle(.secondary)
                    if let staff = entry.1.staff {
                        LessonStaffView(illustration: staff)
                    } else if let grand = entry.1.grandStaff {
                        StaffView(kind: .grand, note: grand.note.map { PracticeItem(pitch: $0, clef: grand.clef) })
                    }
                }
                .frame(height: 130)
                .padding(4)
                .background(.background, in: .rect(cornerRadius: 6))
            }
        }
    }

    /// Keyboard illustrations from the Keyboard Geography and Play It Back lessons.
    private static var lessonKeysSheet: some View {
        let steps = (KeyboardGeographyLessons.all + PlayBackLessons.all + ScaleLessons.all + ScalePracticeLessons.all).flatMap { lesson in
            lesson.steps.enumerated().compactMap { index, step in step.keyboard.map { ("\(lesson.title) \(index + 1)", $0) } }
        }
        // Two columns: an image can't be taller than 16,384 pixels.
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            ForEach(Array(steps.enumerated()), id: \.offset) { _, entry in
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.0).font(.caption2).foregroundStyle(.secondary)
                    PianoKeyboardView(
                        range: 48...83,
                        marks: Dictionary(uniqueKeysWithValues: entry.1.highlighted.compactMap { UInt8(exactly: $0) }
                            .map { ($0, Color.accentColor.opacity(0.6)) }),
                        keyLabels: Dictionary(uniqueKeysWithValues: entry.1.labels.compactMap { k, v in UInt8(exactly: k).map { ($0, v) } }),
                        noteNames: .none
                    )
                    .frame(height: 90)
                }
            }
        }
    }

    /// Sprint bar mid-run, the countdown, and result sheets (new best, and not).
    private static var sprintSheet: some View {
        let running = Sprint(key: "k", startsAt: .now - .seconds(52))
        let counting = Sprint(key: "k", startsAt: .now + .seconds(2.5))
        let date = Date()
        let best = QuizController.SprintOutcome(result: SprintResult(correct: 27, wrong: 2, date: date),
                                                previousBest: SprintResult(correct: 24, wrong: 1, date: date))
        let notBest = QuizController.SprintOutcome(result: SprintResult(correct: 19, wrong: 4, date: date),
                                                   previousBest: SprintResult(correct: 27, wrong: 2, date: date))
        return VStack(spacing: 24) {
            SprintBar(sprint: running, best: SprintResult(correct: 27, wrong: 2, date: date))
            SprintCountdown(sprint: counting).frame(height: 140)
            HStack(alignment: .top, spacing: 24) {
                SprintResultSheet(outcome: best) {}.background(.background, in: .rect(cornerRadius: 12))
                SprintResultSheet(outcome: notBest) {}.background(.background, in: .rect(cornerRadius: 12))
            }
        }
    }

    /// Chord readouts for typical cases, held and released.
    private static var harmonySheet: some View {
        let cases: [(String, Set<UInt8>, Bool)] = [
            ("Chord, inversion", [64, 67, 72], true),
            ("Seventh, no fifth", [55, 59, 65], true),
            ("Ambiguous", [60, 64, 67, 69], true),
            ("Interval", [60, 79], true),
            ("Single note", [61], true),
            ("Released (dimmed)", [61, 64, 68], false),
        ]
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            ForEach(cases, id: \.0) { title, notes, held in
                VStack(spacing: 6) {
                    Text(title).font(.caption).foregroundStyle(.secondary)
                    HarmonyReadout(analysis: ChordAnalyzer.analyze(notes), isHeld: held, naming: .scientific)
                        .frame(height: 190)
                        .frame(maxWidth: .infinity)
                        .background(.quaternary.opacity(0.3))
                }
            }
        }
    }

    /// Heatmaps over a deterministic spread of fake stats: every tier, plus unseen notes.
    private static var statsSheet: some View {
        var rng = SeededRandomNumberGenerator(seed: 6)
        var book = StatsBook()
        let range = { (clef: Clef) in RangePreset.oneLedgerLine.range(for: clef)! }
        let grids = Clef.allCases.map {
            HeatmapGrid(clef: $0, range: range($0), includeAccidentals: true, includeRareSpellings: false)
        }
        for item in grids.flatMap(\.items) where Int.random(in: 0..<5, using: &rng) > 0 {
            var stats = NoteStats()
            stats.attempts = Int.random(in: 3...20, using: &rng)
            stats.correct = Int.random(in: 0...stats.attempts, using: &rng)
            stats.averageResponseTime = Double.random(in: 0.8...6, using: &rng)
            stats.lastSeen = Date(timeIntervalSinceNow: -Double.random(in: 60...600_000, using: &rng))
            book.entries[item.statsKey] = stats
        }
        var geography = GeographySettings()
        geography.includeAccidentals = true
        geography.octaveMode = .given
        geography.lowestOctave = 3
        geography.highestOctave = 4
        var anyOctave = geography
        anyOctave.octaveMode = .any
        for item in geography.candidates() + anyOctave.candidates() where Int.random(in: 0..<4, using: &rng) > 0 {
            var stats = NoteStats()
            stats.attempts = Int.random(in: 3...20, using: &rng)
            stats.correct = Int.random(in: 0...stats.attempts, using: &rng)
            stats.averageResponseTime = Double.random(in: 0.8...6, using: &rng)
            book.entries[item.statsKey] = stats
        }
        return VStack(alignment: .leading, spacing: 24) {
            GeographyHeatmap(title: "Any Octave", octaves: nil, settings: geography, book: book, naming: .scientific,
                             scrollable: false)
            GeographyHeatmap(title: "Given Octave", octaves: geography.octaves, settings: geography, book: book,
                             naming: .scientific, isPractised: false, scrollable: false)
            ForEach(grids, id: \.clef) { grid in
                HeatmapSection(grid: grid, book: book, naming: .scientific, scrollable: false)
            }
            MasteryLegend()
            Text("Custom pick (bass)").font(.caption).foregroundStyle(.secondary)
            HeatmapSection(grid: grids[1], book: book, naming: .scientific,
                           picked: Set(grids[1].items.filter { ["F2", "A2", "C3", "F#3", "Bb2"].contains($0.pitch.id) }),
                           onToggle: { _ in }, scrollable: false)
        }
    }

    private static func p(_ text: String) -> SpelledPitch { SpelledPitch(text)! }

    /// Chord Identification: written chords in each state, the statistics grid, and every lesson illustration.
    private static var chordModeSheet: some View {
        var rng = SeededRandomNumberGenerator(seed: 13)
        var book = StatsBook()
        var settings = ChordSettings()
        settings.blackKeyRoots = true
        settings.qualities = Set(ChordQuality.allCases)
        for chord in settings.chords {
            for presentation in ChordPresentation.allCases where Int.random(in: 0..<3, using: &rng) > 0 {
                var stats = NoteStats()
                stats.attempts = Int.random(in: 3...20, using: &rng)
                stats.correct = Int.random(in: 0...stats.attempts, using: &rng)
                book.entries[ChordItem.statsKey(chord, presentation)] = stats
            }
        }
        func written(_ root: String, _ quality: ChordQuality, _ inversion: Int, _ clef: Clef, _ octave: Int,
                     _ color: Color) -> [StaffEvent] {
            let item = ChordItem(chord: SpelledChord(root: PitchName(root)!, quality: quality), presentation: .staff,
                                 inversion: inversion, clef: clef, rootOctave: octave)!
            return [StaffEvent(clef: clef, notes: item.pitches.map { StaffNote(pitch: $0, color: color) }, color: color)]
        }
        let states: [(String, Clef, [StaffEvent])] = [
            ("A♭m, waiting", .treble, written("Ab", .minor, 0, .treble, 4, .primary)),
            ("F♯°/A, correct", .bass, written("F#", .diminished, 1, .bass, 2, .green)),
            ("E+ (B♯), missed: stays as it is", .treble, written("E", .augmented, 0, .treble, 4, .primary)),
            ("A♭7/G♭", .treble, written("Ab", .dominant7, 3, .treble, 3, .primary)),
            ("F9", .treble, written("F", .dominant9, 0, .treble, 4, .primary)),
            ("Dsus4", .treble, written("D", .suspended4, 0, .treble, 4, .primary)),
            ("G♯m7♭5", .bass, written("G#", .halfDiminished7, 0, .bass, 2, .primary)),
        ]
        return VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) {
                ForEach(states.indices, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(states[i].0).font(.caption).foregroundStyle(.secondary)
                        StaffView(kind: .single(states[i].1), events: states[i].2)
                            .frame(height: 130).background(.quaternary.opacity(0.3))
                    }
                }
            }
            ChordHeatmap(presentation: .symbol, settings: settings, book: book)
            ChordHeatmap(presentation: .symbol, settings: settings, book: book, qualities: ChordQuality.colourful)
            lessonStaffs(ChordLessons.all)
        }
    }

    /// Scale Identification: practice states (unfound notes drawn clear) and the heatmap.
    private static var scaleSheet: some View {
        var rng = SeededRandomNumberGenerator(seed: 11)
        var book = StatsBook()
        var settings = ScaleSettings()
        settings.maxAccidentals = 3
        settings.types = [.major, .minorPentatonic]
        for scale in settings.scales {
            var stats = NoteStats()
            stats.attempts = Int.random(in: 3...20, using: &rng)
            stats.correct = Int.random(in: 0...stats.attempts, using: &rng)
            book.entries[ScaleItem.statsKey(scale)] = stats
            for degree in 1...scale.type.semitones.count where Int.random(in: 0..<5, using: &rng) > 0 {
                var degreeStats = NoteStats()
                degreeStats.attempts = stats.attempts
                degreeStats.correct = Int.random(in: (stats.attempts / 2)...stats.attempts, using: &rng)
                book.entries[ScaleItem.degreeKey(scale, degree: degree)] = degreeStats
            }
        }
        let eFlat = ScaleItem(scale: Scale(tonic: PitchName("Eb")!, type: .major), answerMode: .ascending)
        let b = ScaleItem(scale: Scale(tonic: PitchName("B")!, type: .major), answerMode: .ascending)
        func events(_ item: ScaleItem, _ color: (Int) -> Color) -> [StaffEvent] {
            item.pitches.enumerated().map { index, pitch in
                StaffEvent(clef: .treble, notes: [StaffNote(pitch: pitch, color: color(index))], color: color(index))
            }
        }
        let states: [(String, [StaffEvent], Int?)] = [
            ("E♭ major, four notes found", events(eFlat) { $0 < 4 ? .primary : .clear }, 4),
            ("E♭ major, done with a missed 4th", events(eFlat) { $0 == 3 ? .orange : .primary }, nil),
            ("B major (highest written), correct", events(b) { _ in .green }, nil),
        ]
        return VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) {
                ForEach(states.indices, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(states[i].0).font(.caption).foregroundStyle(.secondary)
                        StaffView(kind: .single(.treble), events: states[i].1, cursor: states[i].2)
                            .frame(height: 130).background(.quaternary.opacity(0.3))
                    }
                }
            }
            ScaleHeatmap(settings: settings, book: book)
        }
    }

    /// Scale Practice: on the way up, on the way down after a wrong key, finished with a wait, statistics; and what the Jam page shows.
    private static var scaleRunSheet: some View {
        let one = ScaleRunItem(scale: Scale(tonic: PitchName("D")!, type: .major))
        let two = ScaleRunItem(scale: Scale(tonic: PitchName("Eb")!, type: .harmonicMinor), octaves: 2)
        let keys = one.pitches.map(\.midiNumber)
        let start = ContinuousClock.now
        func attempt(_ gaps: [Double], mistakes: Int = 0) -> ScaleRunController.Attempt {
            let times = gaps.reduce(into: [0.0]) { $0.append($0.last! + $1) }
            return .init(item: one, played: 62, playedNotes: keys.map { UInt8($0) }, onsets: times.map { start + .seconds($0) },
                         isCorrect: mistakes == 0, mistakes: mistakes, responseTime: .seconds(4), answeredAt: start)
        }
        let waited = attempt([0.26, 0.25, 0.42, 0.24, 0.25, 0.27, 0.25, 0.24, 0.26, 0.25, 0.3, 0.25, 0.26, 0.24])
        var play = ScaleImprovisation(scale: Scale(tonic: PitchName("A")!, type: .blues)), outside = play
        for key in [57, 60, 62, 63, 64, 67, 69, 67, 64] { play.play(key) }
        for key in [57, 61] { outside.play(key) }
        var rng = SeededRandomNumberGenerator(seed: 4)
        var book = StatsBook()
        var settings = ScalePracticeSettings()
        settings.types = [.major, .blues]
        for scale in settings.scales + Scale.tonics(for: .major).prefix(9).map({ Scale(tonic: $0, type: .major) }) {
            var stats = NoteStats()
            for _ in 0..<12 { stats.record(isCorrect: Int.random(in: 0..<5, using: &rng) > 0, responseTime: .seconds(.random(in: 0.03...0.3, using: &rng)), at: .now) }
            book.entries[ScaleRunItem.statsKey(scale)] = stats
        }
        return VStack(spacing: 16) {
            ScaleRunStaff(item: one, played: Array(keys.prefix(3)), progress: 3, attempt: nil).frame(height: 150)
            ScaleRunStaff(item: two, played: Array(two.pitches.map(\.midiNumber).prefix(18)) + [60], progress: 18, attempt: nil).frame(height: 170)
            ScaleRunStaff(item: ScaleRunItem(scale: Scale(tonic: PitchName("Bb")!, type: .major), hands: .both), played: [], progress: 0, attempt: nil).frame(height: 260)
            ScaleRunStaff(item: ScaleRunItem(scale: Scale(tonic: PitchName("C")!, type: .major), hands: .both, octaves: 2), played: [60, 36], progress: 1, attempt: nil).frame(height: 260)
            ScaleRunStaff(item: ScaleRunItem(scale: Scale(tonic: PitchName("E")!, type: .major), figure: .brokenChords, hands: .left), played: [], progress: 0, attempt: nil).frame(height: 160)
            ScaleRunStaff(item: ScaleRunItem(scale: Scale(tonic: PitchName("F#")!, type: .naturalMinor), figure: .arpeggio, octaves: 2), played: [], progress: 0, attempt: nil).frame(height: 160)
            ScaleRunStaff(item: ScaleRunItem(scale: Scale(tonic: PitchName("G")!, type: .major), figure: .thirds), played: [67, 71], progress: 1, attempt: nil).frame(height: 200)
            ScaleRunStaff(item: ScaleRunItem(scale: Scale(tonic: PitchName("C")!, type: .major), figure: .thirds, hands: .left), played: [], progress: 0, attempt: nil).frame(height: 200)
            ScaleRunStaff(item: ScaleRunItem(scale: Scale(tonic: PitchName("F")!, type: .major), figure: .octaves), played: [], progress: 0, attempt: nil).frame(height: 200)
            ScaleRunStaff(item: ScaleRunItem(scale: Scale(tonic: PitchName("G")!, type: .major), figure: .octaves, hands: .left), played: [], progress: 0, attempt: nil).frame(height: 200)
            ScaleRunStaff(item: ScaleRunItem(scale: Scale(tonic: PitchName("D")!, type: .major), figure: .repeated), played: [62, 62, 62, 64], progress: 4, attempt: nil).frame(height: 160)
            ScaleRunFeedback(item: one, attempt: waited).frame(height: 130)
            ScaleRunFeedback(item: one, attempt: attempt(Array(repeating: 0.2, count: 14))).frame(height: 130)
            ScaleRunFeedback(item: one, attempt: attempt([0.2, 0.2], mistakes: 2)).frame(height: 60)
            ScaleRunFeedback(item: one, attempt: nil, hint: "That was F. The next note is a half step higher.").frame(height: 40)
            callReadouts
            ImproviseReadout(play: play)
            ImproviseReadout(play: outside)
            BandChart(tune: BandTune(scale: Scale(tonic: PitchName("Eb")!, type: .major), style: .lofi), bar: 1)
            BandChart(tune: BandTune(scale: play.scale, style: .blues), bar: 4)
            BandChart(tune: BandTune(scale: play.scale, style: .blues, form: .twelveBars), bar: 13)
            BandChart(tune: BandTune(scale: Scale(tonic: PitchName("G")!, type: .major), style: .pop, form: .verseChorus), bar: 10)
            FollowedChord(chord: nil)
            FollowedChord(chord: { if case .chord(let chord, _) = ChordAnalyzer.analyze([57, 60, 64, 67]) { chord } else { nil } }())
            ScaleRunHeatmap(settings: settings, book: book)
        }
    }

    /// Names that fade: beside a new note, on both staves, and on the keys that aren't learnt yet.
    private static var newNameSheet: some View {
        func note(_ name: String, _ clef: Clef) -> PracticeItem { PracticeItem(pitch: p(name), clef: clef) }
        return VStack(spacing: 16) {
            HStack(spacing: 16) {
                StaffView(kind: .single(.bass), note: note("F3", .bass), name: "F3")
                StaffView(kind: .single(.treble), note: note("F#4", .treble), name: "F♯4")
                StaffView(kind: .single(.bass), note: note("G3", .bass), aside: StaffEvent(note("F3", .bass), color: .secondary), name: "G3")
            }
            .frame(height: 190)
            StaffView(kind: .grand, note: note("E4", .treble), name: "E4").frame(height: 260)
            PianoKeyboardView(range: 36...71, named: [52, 53, 55]).frame(height: 120)
        }
    }

    /// First Tunes: every tune, one halfway with a slip, the left hand, and the keys with their fingers.
    /// Every way of shaping a line with its signs, played well, played flat, and not at all.
    private static var dynamicsSheet: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(420), spacing: 30), count: 2), spacing: 24) {
            ForEach(Array(Shaping.allCases.enumerated()), id: \.offset) { index, shaping in
                let item = DynamicsItem(shaping)
                let levels = index == 6 ? [] : index % 2 == 0 ? item.targets.map { min(1, $0 + 0.08) } : item.targets.map { _ in 0.5 }
                VStack(spacing: 6) {
                    Text(shaping.title).font(.headline)
                    ShapeStaff(item: item, position: 2).frame(height: item.isOnTwoStaves ? 170 : 100)
                    ShapeChart(item: item, levels: Dictionary(uniqueKeysWithValues: levels.enumerated().map { ($0, $1) }),
                               hasShape: index % 2 == 0).frame(height: 120)
                }
            }
        }
        .frame(width: 900)
    }

    /// Every way of joining notes: played well, and then with something wrong, or not yet.
    private static var connectionSheet: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(420), spacing: 30), count: 2), spacing: 24) {
            ForEach(Array(Joining.allCases.enumerated()), id: \.offset) { index, joining in
                let item = ConnectionItem(joining), take = index % 3 == 2 ? nil : index % 2 == 0 ? item.example : flawed(item)
                VStack(spacing: 6) {
                    Text(joining.title).font(.headline)
                    ConnectionStaff(item: item, position: 2).frame(height: item.isOnTwoStaves ? 170 : 100)
                    ConnectionChart(item: item, take: take, isRight: take.map { ConnectionReading(item, $0).isRight }).frame(height: 140)
                    Text(take.map { ConnectionReading(item, $0).text } ?? " ").font(.callout)
                }
            }
        }
        .frame(width: 900)
    }

    /// Every cross rhythm: to play, clean, and with the hand that has fewer notes giving in.
    private static var crossRhythmSheet: some View {
        VStack(spacing: 18) {
            ForEach(Array(CrossRhythm.allCases.enumerated()), id: \.offset) { index, rhythm in
                let item = CrossRhythmItem(rhythm), run = index % 3 == 0 ? nil : crossRun(item, clean: index % 3 == 1)
                Text(rhythm.detail).font(.headline)
                CrossRhythmStaff(item: item, run: run).frame(height: 230)
                if let run { CrossRhythmFeedback(run: run) }
            }
        }
        .frame(width: 860)
    }

    private static func crossRun(_ item: CrossRhythmItem, clean: Bool) -> CrossRun {
        var run = CrossRun(item.rhythm, grid: BeatGrid(start: .now, bpm: 50))
        for (index, moment) in item.moments.enumerated() {
            let late = !clean && moment.keys.count == 1 && index % 4 == 2 ? item.rhythm.gap : 0
            for key in moment.keys { run.handle(noteOnAt: run.grid.time(ofBeat: moment.beat + late), key: key) }
        }
        run.advance(to: run.end + .seconds(1))
        return run
    }

    /// Every ornament, played well and then too slowly, or not yet.
    private static var ornamentSheet: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.fixed(420), spacing: 30), count: 2), spacing: 24) {
            ForEach(Array(OrnamentKind.allCases.enumerated()), id: \.offset) { index, kind in
                let item = OrnamentItem(kind, line: index), take = index % 3 == 2 ? nil : index % 2 == 0 ? item.example : slowed(item)
                VStack(spacing: 6) {
                    Text(kind.title).font(.headline)
                    OrnamentStaff(item: item, position: 2).frame(height: 130)
                    OrnamentChart(item: item, take: take, isRight: take.map { OrnamentReading(item, $0).isRight }).frame(height: 140)
                    Text(take.map { OrnamentReading(item, $0).text } ?? " ").font(.callout)
                }
            }
        }
        .frame(width: 900)
    }

    private static func slowed(_ item: OrnamentItem) -> ConnectionTake {
        var take = item.example, late = 0.0
        for index in take.notes.indices {
            if index > 0, take.notes[index].step == OrnamentItem.place, take.notes[index - 1].step == OrnamentItem.place { late += 0.3 }
            take.notes[index].on += late
            take.notes[index].off! += late
        }
        return take
    }

    private static func flawed(_ item: ConnectionItem) -> ConnectionTake {
        var take = item.example
        take.notes[1].off! += 0.5
        if take.pedal.count > 1 { take.pedal[0].up! += 0.5 }
        return take
    }

    /// Endless at some of its steps: each piece with what's new there.
    private static var endlessSheet: some View {
        let steps: [(ReadingTrack, Int)] = [(.right, 1), (.left, 4), (.right, 11), (.left, 13), (.right, 17), (.right, 20), (.left, 23), (.right, 24),
                                            (.both, 1), (.both, 5), (.both, 9), (.both, 11), (.both, 17), (.both, 23), (.both, 29)]
        return VStack(spacing: 18) {
            ForEach(steps.indices, id: \.self) { index in
                let (track, number) = steps[index]
                let item = piece(track, number, seed: UInt64(index))
                Text("\(track.title), step \(number): \(track.endless.title(ofStep: number))").font(.headline)
                ReadingPiece(item: item, marks: index == 3 ? item.marks([.right, .right, .missed]) : [:], cursor: index == 3 ? item.tick(of: 3) : nil)
                    .frame(height: (track == .both ? 260 : 150) * (item.score.barCount > 8 ? 4 : item.score.barCount > 4 ? 2.5 : 1))
            }
            EndlessNewsCard(news: ReadingStep.news(after: 3, through: 6, track: .right).map(EndlessNews.init))
        }
        .frame(width: 860)
    }

    /// The other skills: rhythms, chords by themselves and in a row, and what the steps say.
    private static var endlessMoreSheet: some View {
        var rng = SeededRandomNumberGenerator(seed: 12)
        func book(_ track: EndlessTrack, _ step: Int) -> StatsBook {
            var book = StatsBook()
            book.moveEndless(track, by: step - 1)
            return book
        }
        let settings = PracticeSettings()
        let rhythms = [1, 4, 7, 12, 16, 17, 21, 24].map { settings.nextRhythm(stats: book(.rhythm, $0), excluding: nil, using: &rng) }
        let rows = [2, 3, 7, 10, 16, 21].map { step in
            var item = settings.nextChords(stats: book(.chords, step), excluding: nil, using: &rng)
            while step != 2, !item.isRow { item = settings.nextChords(stats: book(.chords, step), excluding: item, using: &rng) }
            return item
        }
        return VStack(spacing: 16) {
            ForEach(rhythms.indices, id: \.self) { index in
                let piece = rhythms[index]
                Text("Rhythm, step \(piece.step): \(EndlessTrack.rhythm.title(ofStep: piece.step))").font(.headline)
                RhythmPieceView(pattern: piece.pattern, labels: index.isMultiple(of: 2) ? .none : .counting)
                    .frame(height: 110 * CGFloat(RhythmStaffView.lineCount(piece.pattern)))
            }
            ForEach(rows, id: \.self) { item in
                Text("Chords, step \(item.step): \(EndlessTrack.chords.title(ofStep: item.step))").font(.headline)
                if item.isRow { ChordRow(item: item, colors: [.green], current: 1) } else { ChordPrompt(item: item.chords[0]).frame(height: 150) }
            }
            EndlessNewsCard(news: Array(EarStep.news(after: 5, through: 6)).map(EndlessNews.init))
            EndlessRound(answers: [1, 0, 1])
        }
        .frame(width: 860)
    }

    private static func piece(_ track: ReadingTrack, _ number: Int, seed: UInt64) -> ReadingItem {
        var book = StatsBook(), rng = SeededRandomNumberGenerator(seed: seed), settings = PracticeSettings()
        book.moveEndless(track.endless, by: number - 1)
        settings.endless.track = track
        return settings.nextReading(stats: book, excluding: nil, using: &rng)
    }

    /// A good week with everything in it, on a path and not, and one with only a little practice.
    private static var lookBackSheet: some View {
        let calendar = Calendar.current, today = Date.now, weekAgo = calendar.date(byAdding: .day, value: -7, to: today)!
        var book = StatsBook()
        let items = PracticeSettings().candidates()
        for item in items { for _ in 0..<4 { book.record(item, isCorrect: true, responseTime: .seconds(4), at: weekAgo) } }
        book.beginWeek(weekAgo, calendar: calendar)
        var quiet = book
        for item in items { for _ in 0..<5 { book.record(item, isCorrect: true, responseTime: .seconds(1.5), at: weekAgo, sinceLastAnswer: 20) } }
        for (item, isCorrect) in zip(items, [true, false, false, true]) { quiet.record(item, isCorrect: isCorrect, responseTime: .seconds(4), at: weekAgo) }
        book.keep(Array(Milestone.all.prefix(4)), on: PracticeDay(weekAgo, calendar: calendar))
        book.beginWeek(today, calendar: calendar)
        let looks = [(book, "The Treble Clef"), (book, nil), (quiet, nil)].map { book, step in
            (LookBack(book, instrument: .piano, modes: ["noteID"], today: today, calendar: calendar), step)
        }
        return VStack(spacing: 24) {
            ForEach(looks.indices, id: \.self) { index in
                if let look = looks[index].0 { LookBackLines(lookBack: look, pathStep: looks[index].1) { _ in }.frame(maxWidth: .infinity, alignment: .leading) }
            }
        }
        .frame(width: 700)
    }

    private static var backingSheet: some View {
        let item = BackingItem(Backing.backing(id: "twoFiveOne")!), blues = Backing.backing(id: "twelveBars")!
        var book = StatsBook(), stats = NoteStats()
        for _ in 0..<6 { stats.record(isCorrect: true, responseTime: .seconds(1), at: .now) }
        for backing in Backing.all.prefix(4) { book.entries[BackingItem(backing).statsKey] = stats }
        return VStack(spacing: 24) {
            BackingChart(chords: item.backing.chords, colors: [.green, .orange], current: 2)
            BackingFeedback(item: item, current: 2, attempt: nil, hint: item.hint(Miss(notes: [62], count: 1, position: 2)))
            BackingChart(chords: blues.chords, colors: [.green], current: 1)
            BackingFeedback(item: BackingItem(blues), current: 1, attempt: nil, isWithBand: true, isCountingIn: true)
            BackingHeatmap(book: book)
        }
        .frame(width: 800)
    }

    private static var firstTunesSheet: some View {
        let mary = TuneItem(tune: Tune.tune(id: "mary")!, hand: .right), left = TuneItem(tune: Tune.tune(id: "odeToJoy")!, hand: .left)
        var rng = SeededRandomNumberGenerator(seed: 9)
        var book = StatsBook()
        for tune in Tune.all.prefix(5) {
            var stats = NoteStats()
            for _ in 0..<6 { stats.record(isCorrect: Int.random(in: 0..<4, using: &rng) > 0, responseTime: .seconds(.random(in: 0.8...3, using: &rng)), at: .now) }
            book.entries[TuneItem(tune: tune, hand: .right).statsKey] = stats
        }
        return VStack(spacing: 16) {
            TuneScore(item: mary, colors: [.green, .green, .orange, .green, .green], next: [5], showsFingers: true).frame(height: 260)
            TuneFeedback(item: mary, next: [5], attempt: nil, hint: mary.hint(Miss(notes: [67], count: 1, position: 5)))
            PianoKeyboardView(range: 48...83, heldNotes: [62], marks: [64: .accentColor, 62: .green], keyLabels: [60: "A", 62: "S", 64: "D", 65: "F", 67: "G"],
                              fingers: [60: 1, 62: 2, 64: 3, 65: 4, 67: 5]).frame(height: 150)
            PianoKeyboardView(range: 48...83, marks: [60: .accentColor], named: [60, 62, 64]).frame(height: 150)
            TuneScore(item: left, colors: [], next: [0], showsFingers: true).frame(height: 260)
            ForEach([TuneItem(tune: mary.tune, hand: .both), TuneItem(tune: Tune.tune(id: "cuckoo")!, hand: .chords)], id: \.self) { item in
                TuneScore(item: item, colors: [.green, .orange], next: item.together[1], showsFingers: true).frame(height: 420)
                TuneFeedback(item: item, next: item.together[0], attempt: nil)
            }
            ForEach(Tune.all.filter { $0 != mary.tune && $0 != left.tune }) { tune in
                TuneScore(item: TuneItem(tune: tune, hand: .right), colors: [], next: [], showsFingers: false).frame(height: tune.barCount > 8 ? 260 : 170)
            }
            TuneHeatmap(book: book)
        }
    }

    /// Call and response: the player's turn, and a phrase that was played back.
    private static var callReadouts: some View {
        var rng = SeededRandomNumberGenerator(seed: 8)
        var game = CallAndResponse(scale: Scale(tonic: PitchName("Eb")!, type: .major), style: .pop, length: 5, using: &rng)
        let phrase = game.phrase
        for index in 0..<3 { game.play(phrase.notes[index], atBeat: phrase.beats[index]) }
        return HStack(spacing: 24) {
            CallReadout(game: game, phase: .answering, answered: nil)
            CallReadout(game: game, phase: .waiting, answered: (phrase, .clean(inTime: true)))
        }
    }

    /// Interval Reading: practice states, the statistics grid, and every lesson illustration.
    private static var intervalSheet: some View {
        var rng = SeededRandomNumberGenerator(seed: 9)
        var book = StatsBook()
        var settings = IntervalSettings()
        settings.numbers = [2, 3, 4, 5, 6]
        settings.presentations = Set(IntervalPresentation.allCases)
        for interval in IntervalSettings.allIntervals where interval.number <= 6 {
            for presentation in IntervalPresentation.allCases where Int.random(in: 0..<4, using: &rng) > 0 {
                var stats = NoteStats()
                stats.attempts = Int.random(in: 3...20, using: &rng)
                stats.correct = Int.random(in: 0...stats.attempts, using: &rng)
                stats.averageResponseTime = Double.random(in: 0.8...6, using: &rng)
                book.entries[IntervalItem.statsKey(interval, presentation)] = stats
            }
        }
        let states: [(String, [StaffEvent], Int?)] = [
            ("Stacked 3rd, waiting", [chord(.treble, "E4", "G4")], nil),
            ("Downward 5th, first note played", [chord(.treble, "D5", colors: [.green]), chord(.treble, "G4")], 1),
            ("Stacked 2nd, found", [chord(.treble, "F4", "G4", colors: [.green, .green])], nil),
        ]
        return VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) {
                ForEach(states.indices, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(states[i].0).font(.caption).foregroundStyle(.secondary)
                        StaffView(kind: .single(.treble), events: states[i].1, cursor: states[i].2)
                            .frame(height: 130).background(.quaternary.opacity(0.3))
                    }
                }
            }
            IntervalHeatmap(settings: settings, book: book)
            lessonStaffs(IntervalLessons.all)
        }
    }

    private static func chord(_ clef: Clef, _ names: String..., colors: [Color] = []) -> StaffEvent {
        StaffEvent(clef: clef, notes: names.enumerated().map { i, name in
            StaffNote(pitch: p(name), color: colors.indices.contains(i) ? colors[i] : .primary)
        })
    }

    /// Multi-note notation (G2): chords on one stem, seconds, stacked accidentals, ledger lines, sequences
    /// with a cursor, per-note colours.
    private static var chordSheet: some View {
        let cases: [(String, StaffKind, [StaffEvent], Int?)] = [
            ("Triads: C E G (up), G B D (down), F A C, A C E (bass)", .single(.treble),
             [chord(.treble, "C4", "E4", "G4"), chord(.treble, "G4", "B4", "D5"), chord(.treble, "F4", "A4", "C5"),
              chord(.treble, "A4", "C5", "E5")], nil),
            ("Seconds: F G (up), C D (down), C D E cluster, G A B C", .single(.treble),
             [chord(.treble, "F4", "G4"), chord(.treble, "C5", "D5"), chord(.treble, "C4", "D4", "E4"),
              chord(.treble, "G4", "A4", "B4", "C5")], nil),
            ("Accidentals: E♭ G♭ B♭, F♯ A♯ C♯, D F♯ A, B♭ D♭ F (bass)", .single(.bass),
             [chord(.bass, "Eb3", "Gb3", "Bb3"), chord(.bass, "F#2", "A#2", "C#3"), chord(.bass, "D3", "F#3", "A3"),
              chord(.bass, "Bb2", "Db3", "F3")], nil),
            ("Second with sharps (stem down), wide sharps share a column, ledger chords", .single(.treble),
             [chord(.treble, "F#5", "G#5"), chord(.treble, "C#4", "C#5"), chord(.treble, "A3", "C4", "E4"),
              chord(.treble, "G5", "B5", "D6")], nil),
            ("Sequence: C major scale up, cursor on the 4th note", .single(.treble),
             ["C4", "D4", "E4", "F4", "G4", "A4", "B4", "C5"].map { chord(.treble, $0) }, 3),
            ("Chord feedback: right notes green, a wrong one red", .single(.bass),
             [chord(.bass, "C3", "E3", "G3", colors: [.green, .red, .green]),
              chord(.bass, "G2", "B2", "D3", "F3", colors: [.green, .green, .green, .green])], 1),
        ]
        return VStack(alignment: .leading, spacing: 12) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(cases.indices, id: \.self) { i in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(cases[i].0).font(.caption).foregroundStyle(.secondary)
                        StaffView(kind: cases[i].1, events: cases[i].2, cursor: cases[i].3).frame(height: 150)
                            .background(.quaternary.opacity(0.3))
                    }
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Grand staff: bass C3 G3, then treble E4 G4 C5, then a one-note phrase across both")
                    .font(.caption).foregroundStyle(.secondary)
                StaffView(kind: .grand, events: [chord(.bass, "C3", "G3"), chord(.treble, "E4", "G4", "C5"),
                                                 chord(.bass, "B2"), chord(.treble, "D5")], cursor: 2)
                    .frame(height: 260).background(.quaternary.opacity(0.3))
            }
        }
    }

    private static var sheet: some View {
        let cases: [(String, StaffKind, PracticeItem)] = [
            ("Treble: C4, one ledger below", .single(.treble), PracticeItem(pitch: p("C4"), clef: .treble)),
            ("Treble: F♯5, top line", .single(.treble), PracticeItem(pitch: p("F#5"), clef: .treble)),
            ("Treble: B♭3, flat below", .single(.treble), PracticeItem(pitch: p("Bb3"), clef: .treble)),
            ("Treble: C6, two ledgers above", .single(.treble), PracticeItem(pitch: p("C6"), clef: .treble)),
            ("Bass: C4, middle C above", .single(.bass), PracticeItem(pitch: p("C4"), clef: .bass)),
            ("Bass: E♭2, flat below", .single(.bass), PracticeItem(pitch: p("Eb2"), clef: .bass)),
            ("Bass: D3, middle line", .single(.bass), PracticeItem(pitch: p("D3"), clef: .bass)),
            ("Bass: G♯3, sharp in space", .single(.bass), PracticeItem(pitch: p("G#3"), clef: .bass)),
        ]
        // A missed note: the first miss, the second, found, and missed far away on the grand staff.
        func search(_ pitch: String, _ clef: Clef, _ keys: UInt8...) -> NoteSearch {
            let start = ContinuousClock.now
            var search = NoteSearch(after: .init(item: PracticeItem(pitch: p(pitch), clef: clef), played: keys[0], isCorrect: false,
                                                 responseTime: .seconds(1), answeredAt: start))
            for key in keys.dropFirst() {
                _ = search.handle(NoteEvent(kind: .on, midiNote: key, velocity: 90, timestamp: start + .seconds(1), source: .debug), acceptAnyOctave: false)
            }
            return search
        }
        let searches: [(String, NoteSearch, StaffKind)] = [
            ("First miss", search("F3", .bass, 52), .single(.bass)), ("Second miss", search("Bb3", .bass, 53, 56), .single(.bass)),
            ("Found", search("F3", .bass, 52, 53), .single(.bass)), ("An octave out", search("C3", .bass, 72), .grand),
        ]
        var typing = MusicalTypingKeyboard()
        _ = typing.keyDown(MusicalTypingKeyboard.octaveDownKey)

        return VStack(alignment: .leading, spacing: 16) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(cases, id: \.0) { title, kind, note in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.caption).foregroundStyle(.secondary)
                        StaffView(kind: kind, note: note).frame(height: 150)
                            .background(.quaternary.opacity(0.3))
                    }
                }
            }
            HStack(spacing: 12) {
                VStack(alignment: .leading) {
                    Text("Grand: A3 on treble (2 ledgers)").font(.caption).foregroundStyle(.secondary)
                    StaffView(kind: .grand, note: PracticeItem(pitch: p("A3"), clef: .treble), noteColor: .green)
                        .frame(height: 260).background(.quaternary.opacity(0.3))
                }
                VStack(alignment: .leading) {
                    Text("Grand: E4 on bass (2 ledgers), wrong").font(.caption).foregroundStyle(.secondary)
                    StaffView(kind: .grand, note: PracticeItem(pitch: p("E4"), clef: .bass), noteColor: .red)
                        .frame(height: 260).background(.quaternary.opacity(0.3))
                }
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(searches, id: \.0) { title, search, kind in
                    VStack(alignment: .leading) {
                        Text(title).font(.caption).foregroundStyle(.secondary)
                        StaffView(kind: kind, note: search.item, noteColor: search.isFound ? .green : .primary, aside: search.missedEvent(on: kind))
                            .frame(height: 170).background(.quaternary.opacity(0.3))
                        FeedbackRow(attempt: nil, search: search, naming: .scientific, acceptAnyOctave: false, emptyPick: false)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            Text("Keyboard: typing octave −1 (A = C3), held E3 + G3, marks C4 green / D♯4 red")
                .font(.caption).foregroundStyle(.secondary)
            PianoKeyboardView(
                range: PianoLayout.displayRange(covering: [typing.playableRange, 48...72]),
                heldNotes: [52, 55],
                marks: [60: .green, 63: .red],
                keyLabels: typing.noteLabels
            )
            .frame(height: 130)
            Text("Keyboard: 37 keys, all note names, typing labels").font(.caption).foregroundStyle(.secondary)
            PianoKeyboardView(range: 48...84, heldNotes: [61], keyLabels: MusicalTypingKeyboard().noteLabels,
                              noteNames: .all)
            .frame(height: 160)
        }
    }
}
