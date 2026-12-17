public enum NoteSelection {
    /// Uniform random choice that never repeats the previous item, unless it is the only candidate.
    /// Milestone 5 adds weighted selection alongside this.
    public static func uniform(
        from candidates: [PracticeItem],
        excluding previous: PracticeItem?,
        using rng: inout some RandomNumberGenerator
    ) -> PracticeItem? {
        let pool = candidates.filter { $0 != previous }
        return (pool.isEmpty ? candidates : pool).randomElement(using: &rng)
    }
}

/// SplitMix64: a tiny, fast, well-distributed PRNG. Seedable, so tests of random selection are deterministic.
/// (`SystemRandomNumberGenerator` can't be seeded.)
public struct SeededRandomNumberGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) { state = seed }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
