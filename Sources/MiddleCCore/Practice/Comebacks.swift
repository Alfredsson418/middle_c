/// Missed answers come back: soon, and once more a little later if they were right then. `WeightedSelector` makes weak ones
/// more common over days; this is for the next few minutes, while there's still something to remember.
public struct Comebacks<Item: QuizItem>: Sendable {
    /// How many other questions come in between, each time.
    public static var gaps: [Int] { [3, 8] }
    /// No more than this wait at once, so there's something new among them even if every answer is a miss.
    public static var limit: Int { gaps[0] }

    private struct Entry {
        let item: Item
        /// Which of the gaps it's in.
        var stage = 0
        var wait = Comebacks.gaps[0]
    }

    private var entries: [Entry] = []
    /// The question it brought back last, until something else is asked.
    private var returned: Item?

    public init() {}

    public var waiting: [Item] { entries.map(\.item) }

    /// Whether this question was missed earlier and is back now.
    public func isBack(_ item: Item) -> Bool { returned == item }

    /// How the first try went.
    public mutating func record(_ item: Item, isCorrect: Bool) {
        guard let index = entries.firstIndex(where: { $0.item == item }) else {
            if !isCorrect, entries.count < Self.limit { entries.append(Entry(item: item)) }
            return
        }
        let stage = isCorrect ? entries[index].stage + 1 : 0
        if stage < Self.gaps.count {
            entries[index].stage = stage
            entries[index].wait = Self.gaps[stage]
        } else {
            entries.remove(at: index)
        }
    }

    /// Call once for every new question. Returns the one whose turn it is, or nil to ask something else.
    public mutating func next(after previous: Item?, where isAllowed: (Item) -> Bool) -> Item? {
        entries.removeAll { !isAllowed($0.item) }
        let due = entries.firstIndex { $0.wait == 0 && $0.item != previous }
        for index in entries.indices where entries[index].wait > 0 { entries[index].wait -= 1 }
        returned = due.map { entries[$0].item }
        // If it's skipped it waits its turn again.
        if let due { entries[due].wait = Self.gaps[entries[due].stage] }
        return returned
    }
}
