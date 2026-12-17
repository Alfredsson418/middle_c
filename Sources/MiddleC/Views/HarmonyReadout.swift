import MiddleCCore
import SwiftUI

/// Large readout of what's being played: chord symbol (or interval / note), its full name, inversion,
/// spelled chord tones and alternative readings. Dimmed once released.
struct HarmonyReadout: View {
    let analysis: HarmonyAnalysis
    let isHeld: Bool
    let naming: OctaveNaming

    var body: some View {
        VStack(spacing: 6) {
            Text(headline)
                .font(.system(size: 52, weight: .semibold, design: .rounded))
                .minimumScaleFactor(0.4)
                .lineLimit(1)
            if let detail {
                Text(detail).font(.title3).foregroundStyle(.secondary)
            }
            if let notes {
                Text(notes).font(.title3.monospaced()).foregroundStyle(.secondary)
            }
            if let alternatives {
                Text(alternatives).font(.callout).foregroundStyle(.tertiary)
            }
        }
        .multilineTextAlignment(.center)
        .opacity(isHeld || analysis == .silence ? 1 : 0.45)
        .animation(.easeOut(duration: 0.12), value: isHeld)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }

    private var headline: String {
        switch analysis {
        case .silence: "Play something"
        case .note(let pitch): pitch.name(naming)
        case .octaves(let name): name.description
        case .interval(let interval): interval.name.prefix(1).uppercased() + interval.name.dropFirst()
        case .chord(let chord, _): chord.symbol
        case .unknown(let pitches): pitches.map { $0.name(naming) }.joined(separator: " ")
        }
    }

    private var detail: String? {
        switch analysis {
        case .silence: nil
        case .note: "Single note"
        case .octaves: "Octaves"
        case .interval(let interval): "\(interval.lower.name(naming)) → \(interval.upper.name(naming))"
        case .chord(let chord, _):
            [chord.name, chord.inversion, chord.omitsFifth ? "no fifth" : nil].compactMap { $0 }.joined(separator: " · ")
        case .unknown: "No chord name"
        }
    }

    private var notes: String? {
        if case .chord(let chord, _) = analysis {
            return chord.tones.map(\.description).joined(separator: "  ")
        }
        return nil
    }

    private var alternatives: String? {
        guard case .chord(_, let others) = analysis, !others.isEmpty else { return nil }
        return "Also: " + others.map(\.symbol).joined(separator: ", ")
    }
}

extension HarmonyAnalysis {
    /// One-line form for subtitles, e.g. "Cmaj7", "major third", "C4".
    func summary(_ naming: OctaveNaming) -> String? {
        switch self {
        case .silence, .unknown: nil
        case .note(let pitch): pitch.name(naming)
        case .octaves(let name): "\(name) octaves"
        case .interval(let interval): interval.name
        case .chord(let chord, _): chord.symbol
        }
    }
}
