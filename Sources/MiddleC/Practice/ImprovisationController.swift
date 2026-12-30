import MiddleCCore
import Observation

/// Playing freely in a scale, on the Scale Practice page. Only listens while it's on screen; nothing goes into the statistics.
@MainActor
@Observable
final class ImprovisationController {
    private(set) var play: ScaleImprovisation?
    @ObservationIgnored private var isActive = false
    @ObservationIgnored private var listener = ChordListener()
    @ObservationIgnored private var settling: Task<Void, Never>?

    init(input: InputHub, band: Band) {
        input.addEventHandler { [weak self, weak input, weak band] event in
            guard let self, self.isActive else { return }
            if let input, let band, band.tune?.followsPlayer == true { self.listen(to: input.heldNotes, at: event.timestamp, for: band) }
            guard event.isNoteOn else { return }
            self.play?.play(Int(event.midiNote))
        }
    }

    /// Fingers never land together, and three notes of a chord can be another chord: wait until they're all down.
    private func listen(to held: Set<UInt8>, at time: ContinuousClock.Instant, for band: Band) {
        listener.hear(held, at: time)
        guard let chord = listener.chord, chord != band.playersChord else { return }
        settling?.cancel()
        settling = Task { [weak band] in
            try? await Task.sleep(for: .milliseconds(20))
            if !Task.isCancelled { band?.follow(chord) }
        }
    }

    /// Goes on with the scale it had, if it may still be asked.
    func activate(with scale: Scale?, among scales: [Scale]) {
        isActive = true
        if let scale, scale != play?.scale { play = ScaleImprovisation(scale: scale) }
        if play == nil { next(among: scales) }
    }

    func deactivate() {
        isActive = false
        settling?.cancel()
        listener = ChordListener()
    }

    func choose(_ scale: Scale) { play = ScaleImprovisation(scale: scale) }

    /// Another scale at random.
    func next(among scales: [Scale]) {
        guard let scale = scales.filter({ $0 != play?.scale }).randomElement() ?? scales.first else { return }
        choose(scale)
    }
}
