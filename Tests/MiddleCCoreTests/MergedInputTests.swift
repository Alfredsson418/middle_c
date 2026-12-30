import Testing
@testable import MiddleCCore

@Suite("Input merging")
@MainActor
struct MergedInputTests {
    @Test("Events from all sources arrive on the merged stream")
    func mergesAllSources() async {
        let first = FakeInputSource()
        let second = FakeInputSource()
        let merged = mergeInputStreams([first.events, second.events])

        first.tap(60)
        second.tap(64)
        first.stop()
        second.stop()

        var notes: [UInt8: [NoteEvent.Kind]] = [:]
        for await event in merged.compactMap(\.note) { notes[event.midiNote, default: []].append(event.kind) }

        // Ordering across sources isn't guaranteed; ordering within one source is.
        #expect(notes == [60: [.on, .off], 64: [.on, .off]])
    }

    @Test("The pedal keeps its place between the notes")
    func pedalInOrder() async {
        let fake = FakeInputSource()
        fake.tap(60)
        fake.pedal(127)
        fake.tap(64)
        fake.pedal(0)
        fake.stop()
        var seen: [String] = []
        for await event in mergeInputStreams([fake.events]) {
            switch event {
            case .note(let note): seen.append("\(note.midiNote) \(note.kind)")
            case .pedal(let pedal): seen.append("pedal \(pedal.value)")
            }
        }
        #expect(seen == ["60 on", "60 off", "pedal 127", "64 on", "64 off", "pedal 0"])
    }
}

@Suite("Sustain pedal")
struct PedalStateTests {
    private func event(_ value: UInt8, _ endpoint: UInt32 = 1) -> PedalEvent { PedalEvent(value: value, source: .midi(endpoint: endpoint)) }

    @Test("Down from 64, as the MIDI standard says")
    func threshold() {
        #expect(!event(63).isDown && event(64).isDown)
    }

    @Test("Of two keyboards, the pedal furthest down counts")
    func deepest() {
        var state = PedalState()
        var changes = [state.update(event(127, 1)), state.update(event(80, 2))]
        #expect(changes == [true, false])
        changes = [state.update(event(0, 1))]
        #expect(changes == [true] && state.value == 80 && state.isDown)
        changes = [state.update(event(0, 2)), state.update(event(0, 2))]
        #expect(changes == [true, false] && state.value == 0)
    }

    @Test("Its messages are read back as they're sent, and other controllers aren't taken for it", arguments: [0, 40, 127] as [UInt8])
    func messages(value: UInt8) {
        let modulation: UInt32 = 0x20B0_0140
        let words = [UMPEncoder.noteOn(note: 60, velocity: 80, channel: 0), modulation, UMPEncoder.sustain(value, channel: 3)]
        #expect(UMPParser.messages(in: words) == [.note(.init(kind: .on, channel: 0, note: 60, velocity: 80)), .sustain(value)])
    }

    @Test("What we sent is dropped once when it comes back")
    func loopback() {
        let t0 = ContinuousClock.now
        func back(_ value: UInt8, after ms: Int, _ source: NoteSource = .midi(endpoint: 1)) -> PedalEvent {
            PedalEvent(value: value, timestamp: t0 + .milliseconds(ms), source: source)
        }
        var loop = LoopbackGuard()
        loop.recordSent(pedal: 127, at: t0)
        let dropped = [back(100, after: 5), back(127, after: 5, .debug), back(127, after: 6), back(127, after: 7)].map { loop.shouldSuppress($0) }
        #expect(dropped == [false, false, true, false])
        loop.recordSent(pedal: 0, at: t0)
        let late = loop.shouldSuppress(back(0, after: 500))
        #expect(!late)
    }

    @Test("Sounds where its keyboard's notes do")
    func echo() {
        var settings = PracticeSettings()
        settings.soundOutput = .builtInPiano
        settings.echoMIDIInput = false
        #expect(!PlaybackPolicy.shouldEcho(from: .midi(endpoint: 1), settings: settings))
        settings.echoMIDIInput = true
        #expect(PlaybackPolicy.shouldEcho(from: .midi(endpoint: 1), settings: settings))
        settings.soundOutput = .off
        #expect(!PlaybackPolicy.shouldEcho(from: .midi(endpoint: 1), settings: settings))
    }
}
