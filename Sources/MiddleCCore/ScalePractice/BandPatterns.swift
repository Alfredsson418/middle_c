/// What each part plays in a style, a bar of sixteenths at a time. "X" is loud, "x" normal and "o" soft. Lengths are in beats.
/// Where there are several bars, they take turns.
struct BandPatterns {
    typealias Drums = [(piece: DrumPiece, row: String)]
    typealias Bass = [(step: Int, length: Double, tone: BassTone)]
    typealias Comping = [(step: Int, length: Double)]

    enum BassTone { case root, third, fifth, octave }

    var drums: [Drums]
    /// Ends a short loop, or half a section.
    var turn: Drums
    /// End a section.
    var fills: [Drums]
    var bass: [Bass]
    /// The last beat of a bar steps to the next chord's root, when that's another one.
    var bassLeads = false
    var comping: [Comping]
    /// How far apart a chord's notes come, as under a guitarist's hand, in beats.
    var strum = 0.0
    /// The 9th on top of every chord, where the scale has it.
    var addsNinths = false
    /// How late the snare is, in beats.
    var snareDelay = 0.0

    init(_ style: BandStyle) {
        switch style {
        case .pop:
            // The kick on every beat, a clap on 2 and 4, and chords that push ahead of the beat: three, three, two.
            let kick = (DrumPiece.kick, "X... X... X... X..."), clap = (DrumPiece.clap, ".... X... .... X..."), snare = (DrumPiece.snare, ".... x... .... x...")
            drums = [[(.closedHat, "o.x. o.x. o.x. o.x."), clap, snare, kick],
                     [(.closedHat, "o.x. o.x. o.x. o.xo"), clap, snare, (.kick, "X... X... X... X..o")]]
            turn = [(.closedHat, "o.x. o.x. o.x. ...."), clap, (.snare, ".... x... .... x.ox"), kick]
            // One builds up, the other drops out just before the next section.
            fills = [[(.closedHat, "o.x. o.x. .... ...."), (.snare, "o.o. o.o. xxxx xxXX"), (.kick, "X... X... X... X...")],
                     [(.closedHat, "o.x. o.x. .... ...."), clap, (.snare, ".... x... ..x. ..xX"), (.kick, "X... X... .... ....")]]
            let steady = [0, 2, 4, 6, 8, 10, 12].map { (step: $0, length: 0.42, tone: BassTone.root) }
            bass = [steady + [(14, 0.42, .octave)], steady + [(14, 0.42, .fifth)]]
            comping = [[(0, 0.65), (3, 0.65), (6, 0.9), (10, 0.4), (12, 0.9)], [(0, 0.65), (3, 0.65), (6, 1.4), (12, 0.9)]]
        case .blues:
            drums = [[(.ride, "x.o. x.o. x.o. x.o."), (.snare, ".... X... .... X..."), (.kick, "X... .... X... ....")],
                     [(.ride, "x.o. x.o. x.o. x.o."), (.snare, ".... X... ..o. X..."), (.kick, "X... ..o. X... ....")]]
            turn = [(.ride, "x.o. x.o. x... ...."), (.snare, ".... X... ..x. X.x."), (.kick, "X... .... X... ....")]
            fills = [[(.ride, "x.o. x... .... ...."), (.snare, ".... X... x.x. ...."), (.highTom, ".... .... .... x.x."), (.kick, "X... .... X... X...")],
                     [(.ride, "x.o. x.o. .... ...."), (.snare, ".... X... x... ...."), (.highTom, ".... .... ..x. ...."),
                      (.lowTom, ".... .... .... x..."), (.floorTom, ".... .... .... ..X."), (.kick, "X... .... X... ....")]]
            bass = [[(0, 0.9, .root), (4, 0.9, .third), (8, 0.9, .fifth), (12, 0.9, .octave)],
                    [(0, 0.9, .octave), (4, 0.9, .fifth), (8, 0.9, .third), (12, 0.9, .fifth)]]
            bassLeads = true
            comping = [[(0, 0.6), (6, 0.3), (8, 0.6), (14, 0.3)], [(4, 0.3), (6, 0.6), (12, 0.3)]]
            strum = 0.02
        case .swing:
            // Long, long-short on the ride, the foot's hi-hat on 2 and 4, and a bass that walks.
            let ride = (DrumPiece.ride, "x... X.o. x... X.o."), foot = (DrumPiece.pedalHat, ".... x... .... x..."), kick = (DrumPiece.kick, "o... o... o... o...")
            drums = [[ride, foot, kick], [ride, foot, kick, (.snare, ".... ..o. .... ....")], [ride, foot, kick], [ride, foot, kick, (.snare, "..o. .... .... ..o.")]]
            turn = [(.ride, "x... X.o. x... X..."), foot, (.snare, ".... .... ..o. ..x."), kick]
            fills = [[(.ride, "x... X.o. .... ...."), foot, (.snare, ".... .... x.x. x..."), (.highTom, ".... .... .... ..x."), (.kick, "o... o... .... ..x.")],
                     [(.ride, "x... X... .... ...."), foot, (.snare, ".... ..x. x... ...."), (.highTom, ".... .... ..x. ...."),
                      (.floorTom, ".... .... .... x.x."), (.kick, "o... o... o... ....")]]
            bass = [[(0, 0.9, .root), (4, 0.9, .third), (8, 0.9, .fifth), (12, 0.9, .third)],
                    [(0, 0.9, .root), (4, 0.9, .fifth), (8, 0.9, .octave), (12, 0.9, .fifth)]]
            bassLeads = true
            comping = [[(0, 1.2), (6, 0.4)], [(6, 0.4), (12, 0.6)], [(0, 0.4), (10, 0.9)], [(2, 0.4), (8, 1.2)]]
            strum = 0.02
        case .lofi:
            // A dusty hip-hop beat: the snare drags a little (`snareDelay`).
            drums = [[(.closedHat, "o.o. o.oo o.o. o.o."), (.snare, ".... x... .... x..."), (.kick, "X... ...x ..x. ....")],
                     [(.closedHat, "o.o. o.o. o.oo o.o."), (.snare, ".... x..o .... x..o"), (.kick, "X... .... ..x. .o..")]]
            turn = [(.closedHat, "o.o. o.oo o.o. ...."), (.openHat, ".... .... .... ..o."), (.snare, ".... x... .... x..."), (.kick, "X... ...x ..x. ....")]
            fills = [[(.closedHat, "o.o. o.oo .... ...."), (.openHat, ".... .... .... ..x."), (.snare, ".... x... ..o. x..."), (.kick, "X... ...x x... ....")],
                     [(.closedHat, "o.o. o.o. oooo ...."), (.snare, ".... x... .... x.ox"), (.kick, "X... .... ..x. ....")]]
            bass = [[(0, 1.6, .root), (7, 0.4, .root), (10, 1.2, .fifth)], [(0, 2.2, .root), (10, 0.7, .octave), (14, 0.4, .fifth)]]
            comping = [[(0, 2.3), (10, 1.3)], [(0, 1.6), (7, 2.0)]]
            strum = 0.05
            addsNinths = true
            snareDelay = 0.035
        case .waltz:
            drums = [[(.kick, "X... .... ...."), (.closedHat, ".... x... x..."), (.snare, ".... o... o...")],
                     [(.kick, "X... .... ...."), (.closedHat, ".... x... x.o."), (.snare, ".... o... o...")]]
            turn = [(.kick, "X... .... ...."), (.closedHat, ".... x... ...."), (.snare, ".... o... x.x.")]
            fills = [[(.kick, "X... .... ...."), (.snare, ".... x.x. ...."), (.highTom, ".... .... x..."), (.floorTom, ".... .... ..x.")],
                     [(.kick, "X... .... ...."), (.closedHat, ".... x... ...."), (.snare, ".... ..x. x.xx")]]
            bass = [[(0, 1.8, .root)]]
            comping = [[(4, 0.7), (8, 0.7)], [(4, 0.7), (8, 0.4), (10, 0.4)]]
            strum = 0.03
        case .bossa:
            // The stick's pattern takes two bars; bass and kick go in the same rhythm under it.
            let hat = (DrumPiece.closedHat, "x.o. x.o. x.o. x.o."), kick = (DrumPiece.kick, "x... ..o. x... ..o.")
            drums = [[hat, kick, (.sideStick, "x... ..x. .... x...")], [hat, kick, (.sideStick, ".... x... ..x. ....")]]
            turn = [hat, kick, (.sideStick, ".... x... ..x. ..x.")]
            fills = [[(.closedHat, "x.o. x.o. .... ...."), kick, (.sideStick, ".... x... x.x. ...."), (.highTom, ".... .... .... x..."), (.lowTom, ".... .... .... ..x.")],
                     [(.closedHat, "x.o. x.o. x... ...."), kick, (.sideStick, ".... x... ..x. x.xx")]]
            bass = [[(0, 1.4, .root), (6, 0.4, .fifth), (8, 1.4, .fifth), (14, 0.4, .root)]]
            comping = [[(0, 0.9), (4, 0.4), (10, 0.9), (14, 0.4)], [(2, 0.4), (6, 0.9), (12, 0.9)]]
            strum = 0.03
        }
    }

    /// The same bar held back, or with more to it.
    static func drums(_ bar: Drums, style: BandStyle, energy: BandSection.Energy) -> Drums {
        bar.map { piece, row in
            switch (energy, piece, style) {
            case (.light, .snare, .pop), (.light, .snare, .blues), (.light, .snare, .lofi): (.sideStick, row.replacingOccurrences("X", with: "x"))
            case (.light, .ride, .blues): (.closedHat, row)
            case (.light, .clap, .pop): (piece, row.replacingOccurrences("X", with: "o"))
            // Off the hi-hat and on to the ride, for a wider sound.
            case (.full, .closedHat, .waltz): (.ride, row)
            default: (piece, row)
            }
        }
    }
}

private extension String {
    func replacingOccurrences(_ mark: Character, with other: Character) -> String { String(map { $0 == mark ? other : $0 }) }
}
