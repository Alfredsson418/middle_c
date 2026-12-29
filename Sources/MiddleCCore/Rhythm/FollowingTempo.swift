/// A band that goes along with the player: a little faster after a round where every note was found, a little slower after
/// two hard ones in a row. One bad round is only one bad round.
public struct FollowingTempo: Sendable, Equatable {
    public enum Change: Sendable { case faster, slower }

    public private(set) var bpm: Int
    /// What the last round led to; nil when the tempo stayed.
    public private(set) var change: Change?
    private var hardRounds = 0
    private let range: ClosedRange<Int>

    /// Small enough that the hands hardly notice.
    static let step = 4
    /// Less than this found makes a round a hard one.
    static let hardShare = 0.6

    public init(bpm: Int, in range: ClosedRange<Int>) {
        self.bpm = bpm.clamped(to: range)
        self.range = range
    }

    /// `share` is how much of the round was found, 0…1. A round nobody played in isn't one to tell this about.
    public mutating func roundEnded(share: Double, isClean: Bool) {
        let before = bpm
        hardRounds = share < Self.hardShare ? hardRounds + 1 : 0
        if isClean {
            bpm = faster
        } else if hardRounds == 2 {
            bpm = slower
            hardRounds = 0
        }
        change = bpm > before ? .faster : bpm < before ? .slower : nil
    }

    /// What the next round could be played at, so that the band can have it ready.
    public var choices: [Int] { ([faster] + (hardRounds == 1 ? [slower] : [])).filter { $0 != bpm } }

    private var faster: Int { min(bpm + Self.step, range.upperBound) }
    private var slower: Int { max(bpm - Self.step, range.lowerBound) }
}
