import Foundation
import Testing
@testable import MiddleCCore

@Suite("How strong a song was") struct SongTouchTests {
    private let range = TouchRange(soft: 30, strong: 110)!

    /// Eight bars, melody over chords.
    private func passage(_ dynamics: String = "", hands: SongHands = .both) throws -> SongPassage {
        let song = try IncludedSong("x", "", "", .easy, bpm: 80, right: Array(repeating: "E5 F G A", count: 8).joined(separator: " | "),
                                    left: Array(repeating: "C3+G- C3+G-", count: 8).joined(separator: " | "), dynamics: dynamics).song()
        return SongPassage(song.score, hands: hands)
    }

    private func touch(_ passage: SongPassage, _ level: (_ bar: Double, _ isTop: Bool) -> Double) -> SongTouch? {
        var velocities: [Int: [Int: Int]] = [:]
        for (index, moment) in passage.moments.enumerated() {
            for key in moment.keys {
                velocities[index, default: [:]][key] = 30 + Int(80 * level(passage.score.position(ofTick: moment.tick), key > 60))
            }
        }
        return SongTouch(passage, velocities: velocities, range: range)
    }

    @Test func theTopLineAndTheRest() throws {
        let passage = try passage()
        let good = try #require(touch(passage) { bar, isTop in (isTop ? 0.6 : 0.2) + 0.04 * bar })
        #expect(good.comments.allSatisfy(\.isGood) && good.comments.count == 2)
        #expect(good.comments.last?.text == "Strongest in bar 8, softest in bar 1. Is that where you want them?")
        #expect(good.line(top: true, in: passage.score).count == 8 && good.line(top: false, in: passage.score).first?.bar == 0.5)
        let flat = try #require(touch(passage) { _, isTop in isTop ? 0.5 : 0.48 })
        #expect(flat.comments.count == 2 && !flat.comments.contains(where: \.isGood))
        let under = try #require(touch(passage) { _, isTop in isTop ? 0.3 : 0.7 })
        #expect(under.comments.first?.text.hasPrefix("The lower notes were stronger") == true)
        // Keys without touch, and hardly anything played.
        #expect(touch(passage) { _, _ in 0.5 }?.comments.first?.text.contains("may not sense") == true)
        #expect(SongTouch(passage, velocities: [0: [76: 80]], range: range) == nil)
        // One hand has no rest to stand out from.
        #expect(touch(try self.passage(hands: .right)) { bar, _ in bar / 8 }?.comments.count == 1)
    }

    @Test func theSignsOnThePage() throws {
        let passage = try passage("1p 3<5 5f 7>9")
        let heard = try #require(touch(passage) { bar, isTop in
            (isTop ? 0.3 : 0) + (bar < 2 ? 0.1 : bar < 4 ? 0.1 + 0.25 * (bar - 2) : bar < 6 ? 0.6 : 0.6 - 0.2 * (bar - 6))
        })
        #expect(heard.comments.first == .init(text: "All 3 signs on the page could be heard.", isGood: true))
        let level = try #require(touch(passage) { _, isTop in isTop ? 0.7 : 0.3 })
        #expect(level.comments.prefix(2).map(\.text) == ["The wedge in bar 3 means louder: start it softer.", "The f in bar 5 wasn’t stronger than the p before it."])
        let turned = try #require(touch(passage) { bar, isTop in (isTop ? 0.5 : 0.1) + (bar < 4 ? 0.4 : 0) })
        #expect(turned.comments.contains { $0.text.hasPrefix("The f in bar 5") })
    }

    @Test func marksFromText() throws {
        let marks = try passage("1p 2:2<4:3 8:4.5ff").score.dynamics
        #expect(marks == [DynamicMark(tick: 0, .level(.p)), DynamicMark(tick: 60, .louder(until: 168)), DynamicMark(tick: 378, .level(.ff))])
        for bad in ["0p", "9:2p", "3<2", "1q", "x", "<", "1:0p", "1:9p", "10p"] {
            #expect(throws: IncludedSong.NotationError.self, "\(bad)") { try passage(bad) }
        }
        // They stay when a piece is fitted to fewer keys.
        #expect(try passage("1p").score.fitted(to: 48...76).dynamics.count == 1)
    }

    @Test func fromAFile() throws {
        func direction(_ what: String, staff: Int = 1, offset: Int? = nil) -> String {
            "<direction><direction-type>\(what)</direction-type>\(offset.map { "<offset>\($0)</offset>" } ?? "")<staff>\(staff)</staff></direction>"
        }
        func note(_ step: String, staff: Int = 1) -> String {
            "<note><pitch><step>\(step)</step><octave>4</octave></pitch><duration>4</duration><voice>\(staff)</voice><type>half</type><staff>\(staff)</staff></note>"
        }
        let bar = direction("<dynamics><mf/></dynamics>") + direction("<wedge type=\"crescendo\" number=\"1\"/>", offset: 2) + note("C") + note("D")
            + "<backup><duration>8</duration></backup>" + direction("<dynamics><p/></dynamics>", staff: 2) + note("C", staff: 2) + note("C", staff: 2)
        let end = direction("<wedge type=\"stop\" number=\"1\"/>") + direction("<dynamics><f/></dynamics>", staff: 2, offset: 999_999_999_999)
            + direction("<dynamics><sfz/></dynamics>") + direction("<wedge type=\"stop\" number=\"4\"/>") + note("C") + note("D")
        let data = Data("""
            <score-partwise><part id="P1"><measure number="1"><attributes><divisions>2</divisions><staves>2</staves></attributes>\(bar)</measure><measure number="2">\(end)</measure></part></score-partwise>
            """.utf8)
        let song = try Song(data: data, name: "x")
        #expect(song.score.dynamics.contains(DynamicMark(tick: 0, .level(.mf))) && song.score.dynamics.contains(DynamicMark(tick: 12, .louder(until: 48))))
        #expect(!song.score.dynamics.contains(DynamicMark(tick: 0, .level(.p))))
        #expect(song.omissions == ["Dynamics of its own for the left hand aren’t shown."])
        #expect(song.score.dynamics.allSatisfy { $0.tick < 96 })
    }

    @Test func rightKeysAreRememberedInTime() throws {
        let passage = try passage(), grid = BeatGrid(start: .now, bpm: 60)
        var run = KeyRun(moments: passage.keyMoments, beatCount: passage.plan.beatCount, anyOctave: false, grid: grid)
        for key in [76, 48, 50] { run.handle(noteOnAt: grid.start, key: key) }
        run.handle(noteOnAt: grid.time(ofBeat: 1), key: 77)
        #expect(run.found.map(\.key) == [76, 48, 77] && run.found.map(\.moment) == [0, 0, 1])
    }
}
