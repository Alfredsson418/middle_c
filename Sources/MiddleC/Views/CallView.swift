import MiddleCCore
import SwiftUI

/// Call and response: whose turn it is, the phrase as it's found, and the band's chords.
struct CallContent: View {
    let scale: Scale?
    let start: () -> Void
    @Environment(CallController.self) private var calls
    @Environment(Band.self) private var band

    var body: some View {
        VStack(spacing: 20) {
            if band.isRunning, let game = calls.game {
                CallReadout(game: game, phase: calls.phase, answered: calls.answered)
                if let tune = band.tune { BandChart(tune: tune, bar: band.bar) }
                BandControl(start: start).fixedSize()
            } else {
                Text(scale?.name ?? " ").font(.system(size: 48, weight: .semibold, design: .rounded))
                Text("The band plays a short phrase. Play it back when it’s your turn.\nIt starts with two notes, and the first key is marked.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Start the Band", systemImage: "play.fill", action: start)
                    .controlSize(.extraLarge)
                    .buttonStyle(.borderedProminent)
                    .disabled(band.isRunning)
            }
            if let problem = band.problem {
                Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            }
        }
        .animation(.easeOut(duration: 0.15), value: band.isRunning)
    }
}

struct CallReadout: View {
    let game: CallAndResponse
    let phase: CallController.Phase
    let answered: (phrase: CallPhrase, outcome: CallAndResponse.Outcome)?

    var body: some View {
        // The answer stays up until the next phrase begins.
        let phrase = answered?.phrase ?? game.phrase
        VStack(spacing: 20) {
            Label(title, systemImage: symbol)
                .font(.system(size: 40, weight: .semibold, design: .rounded))
                .foregroundStyle(isRight ? AnyShapeStyle(.green) : phase == .answering ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .minimumScaleFactor(0.5)
                .lineLimit(1)
            HStack(spacing: 8) {
                ForEach(phrase.notes.indices, id: \.self) { index in
                    let isKnown = isRight || index < found
                    Text(isKnown || index == 0 || showsAll ? name(phrase.notes[index]) : "·")
                        .font(.title.weight(.semibold))
                        .frame(width: 64, height: 56)
                        .foregroundStyle(isKnown ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
                        .background(isKnown ? AnyShapeStyle(.green) : AnyShapeStyle(.quaternary.opacity(0.5)), in: .rect(cornerRadius: 8))
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(found) of \(phrase.notes.count) notes found")
            Text(detail).font(.title3).foregroundStyle(.secondary).contentTransition(.numericText())
        }
        .animation(.easeOut(duration: 0.12), value: game)
    }

    private var isRight: Bool {
        switch answered?.outcome {
        case .clean, .found: true
        default: false
        }
    }

    private var found: Int {
        if case .partly(let count) = answered?.outcome { return count }
        return phase == .answering ? game.found : 0
    }

    private var showsAll: Bool { answered == nil && game.showsKeys }

    private func name(_ note: Int) -> String {
        game.scale.degree(of: note).flatMap { game.scale.notes?[$0].description } ?? ""
    }

    private var title: String {
        if let answered { return answered.outcome.text(of: answered.phrase.notes.count) }
        return switch phase {
        case .waiting: "Get ready"
        case .listening: "Listen"
        case .answering: "Your turn"
        }
    }

    private var symbol: String {
        if answered != nil { return isRight ? "checkmark" : "ear" }
        return switch phase {
        case .waiting: "metronome"
        case .listening: "ear"
        case .answering: "pianokeys"
        }
    }

    private var detail: String {
        if game.showsKeys { return "Watch the keyboard: the keys light up as they’re played" }
        if game.isEasy { return game.streak > 1 ? "\(game.streak) in a row" : "Only C, D and E" }
        if game.streak > 1 { return "\(game.streak) in a row in \(game.scale.name)" }
        return "\(game.scale.name), in any octave"
    }
}
