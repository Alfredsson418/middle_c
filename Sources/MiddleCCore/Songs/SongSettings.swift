/// How songs are played. Hand-written decoding with defaults, like `PracticeSettings`.
public struct SongSettings: Codable, Sendable, Equatable {
    /// With the click, or at your own pace.
    public var inTime = false
    /// The passage again and again.
    public var loops = false
    public var hands: SongHands = .both
    /// Songs are fitted to it.
    public var keyboard: KeyboardSize = .keys88

    /// Suggested ones, over and under the notes.
    public var showsFingers = false

    public static let mode = "songs"

    public init() {}

    private enum CodingKeys: String, CodingKey { case inTime, loops, hands, keyboard, showsFingers }

    public init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = SongSettings()
        inTime = (try? c.decodeIfPresent(Bool.self, forKey: .inTime)) ?? d.inTime
        loops = (try? c.decodeIfPresent(Bool.self, forKey: .loops)) ?? d.loops
        hands = (try? c.decodeIfPresent(SongHands.self, forKey: .hands)) ?? d.hands
        keyboard = (try? c.decodeIfPresent(KeyboardSize.self, forKey: .keyboard)) ?? d.keyboard
        showsFingers = (try? c.decodeIfPresent(Bool.self, forKey: .showsFingers)) ?? d.showsFingers
    }
}
