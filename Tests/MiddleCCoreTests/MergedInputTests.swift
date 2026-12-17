import Testing
@testable import MiddleCCore

@Suite("Input merging")
@MainActor
struct MergedInputTests {
    @Test("Events from all sources arrive on the merged stream")
    func mergesAllSources() async {
        let first = FakeInputSource()
        let second = FakeInputSource()
        let merged = mergeNoteStreams([first.events, second.events])

        first.tap(60)
        second.tap(64)
        first.stop()
        second.stop()

        var notes: [UInt8: [NoteEvent.Kind]] = [:]
        for await event in merged { notes[event.midiNote, default: []].append(event.kind) }

        // Ordering across sources isn't guaranteed; ordering within one source is.
        #expect(notes == [60: [.on, .off], 64: [.on, .off]])
    }
}
