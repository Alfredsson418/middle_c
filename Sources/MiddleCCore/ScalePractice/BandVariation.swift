/// Which of a style's ways of playing the band uses, so it isn't the same band each time. Everything 0 is the style at its
/// plainest. Numbers past what a style has go round.
public struct BandVariation: Sendable, Hashable {
    public static let progressions = 4
    /// Of drums, bass, chord rhythms and sounds.
    public static let ways = 3

    public var progression = 0
    public var drums = 0
    public var bass = 0
    public var comping = 0
    /// The instruments.
    public var sound = 0

    public init() {}

    /// The same number for everything.
    public init(all number: Int) {
        (progression, drums, bass, comping, sound) = (number, number, number, number, number)
    }

    /// Another one, with other chords, drums and instruments than the last.
    public static func next(after last: BandVariation?, using rng: inout some RandomNumberGenerator) -> BandVariation {
        func pick(_ count: Int, not old: Int?) -> Int { (0..<count).filter { $0 != old }.randomElement(using: &rng)! }
        var new = BandVariation()
        new.progression = pick(progressions, not: last?.progression)
        new.drums = pick(ways, not: last?.drums)
        new.bass = pick(ways, not: nil)
        new.comping = pick(ways, not: nil)
        new.sound = pick(ways, not: last?.sound)
        return new
    }
}

extension BandPatterns {
    init(_ style: BandStyle, variation: BandVariation) {
        self.init(style)
        let more = Self.more(style)
        drums = ([drums] + more.drums)[variation.drums % (more.drums.count + 1)]
        bass = ([bass] + more.bass)[variation.bass % (more.bass.count + 1)]
        comping = ([comping] + more.comping)[variation.comping % (more.comping.count + 1)]
    }

    /// Besides the usual ones. Any of them goes with any other.
    private static func more(_ style: BandStyle) -> (drums: [[Drums]], bass: [[Bass]], comping: [[Comping]]) {
        switch style {
        case .pop:
            let clap = (DrumPiece.clap, ".... X... .... X..."), snare = (DrumPiece.snare, ".... x... .... x...")
            return ([[[(.closedHat, "x.x. x.x. x.x. x.xo"), clap, snare, (.kick, "X... ...x ..X. ....")],
                      [(.closedHat, "x.x. x.x. x.x. xoxo"), clap, snare, (.kick, "X... ...x ..X. ..x.")]],
                     [[(.closedHat, "xo.o xo.o xo.o xo.o"), (.openHat, "..x. ..x. ..x. ..x."), clap, (.kick, "X... X... X... X...")]]],
                    [[[(0, 0.6, .root), (3, 0.6, .root), (6, 0.9, .root), (10, 0.4, .root), (12, 0.4, .fifth), (14, 0.4, .octave)]],
                     [[(0, 1.9, .root), (8, 1.4, .root), (14, 0.4, .fifth)]]],
                    [[[(0, 1.9), (8, 1.9)], [(0, 1.9), (8, 0.9), (12, 0.9)]], [[(2, 0.4), (6, 0.4), (10, 0.4), (14, 0.4)]]])
        case .blues:
            return ([[[(.closedHat, "x.o. x.o. x.o. x.o."), (.snare, ".... X... .... X..."), (.kick, "X.o. .... X.o. ....")]],
                     [[(.ride, "X... x.o. X... x.o."), (.snare, ".... X... .... X..."), (.kick, "X... x... X... x...")],
                      [(.ride, "X... x.o. X... x.o."), (.snare, ".... X.o. .... X..."), (.kick, "X... x... X... x...")]]],
                    [[[(0, 0.6, .root), (2, 0.3, .root), (4, 0.6, .third), (6, 0.3, .third), (8, 0.6, .fifth), (10, 0.3, .fifth), (12, 0.6, .third), (14, 0.3, .third)]],
                     [[(0, 1.8, .root), (8, 1.8, .fifth)]]],
                    [[[(2, 0.3), (6, 0.3), (10, 0.3), (14, 0.3)]], [[(0, 1.8), (8, 1.8)]]])
        case .swing:
            let foot = (DrumPiece.pedalHat, ".... x... .... x...")
            return ([[[(.ride, "X... x... X... x.o."), foot, (.kick, "o... .... o... ....")], [(.ride, "X... x.o. X... x..."), foot, (.kick, "o... .... o... ....")]],
                     [[(.ride, "x... X.o. x... X.o."), foot, (.snare, "o... o... o... o.o."), (.kick, "o... .... o... ..o.")]]],
                    [[[(0, 1.8, .root), (8, 1.8, .fifth)]],
                     [[(0, 0.9, .octave), (4, 0.9, .fifth), (8, 0.9, .third), (12, 0.9, .root)], [(0, 0.9, .root), (4, 0.9, .third), (8, 0.9, .fifth), (12, 0.9, .octave)]]],
                    [[[(0, 0.7), (4, 0.7), (8, 0.7), (12, 0.7)]], [[(0, 0.4), (6, 1.2)]]])
        case .lofi:
            let snare = (DrumPiece.snare, ".... x... .... x...")
            return ([[[(.closedHat, "x.o. x.o. x.o. x.o."), snare, (.kick, "X... .... x.X. ....")], [(.closedHat, "x.o. x.o. x.o. x.oo"), snare, (.kick, "X... ..o. x.X. ....")]],
                     [[(.closedHat, "..o. ..o. ..o. ..oo"), snare, (.kick, "X..x .... ..X. ...o")], [(.closedHat, "..o. ..o. ..oo ..o."), snare, (.kick, "X..x .... ..X. ....")]]],
                    [[[(0, 3.5, .root)]], [[(0, 0.9, .root), (6, 0.4, .fifth), (8, 1.4, .octave)]]],
                    [[[(0, 3.6)]], [[(2, 1.2), (8, 1.6)]]])
        case .waltz:
            return ([[[(.kick, "X... .... ...."), (.closedHat, "x... o... o..."), (.sideStick, ".... x... x...")]],
                     [[(.kick, "X... .... ..o."), (.ride, "x... x.o. x..."), (.pedalHat, ".... x... ....")]]],
                    [[[(0, 1.8, .root)], [(0, 1.8, .fifth)]], [[(0, 0.9, .root), (4, 0.9, .third), (8, 0.9, .fifth)]]],
                    [[[(0, 2.8)]], [[(4, 0.7), (8, 0.4), (10, 0.4)], [(4, 1.7)]]])
        case .bossa:
            let hat = (DrumPiece.closedHat, "xoxo xoxo xoxo xoxo"), kick = (DrumPiece.kick, "x... ..o. x... ..o.")
            let plain = (DrumPiece.closedHat, "x.o. x.o. x.o. x.o.")
            return ([[[plain, kick, (.sideStick, ".... x... ..x. ....")], [plain, kick, (.sideStick, "x... ..x. .... x...")]],
                     [[hat, kick, (.sideStick, "x... ..x. .... x...")], [hat, kick, (.sideStick, "..x. .... x... x...")]]],
                    [[[(0, 1.9, .root), (8, 1.9, .fifth)]], [[(0, 1.4, .root), (6, 0.4, .octave), (8, 1.4, .fifth), (14, 0.4, .fifth)]]],
                    [[[(0, 0.4), (6, 0.4), (12, 0.9)], [(4, 0.4), (10, 0.9)]], [[(0, 1.4), (6, 0.9), (12, 0.9)]]])
        }
    }
}
