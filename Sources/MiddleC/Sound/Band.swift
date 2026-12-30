import AVFoundation
import MiddleCCore
import Observation

/// Drums, bass and chords to improvise over, on the Mac's General MIDI sounds.
///
/// The whole form is rendered to a buffer first and then looped, so it keeps perfect time whatever the app is doing. It has
/// its own audio engine, like the metronome: it works whatever instrument or output the player uses.
@MainActor
@Observable
final class Band {
    private(set) var isRunning = false
    private(set) var problem: String?
    /// What's sounding now. It lags behind what was asked for while a change is being rendered.
    private(set) var tune: BandTune?
    /// The bar being heard; nil during the count-in and while stopped.
    private(set) var bar: Int?
    /// When each beat is heard, from the form's first. Kept in step with the audio device, whose clock isn't quite the Mac's.
    @ObservationIgnored private(set) var grid: BeatGrid?
    /// Another number for every start, tune and tempo: beats then count from 0 again.
    @ObservationIgnored private(set) var take = 0

    /// The chord being heard.
    var chord: SpelledChord? {
        if tune?.followsPlayer == true { return playersChord?.spelled }
        return bar.flatMap { bar in tune.map { $0.chords[bar] } }
    }
    /// What the bass follows, when it follows the player.
    private(set) var playersChord: Chord?

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private let player = AVAudioPlayerNode()
    /// On the same clock as the other, for phrases that are decided as it goes.
    @ObservationIgnored private let lead = AVAudioPlayerNode()
    /// Played live, for chords nobody knows beforehand. The rest is rendered.
    @ObservationIgnored private(set) var bass: AVAudioUnitSampler?
    @ObservationIgnored private var bassFollower: BassFollower?
    @ObservationIgnored private var bassTask: Task<Void, Never>?
    @ObservationIgnored private var preparation: Task<Void, Never>?
    @ObservationIgnored private var follower: Task<Void, Never>?
    @ObservationIgnored private var configObserver: NSObjectProtocol?
    /// The tempo being heard; 0 while stopped.
    private(set) var bpm = 0
    /// Where the form's first beat is, in the player's frames.
    @ObservationIgnored private var origin: AVAudioFramePosition = 0
    @ObservationIgnored private var formFrames: AVAudioFramePosition = 1
    /// The same tune at tempos it may go over to.
    @ObservationIgnored private var ready: [Int: AVAudioPCMBuffer] = [:]
    @ObservationIgnored private var getsReady: Task<Void, Never>?
    /// What's heard until the form comes round to the new tempo.
    @ObservationIgnored private var before: (origin: AVAudioFramePosition, frames: AVAudioFramePosition)?
    @ObservationIgnored private var nextBPM = 0

    /// Time to get going before the first beat.
    private static let leadIn: Duration = .milliseconds(150)

    init() {
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: Self.format)
        engine.attach(lead)
        engine.connect(lead, to: engine.mainMixerNode, format: Self.format)
        // The output device changed: the engine has stopped, so start over.
        configObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.isRunning, let tune = self.tune else { return }
                let bpm = self.bpm
                self.stop()
                self.start(tune, bpm: bpm)
            }
        }
    }

    var volume = 0.6 {
        didSet {
            player.volume = Float(volume)
            lead.volume = Float(volume)
            bass?.volume = Float(volume) * BandRenderer.level(.bass, .pop)
        }
    }

    /// Counts in, then plays until stopped.
    func start(_ tune: BandTune, bpm: Int) {
        guard !isRunning else { return }
        isRunning = true
        problem = nil
        prepare(tune, bpm: bpm, countsIn: true)
    }

    /// Goes over to another tune or tempo, from its first bar. The old one plays until the new one is ready.
    func change(to tune: BandTune, bpm: Int) {
        guard isRunning, wanted.map({ $0 != (tune, bpm) }) ?? true else { return }
        prepare(tune, bpm: bpm, countsIn: false, after: .milliseconds(250))
    }

    func stop() {
        preparation?.cancel()
        getsReady?.cancel()
        follower?.cancel()
        endBass()
        playersChord = nil
        player.stop()
        lead.stop()
        engine.stop()
        isRunning = false
        ready = [:]
        before = nil
        bpm = 0
        tune = nil
        bar = nil
        grid = nil
    }

    /// Plays something on a beat, counted from the start without going round. False if that's too soon.
    func play(_ phrase: AVAudioPCMBuffer, atBeat beat: Int) -> Bool {
        guard isRunning, let grid else { return false }
        let heard = grid.time(ofBeat: Double(beat)), latency = Duration.seconds(engine.outputNode.presentationLatency)
        guard ContinuousClock.now + latency + .milliseconds(40) < heard else { return false }
        let frame = origin + AVAudioFramePosition((Double(beat) * Self.format.sampleRate * 60 / grid.bpm).rounded())
        lead.scheduleBuffer(phrase, at: AVAudioTime(sampleTime: frame, atRate: Self.format.sampleRate), options: [], completionHandler: nil)
        return true
    }

    /// Renders the tune at other tempos while it plays, for `goOver(to:)`.
    func getReady(_ tempos: [Int]) {
        guard isRunning, let tune else { return }
        ready = ready.filter { tempos.contains($0.key) }
        let missing = tempos.filter { ready[$0] == nil }, take = take
        getsReady?.cancel()
        getsReady = Task { [weak self] in
            for bpm in missing {
                guard let form = try? await BandRenderer.render(tune.notes, beats: tune.beats, bpm: bpm, style: tune.style, variation: tune.variation, parts: tune.parts), !Task.isCancelled,
                      let self, self.take == take else { return }
                self.ready[bpm] = form
            }
        }
    }

    /// Goes over to a tempo that's ready once the form has been played `rounds` times, without a gap. False if it isn't ready,
    /// or too late for that. `grid` and `take` are the new round's at once; `bar` and `bpm` follow when it's heard.
    func goOver(to tempo: Int, afterRounds rounds: Int) -> Bool {
        guard isRunning, before == nil, let form = ready[tempo], let grid, let node = player.lastRenderTime, node.isSampleTimeValid,
              let time = player.playerTime(forNodeTime: node) else { return false }
        let position = AVAudioFramePosition(Double(time.sampleTime) / time.sampleRate * Self.format.sampleRate)
        let next = origin + AVAudioFramePosition(rounds) * formFrames
        // The player only takes it at the end of the round it's in.
        guard (AVAudioFramePosition(Self.format.sampleRate * 0.06)...formFrames).contains(next - position) else { return false }
        player.scheduleBuffer(form, at: nil, options: [.interruptsAtLoop, .loops], completionHandler: nil)
        self.grid = BeatGrid(start: grid.start + .seconds(Double(next - origin) / Self.format.sampleRate), bpm: Double(tempo))
        before = (origin, formFrames)
        origin = next
        formFrames = AVAudioFramePosition(form.frameLength)
        ready = [:]
        take += 1
        nextBPM = tempo
        return true
    }

    // MARK: Private

    /// What was last asked for, so asking again doesn't begin again.
    @ObservationIgnored private var wanted: (tune: BandTune, bpm: Int)?

    /// `delay` lets a slider being dragged settle.
    private func prepare(_ tune: BandTune, bpm: Int, countsIn: Bool, after delay: Duration = .zero) {
        wanted = (tune, bpm)
        preparation?.cancel()
        preparation = Task { [weak self] in
            do {
                try await Task.sleep(for: delay)
                let countIn = countsIn ? try await BandRenderer.render(tune.countIn, beats: tune.beatsPerBar, bpm: bpm, style: tune.style, parts: [.drums]) : nil
                let form = try await BandRenderer.render(tune.notes, beats: tune.beats, bpm: bpm, style: tune.style, variation: tune.variation, parts: tune.parts)
                let bass = tune.followsPlayer ? try await BandRenderer.bass(style: tune.style, variation: tune.variation) : nil
                try Task.checkCancellation()
                try self?.play(form, after: countIn, bass: bass, tune: tune, bpm: bpm)
            } catch is CancellationError {
            } catch {
                self?.stop()
                self?.problem = "Couldn’t start the band: \(error.localizedDescription)"
            }
        }
    }

    private func play(_ form: AVAudioPCMBuffer, after countIn: AVAudioPCMBuffer?, bass newBass: AVAudioUnitSampler?, tune: BandTune, bpm: Int) throws {
        follower?.cancel()
        getsReady?.cancel()
        ready = [:]
        before = nil
        endBass()
        if let newBass {
            if let bass { engine.detach(bass) }
            engine.attach(newBass)
            engine.connect(newBass, to: engine.mainMixerNode, format: Self.format)
            bass = newBass
        }
        player.stop()
        lead.stop()
        if !engine.isRunning {
            engine.prepare()
            try engine.start()
        }
        player.volume = Float(volume)
        lead.volume = Float(volume)
        bass?.volume = Float(volume) * BandRenderer.level(.bass, .pop)
        if let countIn { player.scheduleBuffer(countIn, completionHandler: nil) }
        player.scheduleBuffer(form, at: nil, options: .loops, completionHandler: nil)
        let start = ContinuousClock.now + Self.leadIn, time = AVAudioTime(hostTime: HostClock.hostTime(start))
        player.play(at: time)
        lead.play(at: time)
        origin = AVAudioFramePosition(countIn?.frameLength ?? 0)
        formFrames = AVAudioFramePosition(form.frameLength)
        take += 1
        grid = BeatGrid(start: start + .seconds(Double(origin) / Self.format.sampleRate + engine.outputNode.presentationLatency),
                        bpm: Double(bpm))
        self.tune = tune
        self.bpm = bpm
        bar = nil
        if tune.followsPlayer {
            bassFollower = BassFollower(tune, chord: playersChord)
            bassTask = Task(priority: .high) { [weak self] in
                while !Task.isCancelled {
                    self?.playBass()
                    try? await Task.sleep(for: .milliseconds(12))
                }
            }
        }
        follower = Task { [weak self] in
            while !Task.isCancelled {
                self?.follow()
                try? await Task.sleep(for: .milliseconds(30))
            }
        }
    }

    // MARK: Following the player

    /// The player has gone to another chord.
    func follow(_ chord: Chord) {
        guard tune?.followsPlayer == true, chord != playersChord else { return }
        playersChord = chord
        guard let beat = beatPlayedNow else { return }
        send(bassFollower?.change(to: chord, at: beat) ?? [])
    }

    /// Sent this far ahead, in seconds: enough for a busy moment, little enough to stay undecided.
    private static let bassLead = 0.07

    /// What goes to the output now; it's heard a moment later.
    private var beatPlayedNow: Double? {
        grid.map { $0.beat(at: .now + .seconds(engine.outputNode.presentationLatency)) }
    }

    private func playBass() {
        guard let grid, let beat = beatPlayedNow else { return }
        send(bassFollower?.advance(to: beat, horizon: beat + Self.bassLead * grid.bpm / 60) ?? [])
    }

    private func send(_ events: [BassFollower.Event]) {
        guard !events.isEmpty, let grid, let bass, let schedule = bass.auAudioUnit.scheduleMIDIEventBlock,
              let last = bass.lastRenderTime, last.isSampleTimeValid, last.isHostTimeValid else { return }
        let latency = Duration.seconds(engine.outputNode.presentationLatency), rendered = HostClock.instant(hostTime: last.hostTime)
        for event in events {
            let ahead = rendered.duration(to: grid.time(ofBeat: event.beat) - latency).seconds
            let frame = last.sampleTime + AVAudioFramePosition((ahead * last.sampleRate).rounded())
            // Nothing can be put into what has been rendered already.
            let isDue = grid.time(ofBeat: event.beat) - latency < ContinuousClock.now + .milliseconds(12)
            let bytes: [UInt8] = [event.velocity > 0 ? 0x90 : 0x80, UInt8(clamping: event.note), UInt8(clamping: event.velocity)]
            schedule(isDue ? AUEventSampleTimeImmediate : frame, 0, 3, bytes)
        }
    }

    private func endBass() {
        bassTask?.cancel()
        bassTask = nil
        bassFollower = nil
        bass?.sendController(123, withValue: 0, onChannel: 0) // all notes off
    }

    /// Finds the bar from the player's own clock. Set only when it changes, so views aren't redrawn for nothing.
    private func follow() {
        guard let tune, let node = player.lastRenderTime, node.isSampleTimeValid,
              let time = player.playerTime(forNodeTime: node) else { return }
        let latency = engine.outputNode.presentationLatency
        grid?.start = HostClock.instant(hostTime: node.hostTime) + .seconds(Double(origin) / Self.format.sampleRate
                                                                            - Double(time.sampleTime) / time.sampleRate + latency)
        let heard = Double(time.sampleTime) / time.sampleRate - latency
        let position = heard * Self.format.sampleRate
        if before != nil, position >= Double(origin) {
            before = nil
            bpm = nextBPM
        }
        let frame = position - Double(before?.origin ?? origin)
        let now = frame < 0 ? nil : tune.bar(atBeat: frame / Double(before?.frames ?? formFrames) * Double(tune.beats))
        if now != bar { bar = now }
    }

    private static var format: AVAudioFormat { BandRenderer.format }
}

/// One rendering at a time: CoreAudio stops the app if two samplers load a sound bank at once.
@globalActor actor RenderQueue {
    static let shared = RenderQueue()
}

/// Plays the band into a buffer, faster than it sounds. Nothing here touches the main actor.
enum BandRenderer {
    static var format: AVAudioFormat { AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)! }

    /// General MIDI programs, counted from 0, one for each `BandVariation.sound`. For drums, the kit. Nothing that sounds like voices.
    private static func program(_ part: BandPart, _ style: BandStyle, _ variation: BandVariation) -> UInt8 {
        let programs: [UInt8] = switch (part, style) {
        case (.drums, .swing), (.drums, .waltz): [40] // brushes
        case (.drums, _): [0]
        case (.bass, .pop): [38, 39, 33] // synth basses, finger bass
        case (.bass, .blues): [33]
        case (.bass, .lofi): [32, 33, 35] // acoustic, finger, fretless
        case (.bass, _): [32]
        case (.chords, .pop): [1, 5, 27] // bright piano, electric piano 2, clean guitar
        case (.chords, .blues): [27, 4, 17] // clean guitar, electric piano, percussive organ
        case (.chords, .swing): [26, 0, 4] // jazz guitar, piano, electric piano
        case (.chords, .lofi): [4, 26, 5] // electric piano, jazz guitar, electric piano 2
        case (.chords, .waltz): [24, 0, 46] // nylon guitar, piano, harp
        case (.chords, .bossa): [24, 4, 26] // nylon guitar, electric piano, jazz guitar
        case (.pad, .pop): [90, 50, 48] // polysynth, synth strings, strings
        case (.pad, .blues): [16, 16, 61] // organ, brass section
        case (.pad, .swing): [16, 48, 16] // organ, strings
        case (.pad, .lofi): [49, 16, 48] // slow strings, organ, strings
        case (.pad, .waltz): [21, 48, 71] // accordion, strings, clarinet
        case (.pad, .bossa): [48, 73, 16] // strings, flute, organ
        case (.lead, _): [11] // vibraphone
        }
        return programs[variation.sound % programs.count]
    }

    static func level(_ part: BandPart, _ style: BandStyle) -> Float {
        switch (part, style) {
        case (.drums, _): 0.7
        case (.bass, _): 0.9
        // These two have drums that take more room.
        case (.chords, .pop): 1
        case (.chords, .lofi): 0.8
        case (.chords, _): 0.6
        case (.pad, .pop): 0.8
        case (.pad, _): 0.35
        case (.lead, _): 1
        }
    }

    /// Where it stands, from -100 (left) to 100. What's low or leads is in the middle.
    private static func pan(_ part: BandPart) -> Float {
        switch part {
        case .drums, .bass, .lead: 0
        case .chords: -30
        case .pad: 35
        }
    }

    /// For the bass that's played live.
    @RenderQueue static func bass(style: BandStyle, variation: BandVariation) throws -> sending AVAudioUnitSampler {
        let sampler = AVAudioUnitSampler()
        try sampler.loadSoundBankInstrument(at: AudioEngineSink.generalMIDIBank, program: program(.bass, style, variation),
                                            bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB), bankLSB: UInt8(kAUSampler_DefaultBankLSB))
        return sampler
    }

    /// A buffer of exactly `beats`, to be looped: what still rings at the end is mixed into the start.
    @RenderQueue static func render(_ notes: [BandNote], beats: Int, bpm: Int, style: BandStyle, variation: BandVariation = BandVariation(), parts: [BandPart] = BandPart.accompaniment) async throws -> sending AVAudioPCMBuffer {
        let engine = AVAudioEngine()
        let chunk: AVAudioFrameCount = 4096
        try engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: chunk)
        // One room for all of them but the bass, which would get muddy. It adds no delay, so notes still start on their own sample.
        let tone = BandTone(style), room = AVAudioUnitReverb()
        room.loadFactoryPreset(tone.room)
        room.wetDryMix = tone.wetness
        let hall = AVAudioMixerNode()
        engine.attach(room)
        engine.attach(hall)
        engine.connect(hall, to: room, format: format)
        let everyone = AVAudioMixerNode(), filter = AVAudioUnitEQ(numberOfBands: 1)
        engine.attach(everyone)
        engine.attach(filter)
        engine.connect(room, to: everyone, format: format)
        engine.connect(everyone, to: filter, format: format)
        engine.connect(filter, to: engine.mainMixerNode, format: format)
        if let highCut = tone.highCut {
            filter.bands[0].filterType = .lowPass
            filter.bands[0].frequency = highCut
            filter.bands[0].bypass = false
        }
        var samplers: [BandPart: AVAudioUnitSampler] = [:]
        for part in parts where part != .drums || tone.kit == nil {
            let sampler = AVAudioUnitSampler()
            engine.attach(sampler)
            engine.connect(sampler, to: part == .bass ? everyone : hall, format: format)
            try sampler.loadSoundBankInstrument(
                at: AudioEngineSink.generalMIDIBank, program: program(part, style, variation),
                bankMSB: UInt8(part == .drums ? kAUSampler_DefaultPercussionBankMSB : kAUSampler_DefaultMelodicBankMSB),
                bankLSB: UInt8(kAUSampler_DefaultBankLSB))
            sampler.volume = level(part, style)
            sampler.stereoPan = pan(part)
            samplers[part] = sampler
        }
        try engine.start()
        defer { engine.stop() }

        let framesPerBeat = format.sampleRate * 60 / Double(bpm)
        let length = Int((Double(beats) * framesPerBeat).rounded())
        let tail = min(length, Int(format.sampleRate * 1.5))
        var events: [(frame: Int, isOn: Bool, note: BandNote)] = []
        for note in notes where samplers[note.part] != nil {
            events.append((Int((note.beat * framesPerBeat).rounded()), true, note))
            if note.part != .drums { events.append((Int(((note.beat + note.length) * framesPerBeat).rounded()), false, note)) }
        }
        // Releases first, so a key let go and played again at the same moment sounds.
        events.sort { ($0.frame, $0.isOn ? 1 : 0) < ($1.frame, $1.isOn ? 1 : 0) }

        guard let result = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(length)),
              let piece = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: chunk),
              let output = result.floatChannelData, let input = piece.floatChannelData else { throw MetronomeError.noOutput }
        result.frameLength = AVAudioFrameCount(length)
        for channel in 0..<2 { output[channel].update(repeating: 0, count: length) }

        var frame = 0, next = 0
        while frame < length + tail {
            try Task.checkCancellation()
            while next < events.count, events[next].frame <= frame {
                let event = events[next], sampler = samplers[event.note.part]!, key = UInt8(clamping: event.note.note)
                if event.isOn {
                    sampler.startNote(key, withVelocity: UInt8(clamping: event.note.velocity), onChannel: 0)
                } else {
                    sampler.stopNote(key, onChannel: 0)
                }
                next += 1
            }
            // Up to the next event, so each starts on its own sample.
            let end = min(next < events.count ? events[next].frame : .max, length + tail, frame + Int(chunk))
            guard try engine.renderOffline(AVAudioFrameCount(end - frame), to: piece) == .success, piece.frameLength > 0 else {
                throw MetronomeError.noOutput
            }
            let count = Int(piece.frameLength)
            for channel in 0..<2 {
                for i in 0..<count {
                    let position = frame + i
                    // Fades out what's wrapped round, so it doesn't end in a click.
                    let gain = position < length ? 1 : 1 - Float(position - length) / Float(tail)
                    output[channel][position % length] += input[channel][i] * gain
                }
            }
            frame += count
        }
        if let kit = tone.kit, parts.contains(.drums) {
            let hits = notes.filter { $0.part == .drums }.map { (frame: Int(($0.beat * framesPerBeat).rounded()), note: $0) }
            // A melody to follow isn't pushed about as much.
            BandDrums.duck(output, count: length, kicks: hits.filter { $0.note.note == DrumPiece.kick.note }.map(\.frame),
                           depth: parts.contains(.lead) ? tone.ducking / 3 : tone.ducking, rate: format.sampleRate)
            var drums = BandDrums(kit, rate: format.sampleRate)
            for hit in hits { drums.add(hit.note, at: hit.frame, to: output, count: length) }
        }
        // A count-in or a phrase on its own has no record running under it.
        tone.finish(result, addsCrackle: parts.contains(.drums) && beats > 4)
        return result
    }
}
