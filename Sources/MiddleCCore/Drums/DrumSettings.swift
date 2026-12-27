/// Which pieces of the kit come up in Pads.
public enum DrumKitSize: String, CaseIterable, Codable, Sendable {
    case basic, common, full

    public var title: String {
        switch self {
        case .basic: "Kick, Snare and Hi-Hats"
        case .common: "With Toms, Cymbals and Clap"
        case .full: "Every Pad"
        }
    }

    public var pieces: [DrumPiece] {
        switch self {
        case .basic: [.kick, .snare, .closedHat, .openHat]
        case .common: Self.basic.pieces + [.clap, .floorTom, .lowTom, .highTom, .crash, .ride]
        case .full: DrumPiece.allCases
        }
    }
}

/// Finger Drumming's own settings. Hand-written decoding with defaults, like `PracticeSettings`.
public struct DrumSettings: Codable, Sendable, Equatable {
    public enum Exercise: String, CaseIterable, Codable, Sendable {
        case pads, grooves
        public var title: String { self == .pads ? "Pads" : "Grooves" }
    }

    /// Its id among the practice modes, and the prefix of its stats keys.
    public static let mode = "drums"

    public var exercise = Exercise.pads
    public var kit = DrumKitSize.basic
    /// Names on the pads while looking for them.
    public var showsNames = false
    /// The chosen groove's id.
    public var groove = Groove.all[0].id
    /// Tempo by groove, once it's been changed.
    public var tempos: [String: Int] = [:]
    /// Times through the groove before it's judged as a whole.
    public var loops = 2
    /// A clean run raises the tempo.
    public var speedsUp = true
    /// Sound the kit for hits on a MIDI controller: unlike a piano, most have no sound of their own.
    public var soundsMIDIPads = true
    public var layout = PadLayout.generalMIDI

    public static let loopChoices = [1, 2, 4]
    /// Beats per minute added after a clean run.
    public static let speedStep = 4

    public init() {}

    private enum CodingKeys: String, CodingKey { case exercise, kit, showsNames, groove, tempos, loops, speedsUp, soundsMIDIPads, layout }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = DrumSettings()
        exercise = (try? c.decodeIfPresent(Exercise.self, forKey: .exercise)) ?? d.exercise
        kit = (try? c.decodeIfPresent(DrumKitSize.self, forKey: .kit)) ?? d.kit
        showsNames = (try? c.decodeIfPresent(Bool.self, forKey: .showsNames)) ?? d.showsNames
        let saved = (try? c.decodeIfPresent(String.self, forKey: .groove)) ?? d.groove
        groove = Groove.groove(id: saved) == nil ? d.groove : saved
        tempos = ((try? c.decodeIfPresent([String: Int].self, forKey: .tempos)) ?? d.tempos)
            .mapValues { $0.clamped(to: MetronomeSettings.tempoRange) }
        let savedLoops = (try? c.decodeIfPresent(Int.self, forKey: .loops)) ?? d.loops
        loops = Self.loopChoices.contains(savedLoops) ? savedLoops : d.loops
        speedsUp = (try? c.decodeIfPresent(Bool.self, forKey: .speedsUp)) ?? d.speedsUp
        soundsMIDIPads = (try? c.decodeIfPresent(Bool.self, forKey: .soundsMIDIPads)) ?? d.soundsMIDIPads
        layout = (try? c.decodeIfPresent(PadLayout.self, forKey: .layout)) ?? d.layout
    }

    /// What Pads can ask: the kit's pieces that have a pad.
    public func candidates() -> [DrumPieceItem] {
        let pieces = layout.pieces
        return kit.pieces.filter(pieces.contains).map(DrumPieceItem.init)
    }

    public var chosenGroove: Groove { Groove.groove(id: groove) ?? Groove.all[0] }

    /// The chosen groove's tempo.
    public var bpm: Int {
        get { tempos[groove] ?? chosenGroove.bpm }
        set { tempos[groove] = newValue.clamped(to: MetronomeSettings.tempoRange) }
    }

    /// Everything that can come up, as stats keys.
    var statsKeys: Set<String> {
        exercise == .pads ? Set(candidates().map(\.statsKey)) : Set(Groove.all.map(\.statsKey))
    }
}
