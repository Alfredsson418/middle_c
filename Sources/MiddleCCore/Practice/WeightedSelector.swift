/// Adaptive note selection: notes you get wrong or answer slowly come up more often.
///
///     weight = floor + accuracyWeight · (1 − smoothedAccuracy) + speedWeight · slowness
///
/// - `smoothedAccuracy` is Laplace-smoothed, so unseen notes count as 50%: they come up early and often
///   until there's data on them.
/// - `slowness` compares a note's average correct response time with the median across the candidates
///   that have one: 0 at or below the median, rising to 1 at `slowRatio` × the median, capped there.
///   Relative to your own median, so it adapts as you get faster overall.
/// - `floor` means every note in range keeps appearing, even mastered ones.
/// - The previous note gets weight 0: never twice in a row (unless it's the only candidate).
public struct WeightedSelector: Sendable {
    public var floor = 0.15
    public var accuracyWeight = 1.0
    public var speedWeight = 0.5
    /// A note this many times slower than the median gets the full speed weight.
    public var slowRatio = 2.0

    public init() {}

    public func weights(for candidates: [PracticeItem], stats: StatsBook, excluding previous: PracticeItem?) -> [Double] {
        let times = candidates.compactMap { stats[$0]?.averageResponseTime }.sorted()
        let median = times.isEmpty ? nil : times[times.count / 2]

        return candidates.map { item in
            if item == previous && candidates.count > 1 { return 0 }
            let noteStats = stats[item] ?? NoteStats()
            var weight = floor + accuracyWeight * (1 - noteStats.smoothedAccuracy)
            if let median, median > 0, let time = noteStats.averageResponseTime {
                let slowness = min(1, max(0, (time / median - 1) / (slowRatio - 1)))
                weight += speedWeight * slowness
            }
            return weight
        }
    }

    public func select(
        from candidates: [PracticeItem],
        stats: StatsBook,
        excluding previous: PracticeItem?,
        using rng: inout some RandomNumberGenerator
    ) -> PracticeItem? {
        let weights = weights(for: candidates, stats: stats, excluding: previous)
        let total = weights.reduce(0, +)
        guard total > 0 else { return candidates.first }
        var pick = Double.random(in: 0..<total, using: &rng)
        for (item, weight) in zip(candidates, weights) {
            if pick < weight { return item }
            pick -= weight
        }
        // Floating-point rounding can leave `pick` a hair above the last bucket.
        return weights.lastIndex { $0 > 0 }.map { candidates[$0] }
    }
}
