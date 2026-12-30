import AppKit
import AudioToolbox
import AVFoundation
import CoreAudioKit  // AUAudioUnit.requestViewController (plugin editors)
import MiddleCCore

/// Something notes can be played on.
@MainActor
protocol NoteSink: AnyObject {
    func noteOn(_ note: UInt8, velocity: UInt8)
    func noteOff(_ note: UInt8)
    /// The sustain pedal, 0 (up) to 127. The instrument decides what it does, so half-pedalling works where it's supported.
    func sustain(_ value: UInt8)
    /// The pedal comes up too.
    func allNotesOff()
}

/// Plays notes through AVAudioEngine on one instrument node: Apple's General MIDI piano, or an Audio Unit
/// instrument plugin loaded in-process.
///
/// In-process, so the plugin's own editor (`requestViewController`) works for both AUv2 and AUv3 plugins.
/// The trade-off: a plugin that crashes takes the app down with it.
@MainActor
final class AudioEngineSink: NoteSink {
    enum Instrument: Equatable {
        case builtInPiano
        case audioUnit(AudioUnitID)
    }

    enum LoadError: LocalizedError {
        case notAnInstrument(String)
        var errorDescription: String? {
            switch self {
            case .notAnInstrument(let name): "\(name) isn't a MIDI instrument."
            }
        }
    }

    private(set) var loaded: Instrument?
    private let engine = AVAudioEngine()
    private var node: AVAudioUnitMIDIInstrument?
    private var sounding: Set<UInt8> = []
    private var pedal: UInt8 = 0
    private var pluginWindow: NSWindow?
    private var configObserver: NSObjectProtocol?

    /// Apple's General MIDI sound bank, present on every Mac.
    nonisolated static let generalMIDIBank = URL(fileURLWithPath:
        "/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls")

    init() {
        // The output device changed (headphones plugged in, sample rate changed): the engine stops itself.
        configObserver = NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.startEngine() }
        }
    }

    var volume: Double {
        get { Double(engine.mainMixerNode.outputVolume) }
        set { engine.mainMixerNode.outputVolume = Float(newValue) }
    }

    func loadBuiltInPiano() throws {
        guard loaded != .builtInPiano else { return startEngine() }
        let sampler = AVAudioUnitSampler()
        install(sampler)
        try Self.loadPiano(into: sampler)
        loaded = .builtInPiano
    }

    private static func loadPiano(into sampler: AVAudioUnitSampler) throws {
        try sampler.loadSoundBankInstrument(
            at: generalMIDIBank, program: 0,  // GM program 0: Acoustic Grand Piano
            bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB), bankLSB: UInt8(kAUSampler_DefaultBankLSB)
        )
    }

    /// How loud a short note on the built-in piano still is a second after its key was let go: without the pedal, with it, and
    /// once it has come up. Rendered without playing it, for the sound check.
    static func pedalLevels() throws -> (without: Float, held: Float, released: Float) {
        func levels(pedal: Bool) throws -> (Float, Float) {
            let sink = AudioEngineSink()
            let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 2)!
            try sink.engine.enableManualRenderingMode(.offline, format: format, maximumFrameCount: 4410)
            let sampler = AVAudioUnitSampler()
            sink.install(sampler)
            try loadPiano(into: sampler)
            defer { sink.engine.stop() }
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4410)!
            /// Tenths of a second; the level of the last one.
            func render(_ tenths: Int) throws -> Float {
                for _ in 0..<tenths { _ = try sink.engine.renderOffline(4410, to: buffer) }
                return (0..<Int(buffer.frameLength)).map { abs(buffer.floatChannelData![0][$0]) }.max() ?? 0
            }
            if pedal { sink.sustain(127) }
            sink.noteOn(60, velocity: 90)
            _ = try render(3)
            sink.noteOff(60)
            let held = try render(10)
            sink.allNotesOff()
            return (held, try render(5))
        }
        let with = try levels(pedal: true)
        return (try levels(pedal: false).0, with.0, with.1)
    }

    func loadAudioUnit(_ id: AudioUnitID) async throws {
        guard loaded != .audioUnit(id) else { return startEngine() }
        let description = AudioComponentDescription(
            componentType: id.type, componentSubType: id.subtype, componentManufacturer: id.manufacturer,
            componentFlags: 0, componentFlagsMask: 0
        )
        let unit = try await AVAudioUnit.instantiate(with: description, options: [])
        guard let instrument = unit as? AVAudioUnitMIDIInstrument else { throw LoadError.notAnInstrument(id.name) }
        PluginStateStore.restore(into: instrument.auAudioUnit, for: id)
        install(instrument)
        loaded = .audioUnit(id)
    }

    /// Stops the engine (sound off, or output switched to MIDI). Keeps the instrument loaded.
    func suspend() {
        allNotesOff()
        engine.pause()
    }

    // MARK: NoteSink

    func noteOn(_ note: UInt8, velocity: UInt8) {
        guard let node else { return }
        node.startNote(note, withVelocity: velocity, onChannel: 0)
        sounding.insert(note)
    }

    func noteOff(_ note: UInt8) {
        node?.stopNote(note, onChannel: 0)
        sounding.remove(note)
    }

    func sustain(_ value: UInt8) {
        node?.sendController(UMPEncoder.sustainController, withValue: value, onChannel: 0)
        pedal = value
    }

    func allNotesOff() {
        if pedal > 0 { sustain(0) }
        for note in sounding { node?.stopNote(note, onChannel: 0) }
        sounding.removeAll()
    }

    // MARK: Plugin editor

    var hasPlugin: Bool {
        if case .audioUnit = loaded { true } else { false }
    }

    /// Opens the plugin's own editor in a window (to pick presets). Returns false if it has none.
    func showPluginWindow() async -> Bool {
        guard case .audioUnit(let id) = loaded, let node else { return false }
        if let pluginWindow {
            pluginWindow.makeKeyAndOrderFront(nil)
            return true
        }
        guard let controller = await node.auAudioUnit.requestViewController() else { return false }
        let window = NSWindow(contentViewController: controller)
        window.title = id.name
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.center()
        // Save the plugin's state (preset, tweaks) when its window closes.
        NotificationCenter.default.addObserver(forName: NSWindow.willCloseNotification, object: window, queue: .main) {
            [weak self] _ in
            MainActor.assumeIsolated {
                self?.saveState()
                self?.pluginWindow = nil
            }
        }
        window.makeKeyAndOrderFront(nil)
        pluginWindow = window
        return true
    }

    /// Persists the current plugin's state, so its preset survives relaunches.
    func saveState() {
        if case .audioUnit(let id) = loaded, let node {
            PluginStateStore.save(from: node.auAudioUnit, for: id)
        }
    }

    // MARK: Private

    private func install(_ instrument: AVAudioUnitMIDIInstrument) {
        saveState()
        allNotesOff()
        pluginWindow?.close()
        if let node { engine.detach(node) }
        engine.attach(instrument)
        engine.connect(instrument, to: engine.mainMixerNode, format: nil)
        node = instrument
        startEngine()
    }

    private func startEngine() {
        guard node != nil, !engine.isRunning else { return }
        engine.prepare()
        try? engine.start()
    }
}

/// Plugin state (`AUAudioUnit.fullState`) as property lists in UserDefaults, one key per plugin.
enum PluginStateStore {
    private static func key(_ id: AudioUnitID) -> String { "pluginState.\(id.key)" }

    static func save(from unit: AUAudioUnit, for id: AudioUnitID) {
        guard let state = unit.fullState,
              let data = try? PropertyListSerialization.data(fromPropertyList: state, format: .binary, options: 0)
        else { return }
        UserDefaults.standard.set(data, forKey: key(id))
    }

    static func restore(into unit: AUAudioUnit, for id: AudioUnitID) {
        guard let data = UserDefaults.standard.data(forKey: key(id)),
              let state = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        else { return }
        unit.fullState = state
    }
}

extension AudioUnitID {
    /// Installed Audio Unit instruments (AUv2 and AUv3 "music devices").
    static func installedInstruments() -> [AudioUnitID] {
        let any = AudioComponentDescription(componentType: kAudioUnitType_MusicDevice, componentSubType: 0,
                                            componentManufacturer: 0, componentFlags: 0, componentFlagsMask: 0)
        return AVAudioUnitComponentManager.shared().components(matching: any).map { component in
            let d = component.audioComponentDescription
            return AudioUnitID(type: d.componentType, subtype: d.componentSubType,
                               manufacturer: d.componentManufacturer,
                               name: "\(component.name) (\(component.manufacturerName))")
        }
        .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
