import MiddleCCore
import Observation

/// Playing freely in a scale, on the Scale Practice page. Only listens while it's on screen; nothing goes into the statistics.
@MainActor
@Observable
final class ImprovisationController {
    private(set) var play: ScaleImprovisation?
    @ObservationIgnored private var isActive = false

    init(input: InputHub) {
        input.addEventHandler { [weak self] event in
            guard let self, self.isActive, event.isNoteOn else { return }
            self.play?.play(Int(event.midiNote))
        }
    }

    /// Goes on with the scale it had, if it may still be asked.
    func activate(with scale: Scale?, among scales: [Scale]) {
        isActive = true
        if let scale, scale != play?.scale { play = ScaleImprovisation(scale: scale) }
        if play == nil { next(among: scales) }
    }

    func deactivate() { isActive = false }

    func choose(_ scale: Scale) { play = ScaleImprovisation(scale: scale) }

    /// Another scale at random.
    func next(among scales: [Scale]) {
        guard let scale = scales.filter({ $0 != play?.scale }).randomElement() ?? scales.first else { return }
        choose(scale)
    }
}
