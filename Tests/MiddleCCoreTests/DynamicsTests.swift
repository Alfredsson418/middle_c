import Foundation
import Testing
@testable import MiddleCCore

@Suite("Loud and soft")
struct DynamicsTests {
    private let range = TouchRange(soft: 30, strong: 110)!

    private func reading(_ shaping: Shaping, _ velocities: [Int], line: Int = 0) -> ShapeReading {
        ShapeReading(DynamicsItem(shaping, line: line), velocities: velocities, range: range)
    }

    private func velocities(_ item: DynamicsItem) -> [Int] { item.targets.map { 30 + Int($0 * 80) } }

    @Test("What each line aims at is heard as its shape, also when the fingers wobble a little")
    func targets() {
        var rng = SeededRandomNumberGenerator(seed: 12)
        for shaping in Shaping.allCases {
            for line in shaping.lines.indices {
                let item = DynamicsItem(shaping, line: line)
                #expect((5...9).contains(item.pitches.count) && item.targets.count == item.pitches.count)
                #expect(ShapeReading(item, velocities: velocities(item), range: range).hasShape, "\(shaping) \(line)")
                for _ in 0..<50 {
                    let wobbly = velocities(item).map { $0 + Int.random(in: -5...5, using: &rng) }
                    #expect(ShapeReading(item, velocities: wobbly, range: range).hasShape, "\(shaping) \(wobbly)")
                }
            }
        }
    }

    @Test("Every note alike has no shape, and none of the shapes passes for another")
    func others() {
        for shaping in Shaping.allCases {
            let item = DynamicsItem(shaping), count = item.pitches.count
            #expect(!ShapeReading(item, velocities: Array(repeating: 70, count: count), range: range).hasShape, "\(shaping)")
        }
        #expect(!reading(.louder, [100, 85, 70, 50, 35]).hasShape)
        #expect(!reading(.softer, [35, 50, 70, 85, 100]).hasShape)
        #expect(!reading(.soft, [100, 100, 100, 100, 100]).hasShape)
        #expect(!reading(.loud, [35, 40, 35, 40, 35]).hasShape)
        #expect(!reading(.swell, [100, 85, 70, 50, 35, 50, 70, 85, 100]).hasShape)
        #expect(!reading(.echo, [40, 40, 40, 100, 100, 100]).hasShape)
    }

    @Test("It says what happened, and which note it was")
    func words() {
        #expect(reading(.louder, [35, 80, 50, 90, 105]).text == "On its way. The third note was softer than the one before.")
        #expect(reading(.softer, [105, 90, 50, 80, 35]).text == "On its way. The fourth note was louder than the one before.")
        #expect(reading(.louder, [60, 62, 66, 70, 78]).text.hasPrefix("It got a little louder."))
        #expect(reading(.soft, [35, 36, 100, 35, 34]).text == "The third note was louder than the others.")
        #expect(reading(.accents, [90, 40, 40, 45, 50, 40]).text == "Nearly. The accent on the fourth note got lost.")
        #expect(reading(.louder, [64, 64, 64, 64, 64]).text.contains("may not sense"))
        #expect(reading(.louder, [35, 50, 70, 85, 100]).text == "Louder all the way")
    }

    @Test("Soft and strong come from the player's own hands")
    func touch() throws {
        #expect(TouchRange(soft: [40, 22, 30, 35, 28], strong: [90, 127, 101, 99, 95]) == TouchRange(soft: 30, strong: 99))
        #expect(TouchRange(soft: [64, 64], strong: [64, 64]) == nil && TouchRange(soft: [], strong: [90]) == nil)
        #expect(range.level(10) == 0 && range.level(70) == 0.5 && range.level(127) == 1)
        var settings = DynamicsSettings()
        settings.touch = range
        settings.shapings = [.soft]
        #expect(try JSONDecoder().decode(DynamicsSettings.self, from: JSONEncoder().encode(settings)) == settings)
        let odd = try JSONDecoder().decode(DynamicsSettings.self, from: Data(#"{"touch": {"soft": 90, "strong": 20}, "shapings": ["wild"]}"#.utf8))
        #expect(odd == DynamicsSettings())
    }

    @Test("Only being right counts for how well it's known, and the lines vary")
    func stats() {
        var book = StatsBook()
        let item = DynamicsItem(.louder)
        for _ in 0..<9 { book.record(item, isCorrect: true, responseTime: .seconds(4), at: .now) }
        #expect(book[item]?.averageResponseTime == nil)
        #expect(Mastery.score(book[item], measure: Mastery.Measure(mode: DynamicsItem.mode))! > 0.9)
        var rng = SeededRandomNumberGenerator(seed: 2)
        var seen: Set<DynamicsItem> = [], previous: DynamicsItem?
        for _ in 0..<300 {
            let next = DynamicsSettings().next(stats: StatsBook(), excluding: previous, using: &rng)!
            #expect(next.shaping != previous?.shaping)
            seen.insert(next)
            previous = next
        }
        #expect(seen.count == Shaping.allCases.reduce(0) { $0 + $1.lines.count })
    }
}
