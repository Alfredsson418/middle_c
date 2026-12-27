/// A piece of the drum kit, in the order of the step grid's rows: cymbals on top, the kick at the bottom.
///
/// Answers compare pieces, not notes: which pad sends what depends on the controller (`PadLayout`).
public enum DrumPiece: String, CaseIterable, Codable, Sendable, Hashable {
    case crash, ride, openHat, closedHat, pedalHat, highTom, lowTom, floorTom, clap, snare, sideStick, kick

    /// Its notes in the General MIDI drum map, the usual one first.
    public var notes: [Int] {
        switch self {
        case .kick: [36, 35]
        case .sideStick: [37]
        case .snare: [38, 40]
        case .clap: [39]
        case .floorTom: [41, 43]
        case .closedHat: [42]
        case .pedalHat: [44]
        case .lowTom: [45, 47]
        case .openHat: [46]
        case .highTom: [48, 50]
        case .crash: [49, 57]
        case .ride: [51, 59]
        }
    }

    /// The note it sounds and is judged as.
    public var note: Int { notes[0] }

    /// The piece General MIDI puts on a note.
    public init?(generalMIDI note: Int) {
        guard let piece = Self.allCases.first(where: { $0.notes.contains(note) }) else { return nil }
        self = piece
    }

    public var title: String {
        switch self {
        case .crash: "Crash"
        case .ride: "Ride"
        case .openHat: "Open Hi-Hat"
        case .closedHat: "Closed Hi-Hat"
        case .pedalHat: "Pedal Hi-Hat"
        case .highTom: "High Tom"
        case .lowTom: "Low Tom"
        case .floorTom: "Floor Tom"
        case .clap: "Clap"
        case .snare: "Snare"
        case .sideStick: "Side Stick"
        case .kick: "Kick"
        }
    }

    /// Fits on a pad.
    public var shortTitle: String {
        switch self {
        case .openHat: "Open Hat"
        case .closedHat: "Closed Hat"
        case .pedalHat: "Pedal Hat"
        default: title
        }
    }
}

/// A 4×4 pad controller: the note each pad sends, and the piece of the kit it plays. Pads count from the bottom left, row by
/// row upwards, as on most controllers.
public struct PadLayout: Codable, Sendable, Equatable {
    public struct Pad: Codable, Sendable, Equatable {
        public var note: Int
        /// Nil: the pad plays nothing here.
        public var piece: DrumPiece?

        public init(note: Int, piece: DrumPiece?) {
            self.note = note
            self.piece = piece
        }
    }

    public static let columns = 4
    public static let padCount = 16

    public private(set) var pads: [Pad]

    /// Notes 36 to 51, with the pieces General MIDI gives them.
    public static let generalMIDI = PadLayout(pads: (36..<52).map { Pad(note: $0, piece: DrumPiece(generalMIDI: $0)) })

    private init(pads: [Pad]) { self.pads = pads }

    private enum CodingKeys: String, CodingKey { case pads }

    public init(from decoder: any Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self).decode([Pad].self, forKey: .pads)
        let notes = saved.map(\.note)
        let isUsable = saved.count == Self.padCount && Set(notes).count == notes.count && notes.allSatisfy((0...127).contains)
        pads = isUsable ? saved : Self.generalMIDI.pads
    }

    /// What a note plays: its pad's piece, or for notes no pad sends the one General MIDI has there.
    public func piece(for note: Int) -> DrumPiece? {
        if let pad = pads.first(where: { $0.note == note }) { return pad.piece }
        return DrumPiece(generalMIDI: note)
    }

    /// Pieces some pad plays.
    public var pieces: Set<DrumPiece> { Set(pads.compactMap(\.piece)) }

    /// The first pad that plays a piece.
    public func pad(for piece: DrumPiece) -> Int? { pads.firstIndex { $0.piece == piece } }

    /// Gives a pad the note a controller sends for it. A pad that had that note takes over this one's, so no two are alike.
    public mutating func setNote(_ note: Int, ofPad index: Int) {
        guard pads.indices.contains(index), (0...127).contains(note) else { return }
        if let other = pads.firstIndex(where: { $0.note == note }) { pads[other].note = pads[index].note }
        pads[index].note = note
    }

    public mutating func setPiece(_ piece: DrumPiece?, ofPad index: Int) {
        guard pads.indices.contains(index) else { return }
        pads[index].piece = piece
    }
}

/// The Mac's keyboard as pads: the four keys from 1, Q, A and Z are the four rows. By position (`keyCode`), like
/// `MusicalTypingKeyboard`.
public struct PadTypingKeyboard: Sendable, Equatable {
    /// Hardware keyCode → pad, from the bottom left.
    public static let keyPads: [UInt16: Int] = [
        0x06: 0, 0x07: 1, 0x08: 2, 0x09: 3,      // Z X C V
        0x00: 4, 0x01: 5, 0x02: 6, 0x03: 7,      // A S D F
        0x0C: 8, 0x0D: 9, 0x0E: 10, 0x0F: 11,    // Q W E R
        0x12: 12, 0x13: 13, 0x14: 14, 0x15: 15,  // 1 2 3 4
    ]
    /// Key caps by pad.
    public static let labels = ["Z", "X", "C", "V", "A", "S", "D", "F", "Q", "W", "E", "R", "1", "2", "3", "4"]

    /// The note each pad sends.
    public let notes: [Int]
    private var held: [UInt16: UInt8] = [:]

    public init(_ layout: PadLayout) { notes = layout.pads.map(\.note) }

    public mutating func keyDown(_ keyCode: UInt16) -> MusicalTypingKeyboard.Output? {
        guard held[keyCode] == nil, let pad = Self.keyPads[keyCode], let note = UInt8(exactly: notes[pad]) else { return nil }
        held[keyCode] = note
        return .noteOn(note)
    }

    public mutating func keyUp(_ keyCode: UInt16) -> MusicalTypingKeyboard.Output? {
        held.removeValue(forKey: keyCode).map { .noteOff($0) }
    }

    public mutating func releaseAll() -> [MusicalTypingKeyboard.Output] {
        defer { held.removeAll() }
        return held.values.sorted().map { .noteOff($0) }
    }
}

/// Pads: a piece of the kit is named, and you hit its pad. Keyed `drums:pad:snare`.
public struct DrumPieceItem: QuizItem {
    public var piece: DrumPiece

    public init(piece: DrumPiece) { self.piece = piece }

    public var pitch: SpelledPitch { SpelledPitch(midi: piece.note) }
    public var statsKey: String { Self.statsKey(piece) }

    public static func statsKey(_ piece: DrumPiece) -> String { "\(DrumSettings.mode):pad:\(piece.rawValue)" }
}
