import Foundation
import Testing
@testable import MiddleCCore

@Suite("Legato and pedal")
struct ConnectionTests {
    private func reading(_ item: ConnectionItem, _ change: (inout ConnectionTake) -> Void) -> ConnectionReading {
        var take = item.example
        change(&take)
        return ConnectionReading(item, take)
    }

    /// Everything that happens in a take, as events in the order they come.
    private func play(_ item: ConnectionItem, _ take: ConnectionTake) -> ConnectionRecorder {
        var recorder = ConnectionRecorder(item)
        let t0 = ContinuousClock.now + .seconds(1)
        var events: [(Double, InputEvent)] = []
        for note in take.notes {
            for (kind, at) in [(NoteEvent.Kind.on, note.on), (.off, note.off!)] {
                events.append((at, .note(NoteEvent(kind: kind, midiNote: UInt8(note.key), velocity: 80, timestamp: t0 + .seconds(at), source: .debug))))
            }
        }
        for pedal in take.pedal {
            for (value, at) in [(UInt8(127), pedal.down), (0, pedal.up!)] {
                events.append((at, .pedal(PedalEvent(value: value, timestamp: t0 + .seconds(at), source: .debug))))
            }
        }
        for (_, event) in events.sorted(by: { $0.0 < $1.0 }) {
            #expect(!recorder.isOver)
            switch event {
            case .note(let note): _ = recorder.handle(note)
            case .pedal(let pedal): recorder.handle(pedal)
            }
        }
        return recorder
    }

    @Test("Each example is right, also when it's played, and at other speeds")
    func examples() {
        for joining in Joining.allCases {
            for line in joining.lines.indices {
                let item = ConnectionItem(joining, line: line)
                let recorder = play(item, item.example)
                #expect(recorder.isOver && recorder.reading.isRight, "\(joining) \(line): \(recorder.reading.text)")
                #expect(recorder.take.notes.count == item.steps.reduce(0) { $0 + $1.count })
                #expect(item.steps.allSatisfy { $0.allSatisfy { SpelledPitch(midi: $0).accidental == .natural } })
                for speed in [0.6, 2.0] {
                    let other = reading(item) { take in
                        for index in take.notes.indices {
                            take.notes[index].on *= speed
                            take.notes[index].off! *= speed
                        }
                        for index in take.pedal.indices {
                            take.pedal[index].down *= speed
                            take.pedal[index].up! *= speed
                        }
                    }
                    #expect(other.isRight, "\(joining) \(line) at \(speed): \(other.text)")
                }
            }
        }
    }

    @Test("No way of joining passes for another")
    func others() {
        let legato = ConnectionItem(.legato, line: 2), short = ConnectionItem(.staccato), slurs = ConnectionItem(.slurs, line: 2)
        #expect(!ConnectionReading(slurs, legato.example).isRight)
        #expect(!ConnectionReading(legato, slurs.example).isRight)
        #expect(!ConnectionReading(ConnectionItem(.legato), short.example).isRight)
        #expect(!ConnectionReading(short, ConnectionItem(.legato).example).isRight)
    }

    @Test("It says what happened, and at which note")
    func words() {
        let legato = ConnectionItem(.legato)
        #expect(reading(legato) { $0.notes[1].off = 1.0 }.text.hasPrefix("There was a gap before the third note."))
        #expect(reading(legato) { $0.notes[1].off = 1.9 }.text.hasPrefix("The second note rang on into the third."))
        #expect(reading(ConnectionItem(.staccato)) { $0.notes[2].off = 1.75 }.text.hasPrefix("The third note was held too long"))
        #expect(reading(ConnectionItem(.slurs)) { $0.notes[1].off = 1.2 }.text.hasPrefix("The second and third notes ran together."))
    }

    @Test("Where another key came first, the time lost doesn't count")
    func slips() {
        let item = ConnectionItem(.legato)
        var take = item.example
        take.notes[1].off = 1.0
        #expect(!ConnectionReading(item, take).isRight)
        #expect(ConnectionReading(item, take, except: [2]).isRight)
    }

    @Test("The pedal: not used, left down, late, early, and catching nothing or too much")
    func pedal() {
        // Chords start at 0, 1.2, 2.4 and 3.6.
        let item = ConnectionItem(.changes)
        #expect(reading(item) { $0.pedal = [] }.text.hasPrefix("The pedal wasn’t used."))
        #expect(reading(item) { $0.pedal = [.init(down: 0.1, up: 5)] }.text.contains("first and second harmonies ran together"))
        #expect(reading(item) { $0.pedal[0].up = 1.7; $0.pedal[1].down = 1.8 }.text.contains("came up late"))
        #expect(reading(item) { $0.pedal[0].up = 1.0; for i in 0..<3 { $0.notes[i].off = 0.9 } }.text.hasPrefix("The sound stopped before the second chord."))
        #expect(reading(item) { $0.pedal[1].down = 2.38 }.text.hasPrefix("The second chord wasn’t caught."))
        // E and G held on past the moment the pedal catches F and A.
        #expect(reading(item) { $0.notes[1].off = 1.6 }.text.contains("old keys were still held"))
        // Held by the fingers right up to the change, the pedal may come up early.
        #expect(reading(item) { $0.pedal[0].up = 0.9; for i in 0..<3 { $0.notes[i].off = 1.21 } }.isRight)
        let ring = ConnectionItem(.ring)
        #expect(reading(ring) { $0.pedal[0].up = 1.0 }.text.hasPrefix("The pedal came up too soon."))
        #expect(reading(ring) { $0.pedal[0].down = 0.5 }.text.hasPrefix("The first note wasn’t caught."))
    }

    @Test("A line may be played in any octave, wrong keys aren't recorded, and a pedal down from before counts")
    func recording() {
        let t0 = ContinuousClock.now
        func on(_ key: UInt8, _ ms: Int) -> NoteEvent { NoteEvent(kind: .on, midiNote: key, velocity: 80, timestamp: t0 + .milliseconds(ms), source: .debug) }
        var line = ConnectionRecorder(ConnectionItem(.legato))
        let outcomes = [line.handle(on(48, 0)), line.handle(on(51, 300)), line.handle(on(50, 400))]
        #expect(outcomes == [.right, .wrong, .right] && line.take.notes.map(\.key) == [48, 50] && line.judge.missedAt == [1])
        var ring = ConnectionRecorder(ConnectionItem(.ring), pedalDownAt: t0)
        _ = ring.handle(on(60, 500))
        #expect(ring.take.pedal == [.init(down: -0.5, up: nil)] && !ring.isOver)
    }

    @Test("Settings keep what they know")
    func settings() throws {
        var settings = PracticeSettings()
        settings.connection.joinings = [.legato, .changes]
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: JSONEncoder().encode(settings)) == settings)
        let odd = try JSONDecoder().decode(ConnectionSettings.self, from: Data(#"{"joinings": ["wild", "ring"]}"#.utf8))
        #expect(odd.joinings == [.ring] && odd.candidates().map(\.statsKey) == ["connection:ring"])
        #expect(try JSONDecoder().decode(ConnectionSettings.self, from: Data("{}".utf8)) == ConnectionSettings())
    }
}
