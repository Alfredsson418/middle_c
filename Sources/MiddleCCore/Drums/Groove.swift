import Foundation

/// A drum beat on a step grid: sixteen steps to a bar of 4/4, a row per piece of the kit.
public struct Groove: Identifiable, Sendable, Hashable {
    public enum Level: String, CaseIterable, Sendable {
        case first, backbeats, sixteenths, fills

        public var title: String {
            switch self {
            case .first: "First Beats"
            case .backbeats: "Off-Beat Kicks and Hats"
            case .sixteenths: "Sixteenths"
            case .fills: "Fills"
            }
        }
    }

    /// One square of the grid.
    public struct Cell: Sendable, Hashable {
        public var piece: DrumPiece
        public var step: Int

        public init(_ piece: DrumPiece, _ step: Int) {
            self.piece = piece
            self.step = step
        }
    }

    public static let stepsPerBeat = 4
    public static let beatsPerBar = 4
    public static let stepsPerBar = stepsPerBeat * beatsPerBar

    public let id: String
    public let title: String
    public let level: Level
    /// A comfortable tempo to start at.
    public let bpm: Int
    public let bars: Int
    public let cells: Set<Cell>

    /// Rows as text, `x` for a hit, `.` for none, and spaces wherever they help: `[.kick: "x... .... x... ...."]`.
    /// Nil unless every row has the same number of whole bars, and something is hit.
    public init?(id: String, title: String, level: Level, bpm: Int, rows: [DrumPiece: String]) {
        let steps = rows.mapValues { $0.filter { $0 != " " } }
        guard let length = steps.values.first?.count, length > 0, length.isMultiple(of: Self.stepsPerBar),
              steps.values.allSatisfy({ $0.count == length && $0.allSatisfy { "x.".contains($0) } }) else { return nil }
        self.id = id
        self.title = title
        self.level = level
        self.bpm = bpm
        bars = length / Self.stepsPerBar
        cells = Set(steps.flatMap { piece, row in row.enumerated().filter { $0.element == "x" }.map { Cell(piece, $0.offset) } })
        guard !cells.isEmpty else { return nil }
    }

    public var stepCount: Int { bars * Self.stepsPerBar }
    public var beatCount: Int { bars * Self.beatsPerBar }
    /// The rows it uses, top to bottom.
    public var pieces: [DrumPiece] { DrumPiece.allCases.filter { piece in cells.contains { $0.piece == piece } } }
    /// Every hit in time order; those together from the top row down.
    public var hits: [Cell] {
        let rows = pieces
        return (0..<stepCount).flatMap { step in rows.map { Cell($0, step) }.filter(cells.contains) }
    }

    public var statsKey: String { "\(DrumSettings.groovesMode):\(id)" }
    /// How a piece lands in grooves.
    public static func hitKey(_ piece: DrumPiece) -> String { "\(DrumSettings.groovesMode):hit:\(piece.rawValue)" }
}

extension Groove {
    /// Easy to hard.
    public static let all: [Groove] = [
        make("kickSnare", "Kick and Snare", .first, 80, [
            .snare:     ".... x... .... x...",
            .kick:      "x... .... x... ....",
        ]),
        make("fourFloor", "Four on the Floor", .first, 100, [
            .clap:      ".... x... .... x...",
            .kick:      "x... x... x... x...",
        ]),
        make("quarterHats", "Hats on the Beat", .first, 80, [
            .closedHat: "x... x... x... x...",
            .snare:     ".... x... .... x...",
            .kick:      "x... .... x... ....",
        ]),
        make("rock", "Basic Rock Beat", .first, 75, [
            .closedHat: "x.x. x.x. x.x. x.x.",
            .snare:     ".... x... .... x...",
            .kick:      "x... .... x... ....",
        ]),
        make("rockPush", "Rock Beat with a Push", .backbeats, 75, [
            .closedHat: "x.x. x.x. x.x. x.x.",
            .snare:     ".... x... .... x...",
            .kick:      "x... .... x.x. ....",
        ]),
        make("house", "House Beat", .backbeats, 110, [
            .openHat:   "..x. ..x. ..x. ..x.",
            .clap:      ".... x... .... x...",
            .kick:      "x... x... x... x...",
        ]),
        make("offKick", "Kick off the Beat", .backbeats, 75, [
            .closedHat: "x.x. x.x. x.x. x.x.",
            .snare:     ".... x... .... x...",
            .kick:      "x... ..x. ..x. ....",
        ]),
        make("halfTime", "Half-Time", .backbeats, 90, [
            .closedHat: "x.x. x.x. x.x. x.x.",
            .snare:     ".... .... x... ....",
            .kick:      "x... ..x. .... ..x.",
        ]),
        make("hatSixteenths", "Sixteenth Hats", .sixteenths, 60, [
            .closedHat: "xxxx xxxx xxxx xxxx",
            .snare:     ".... x... .... x...",
            .kick:      "x... .... x... ....",
        ]),
        make("boomBap", "Boom Bap", .sixteenths, 65, [
            .closedHat: "x.x. x.x. x.x. x.x.",
            .snare:     ".... x... .... x...",
            .kick:      "x..x .... ..x. ....",
        ]),
        make("funk", "Funk Beat", .sixteenths, 65, [
            .closedHat: "x.x. x.x. x.x. x.x.",
            .snare:     ".... x..x .x.. x...",
            .kick:      "x.x. .... ..x. ....",
        ]),
        make("snareFill", "Snare Fill", .fills, 70, [
            .closedHat: "x.x. x.x. x.x. x.x.  x.x. x.x. .... ....",
            .snare:     ".... x... .... x...  .... x... xxxx xxxx",
            .kick:      "x... .... x... ....  x... .... .... ....",
        ]),
        make("tomFill", "Around the Toms", .fills, 65, [
            .crash:     "x... .... .... ....  .... .... .... ....",
            .closedHat: "..x. x.x. x.x. x.x.  x.x. x.x. .... ....",
            .highTom:   ".... .... .... ....  .... .... x.x. ....",
            .floorTom:  ".... .... .... ....  .... .... .... x.x.",
            .snare:     ".... x... .... x...  .... x... .... ....",
            .kick:      "x... .... x... ....  x... .... .... ....",
        ]),
    ]

    public static func groove(id: String) -> Groove? { all.first { $0.id == id } }

    /// `GrooveTests` checks that every one is well formed.
    static func make(_ id: String, _ title: String, _ level: Level, _ bpm: Int, _ rows: [DrumPiece: String]) -> Groove {
        Groove(id: id, title: title, level: level, bpm: bpm, rows: rows)!
    }
}

/// A groove played a number of times in a row: what to judge, and what a run says about each hit and piece.
public struct GrooveTake: Sendable, Equatable {
    /// How one piece of the kit went.
    public struct PieceResult: Sendable, Equatable {
        public let piece: DrumPiece
        public let right: Int
        public let total: Int
        /// Early (negative) or late, on average. Nil when it was never hit.
        public let offset: Duration?
        /// How far off, whichever way.
        public let distance: Duration?
    }

    public let groove: Groove
    public let loops: Int
    public let moments: [KeyRun.Moment]
    /// What each note of each moment is; steps count on through the repeats.
    private let cells: [[Groove.Cell]]

    public init(_ groove: Groove, loops: Int) {
        self.groove = groove
        self.loops = max(1, loops)
        let hits = groove.hits
        cells = (0..<max(1, loops)).flatMap { loop in
            Dictionary(grouping: hits, by: \.step).sorted { $0.key < $1.key }
                .map { step, cells in cells.map { Groove.Cell($0.piece, step + loop * groove.stepCount) } }
        }
        moments = cells.map { KeyRun.Moment(beat: Double($0[0].step) / Double(Groove.stepsPerBeat), notes: $0.map(\.piece.note)) }
    }

    public var plan: BeatPlan {
        BeatPlan(beatsPerBar: Groove.beatsPerBar, beatCount: groove.beatCount * loops, onsets: moments.map(\.beat))
    }

    /// The pieces to sound at a moment.
    public func pieces(atMoment index: Int) -> [DrumPiece] { cells[index].map(\.piece) }

    /// The marks to show on the grid: while it runs, those of the time through that's being played; after it, the worst of each.
    public func marks(_ run: KeyRun) -> [Groove.Cell: TempoResult.Mark] {
        let perLoop = moments.count / loops
        let next = run.marks.firstIndex { $0.contains(nil) }
        let shown = next.map { $0 / perLoop * perLoop..<($0 / perLoop + 1) * perLoop } ?? moments.indices
        var marks: [Groove.Cell: TempoResult.Mark] = [:]
        for index in shown {
            for (cell, mark) in zip(cells[index], run.marks[index]) {
                guard let mark else { continue }
                let square = Groove.Cell(cell.piece, cell.step % groove.stepCount)
                if let other = marks[square], other.severity >= mark.severity { continue }
                marks[square] = mark
            }
        }
        return marks
    }

    public func results(_ run: KeyRun) -> [PieceResult] {
        groove.pieces.map { piece in
            var right = 0, total = 0, offsets: [Duration] = []
            for (index, moment) in cells.enumerated() {
                for (note, cell) in moment.enumerated() where cell.piece == piece {
                    total += 1
                    if run.marks[index][note] == .right { right += 1 }
                    if let offset = run.offsets[index][note] { offsets.append(offset) }
                }
            }
            func average(_ values: [Duration]) -> Duration? { values.isEmpty ? nil : values.reduce(.zero, +) / values.count }
            return PieceResult(piece: piece, right: right, total: total, offset: average(offsets),
                               distance: average(offsets.map { max($0, .zero - $0) }))
        }
    }

    /// "Your snare lands 24 ms late": the piece furthest off, once it's more than a hair and more than once.
    public func tendency(_ run: KeyRun) -> String? {
        let results = results(run).filter { $0.total > 1 && $0.offset != nil }
        guard let worst = results.max(by: { abs($0.offset!.seconds) < abs($1.offset!.seconds) }) else { return nil }
        let milliseconds = Int((worst.offset!.seconds * 1000).rounded())
        guard abs(milliseconds) >= 15 else { return "Everything right on the beat on average" }
        return "Your \(worst.piece.title.lowercased()) lands \(abs(milliseconds)) ms \(milliseconds < 0 ? "early" : "late") on average"
    }
}

private extension TempoResult.Mark {
    var severity: Int {
        switch self {
        case .right: 0
        case .early, .late: 1
        case .wrongKey: 2
        case .missed: 3
        }
    }
}

extension StatsBook {
    /// Adds a finished run: the groove (right when every hit was), and how each piece landed.
    public mutating func record(_ run: KeyRun, of take: GrooveTake, at date: Date, sinceLastAnswer: Double? = nil, calendar: Calendar = .current) {
        let isClean = TempoResult(run).isClean
        let beats = take.plan.countInBeats + take.plan.beatCount
        history.record(mode: DrumSettings.groovesMode, isCorrect: isClean, seconds: (run.grid.beatDuration * beats).seconds,
                       sinceLastAnswer: sinceLastAnswer, on: PracticeDay(date, calendar: calendar))
        let results = take.results(run)
        let distances = results.compactMap(\.distance)
        entries[take.groove.statsKey, default: NoteStats()].record(
            isCorrect: isClean, responseTime: distances.isEmpty ? nil : distances.reduce(.zero, +) / distances.count, at: date)
        for result in results {
            entries[Groove.hitKey(result.piece), default: NoteStats()]
                .record(isCorrect: result.right == result.total, responseTime: result.distance, offset: result.offset, at: date)
        }
    }
}
