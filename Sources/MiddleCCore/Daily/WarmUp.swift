import Foundation

/// Two minutes with things the player already knows, for days when a whole session is too much. Nothing new comes up, and
/// nothing that's still hard.
public enum WarmUp {
    public static let minutes = 2
    /// Fewer than this in a mode would be the same few over and over.
    static let least = 4
    /// The best known ones are enough for a minute.
    static let most = 12

    /// Modes with short answers, each set up to ask everything it has. The items then decide what does come up.
    private static let modes: [PathPractice] = [
        PathPractice("noteID", "Notes you know") { settings in
            settings.clefSetting = .grand
            settings.noteSet = .all
            settings.namesFade = false
            settings.includeAccidentals = true
            settings.includeRareSpellings = true
            settings.acceptAnyOctave = false
            for clef in Clef.allCases { settings.setRange(.twoLedgerLines, for: clef) }
        },
        PathPractice("geography", "Keys you know") { settings in
            settings.geography = GeographySettings()
            settings.geography.includeAccidentals = true
        },
        PathPractice("intervals", "Intervals you know") { settings in
            settings.intervals = IntervalSettings()
            settings.intervals.numbers = Set(IntervalSettings.numberChoices)
            settings.intervals.clef = .grand
        },
        PathPractice("chords", "Chords you know") { settings in
            settings.chords = ChordSettings()
            settings.chords.qualities = Set(ChordQuality.allCases)
            settings.chords.clef = .grand
            settings.chords.blackKeyRoots = true
        },
        PathPractice("keySignatures", "Keys you know") { settings in
            settings.keySignatures = KeySignatureSettings()
            settings.keySignatures.qualities = Set(KeyQuality.allCases)
            settings.keySignatures.maxAccidentals = 7
            settings.keySignatures.clef = .grand
        },
    ]

    /// The best known items of each mode that has enough of them.
    static func known(in book: StatsBook, modes included: [String]) -> [String: Set<String>] {
        var known: [String: Set<String>] = [:]
        for practice in modes where included.contains(practice.mode) {
            let keys = practice.statsKeys.filter { SmallSteps.isLearnt(book.entries[$0]) }
                .sorted { (Mastery.score(book.entries[$0]) ?? 0, $1) > (Mastery.score(book.entries[$1]) ?? 0, $0) }
            if keys.count >= least { known[practice.mode] = Set(keys.prefix(most)) }
        }
        return known
    }

    /// A minute each in two modes, or both in one; empty when there isn't enough that's known yet.
    public static func plan(modes included: [String], book: StatsBook, using rng: inout some RandomNumberGenerator) -> [DailyBlock] {
        let known = known(in: book, modes: included)
        let picked = known.keys.sorted().shuffled(using: &rng).prefix(2)
        return DailyPlanner.share(minutes, among: picked.map { DailyBlock(mode: $0, minutes: 0, items: known[$0]) })
    }

    /// How to run one of its blocks; nil for a block of an ordinary session.
    public static func practice(_ block: DailyBlock) -> PathPractice? {
        guard let items = block.items, let practice = modes.first(where: { $0.mode == block.mode }) else { return nil }
        return PathPractice(practice.mode, practice.title) { settings in
            practice.setUp(&settings)
            settings.onlyItems = items
        }
    }
}
