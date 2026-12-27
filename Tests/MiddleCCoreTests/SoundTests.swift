import Foundation
import Testing
@testable import MiddleCCore

private func event(_ kind: NoteEvent.Kind, _ note: UInt8, _ source: NoteSource, at time: ContinuousClock.Instant = .now) -> NoteEvent {
    NoteEvent(kind: kind, midiNote: note, velocity: kind == .on ? 100 : 0, timestamp: time, source: source)
}

private func attempt(correct: Bool) -> QuizSession.Attempt {
    var quiz = QuizSession()
    let t0 = ContinuousClock.now
    quiz.present(PracticeItem(pitch: .middleC, clef: .treble), at: t0)
    return quiz.handle(event(.on, correct ? 60 : 62, .debug, at: t0 + .seconds(1)), acceptAnyOctave: false)!
}

@Suite("Playback policy")
struct PlaybackPolicyTests {
    @Test("Defaults: computer input echoes, MIDI doesn't (the piano already sounds)")
    func echoDefaults() {
        let settings = PracticeSettings()
        #expect(PlaybackPolicy.shouldEcho(event(.on, 60, .musicalTyping), settings: settings))
        #expect(PlaybackPolicy.shouldEcho(event(.on, 60, .onScreen), settings: settings))
        #expect(!PlaybackPolicy.shouldEcho(event(.on, 60, .midi(endpoint: 1)), settings: settings))
    }

    @Test("MIDI echo can be turned on; sound off silences everything")
    func echoSettings() {
        var settings = PracticeSettings()
        settings.echoMIDIInput = true
        #expect(PlaybackPolicy.shouldEcho(event(.on, 60, .midi(endpoint: 1)), settings: settings))
        settings.soundOutput = .off
        #expect(!PlaybackPolicy.shouldEcho(event(.on, 60, .musicalTyping), settings: settings))
        #expect(!PlaybackPolicy.shouldPlayTarget(after: attempt(correct: false), settings: settings))
    }

    @Test("MIDI echo hint: only for a silent MIDI note-on, and only until it's been seen")
    func midiEchoHint() {
        let midi = event(.on, 60, .midi(endpoint: 1))
        var settings = PracticeSettings()
        #expect(PlaybackPolicy.shouldHintMIDIEcho(midi, settings: settings))
        #expect(!PlaybackPolicy.shouldHintMIDIEcho(event(.off, 60, .midi(endpoint: 1)), settings: settings))
        #expect(!PlaybackPolicy.shouldHintMIDIEcho(event(.on, 60, .musicalTyping), settings: settings))
        settings.midiEchoHintSeen = true
        #expect(!PlaybackPolicy.shouldHintMIDIEcho(midi, settings: settings))
        settings.midiEchoHintSeen = false
        settings.echoMIDIInput = true
        #expect(!PlaybackPolicy.shouldHintMIDIEcho(midi, settings: settings))
    }

    @Test("MIDI echo hint: only when the app makes the sound itself", arguments: SoundOutputKind.allCases)
    func midiEchoHintOutput(output: SoundOutputKind) {
        var settings = PracticeSettings()
        settings.soundOutput = output
        let expected = output == .builtInPiano || output == .audioUnit
        #expect(PlaybackPolicy.shouldHintMIDIEcho(event(.on, 60, .midi(endpoint: 1)), settings: settings) == expected)
    }

    @Test("Correct note: always / after mistakes (default) / never")
    func target() {
        var settings = PracticeSettings()
        #expect(PlaybackPolicy.shouldPlayTarget(after: attempt(correct: false), settings: settings))
        #expect(!PlaybackPolicy.shouldPlayTarget(after: attempt(correct: true), settings: settings))
        settings.targetPlayback = .always
        #expect(PlaybackPolicy.shouldPlayTarget(after: attempt(correct: true), settings: settings))
        settings.targetPlayback = .never
        #expect(!PlaybackPolicy.shouldPlayTarget(after: attempt(correct: false), settings: settings))
    }
}

@Suite("UMP encoding")
struct UMPEncoderTests {
    @Test("Round-trips through the parser", arguments: [0, 9, 15] as [UInt8])
    func roundTrip(channel: UInt8) {
        let on = UMPParser.noteMessage(from: UMPEncoder.noteOn(note: 61, velocity: 90, channel: channel))
        #expect(on == .init(kind: .on, channel: channel, note: 61, velocity: 90))
        let off = UMPParser.noteMessage(from: UMPEncoder.noteOff(note: 61, channel: channel))
        #expect(off?.kind == .off)
        #expect(off?.channel == channel)
    }

    @Test("Velocity 0 note-on is bumped to 1, so it isn't read as a note-off")
    func zeroVelocity() {
        #expect(UMPParser.noteMessage(from: UMPEncoder.noteOn(note: 60, velocity: 0, channel: 0))?.kind == .on)
    }

    @Test("All Notes Off is CC 123")
    func allNotesOff() {
        #expect(UMPEncoder.allNotesOff(channel: 2) == 0x20B2_7B00)
    }
}

@Suite("Loopback guard")
struct LoopbackGuardTests {
    let t0 = ContinuousClock.now

    @Test("A sent note coming back over MIDI within the window is dropped, once")
    func dropsEchoOnce() {
        var guard_ = LoopbackGuard()
        guard_.recordSent(.on, note: 60, at: t0)
        let r1 = guard_.shouldSuppress(event(.on, 60, .midi(endpoint: 7), at: t0 + .milliseconds(5)))
        #expect(r1)
        let r2 = guard_.shouldSuppress(event(.on, 60, .midi(endpoint: 7), at: t0 + .milliseconds(10)))
        #expect(!r2)
    }

    @Test("Late, different, or non-MIDI events get through")
    func passes() {
        var guard_ = LoopbackGuard()
        guard_.recordSent(.on, note: 60, at: t0)
        let r3 = guard_.shouldSuppress(event(.on, 60, .musicalTyping, at: t0 + .milliseconds(5)))
        #expect(!r3)
        let r4 = guard_.shouldSuppress(event(.on, 62, .midi(endpoint: 7), at: t0 + .milliseconds(5)))
        #expect(!r4)
        let r5 = guard_.shouldSuppress(event(.off, 60, .midi(endpoint: 7), at: t0 + .milliseconds(5)))
        #expect(!r5)
        let r6 = guard_.shouldSuppress(event(.on, 60, .midi(endpoint: 7), at: t0 + .milliseconds(500)))
        #expect(!r6)
    }

    @Test("Events from before the note was sent are not ours")
    func earlier() {
        var guard_ = LoopbackGuard()
        guard_.recordSent(.on, note: 60, at: t0)
        let r7 = guard_.shouldSuppress(event(.on, 60, .midi(endpoint: 7), at: t0 - .milliseconds(1)))
        #expect(!r7)
    }
}

@Suite("Sound settings")
struct SoundSettingsTests {
    @Test("Audio Unit key uses four-character codes")
    func audioUnitKey() {
        let vital = AudioUnitID(type: 0x6175_6D75, subtype: 0x5669_7461, manufacturer: 0x5479_7465, name: "Vital")
        #expect(vital.key == "aumu-Vita-Tyte")
    }

    @Test("Defaults: built-in piano, correct note after mistakes, no MIDI echo")
    func defaults() {
        let settings = PracticeSettings()
        #expect(settings.soundOutput == .builtInPiano)
        #expect(settings.targetPlayback == .afterMistakes)
        #expect(!settings.echoMIDIInput)
        #expect(settings.midiOutputTarget == .virtualPort)
    }

    @Test("Round-trips MIDI targets; out-of-range channel and volume are clamped")
    func decoding() throws {
        var settings = PracticeSettings()
        settings.midiOutputTarget = .destination(uniqueID: -12345, name: "Logic Pro Virtual In")
        settings.soundOutput = .midiOutput
        settings.midiEchoHintSeen = true
        let data = try JSONEncoder().encode(settings)
        #expect(try JSONDecoder().decode(PracticeSettings.self, from: data) == settings)

        let json = #"{"midiChannel": 40, "volume": 3}"#
        let clamped = try JSONDecoder().decode(PracticeSettings.self, from: Data(json.utf8))
        #expect(clamped.midiChannel == 16)
        #expect(clamped.volume == 1)
        #expect(!clamped.midiEchoHintSeen)
    }
}
