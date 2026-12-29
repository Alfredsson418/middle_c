import MiddleCCore
import SwiftUI

/// On-screen piano drawn with Canvas. It shows:
/// - held notes, in the accent colour;
/// - `marks`: per-key colours for quiz feedback (milestone 4);
/// - `keyLabels`: Musical Typing key caps on the keys they play;
/// - `dots`: keys that belong to something, such as a scale; the strong ones are filled;
/// - `fingers`: which finger rests on which key;
/// - octave names on the C keys, for orientation.
///
/// Pass `input` to make it playable: click a key, drag across keys for a glissando.
struct PianoKeyboardView: View {
    var range: ClosedRange<Int>
    var heldNotes: Set<UInt8> = []
    var marks: [UInt8: Color] = [:]
    var keyLabels: [UInt8: String] = [:]
    /// True for a filled dot, false for a ring.
    var dots: [UInt8: Bool] = [:]
    /// Finger numbers, where a note name would go.
    var fingers: [UInt8: Int] = [:]
    /// Keys that show their name whatever `noteNames` says.
    var named: Set<UInt8> = []
    var naming: OctaveNaming = .scientific
    var noteNames: NoteNameLabels = .cOnly
    var input: OnScreenKeyboardInput?

    @Environment(\.colorScheme) private var colorScheme
    @State private var size: CGSize = .zero

    var body: some View {
        let layout = PianoLayout(range: range)
        Canvas { context, size in
            draw(layout, in: &context, size: size)
        }
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
        .gesture(playGesture(layout), isEnabled: input != nil)
        .accessibilityElement()
        .accessibilityLabel("Piano keyboard")
        .accessibilityValue(heldNotes.isEmpty
                            ? "No keys held"
                            : heldNotes.sorted().map { SpelledPitch.display(midi: $0, naming: naming) }.joined(separator: ", "))
    }

    private func draw(_ layout: PianoLayout, in context: inout GraphicsContext, size: CGSize) {
        let unit = size.width / CGFloat(layout.whiteKeyCount)
        let blackHeight = size.height * PianoLayout.blackKeyHeightFraction
        let radius = min(4, unit * 0.18)
        let dark = colorScheme == .dark

        let whiteFill = Color(white: dark ? 0.86 : 1)
        let blackFill = Color(white: dark ? 0.04 : 0.13)
        let separator = Color.black.opacity(dark ? 0.55 : 0.22)
        let labelFont = Font.system(size: max(8, min(13, unit * 0.42)), weight: .semibold, design: .rounded)
        let nameFont = Font.system(size: max(7, min(10, unit * 0.32)))

        for key in layout.keys {
            let rect = key.isBlack
                ? CGRect(x: key.x * unit, y: 0, width: key.width * unit, height: blackHeight)
                : CGRect(x: key.x * unit, y: 0, width: unit, height: size.height)
            let shape = Path(roundedRect: rect.insetBy(dx: key.isBlack ? 0 : 0.5, dy: 0),
                             cornerRadii: .init(bottomLeading: radius, bottomTrailing: radius))

            let base = key.isBlack ? blackFill : whiteFill
            let fill: Color = marks[key.midi] ?? (heldNotes.contains(key.midi) ? .accentColor : base)
            let isLit = fill != base
            context.fill(shape, with: .color(fill))
            if !key.isBlack {
                context.stroke(shape, with: .color(separator), lineWidth: 1)
            }

            // Text colour: white on black or coloured keys, dark on plain white keys.
            let textColor: Color = (key.isBlack || isLit) ? .white : .black.opacity(0.75)

            if let label = keyLabels[key.midi] {
                // Multi-line labels (two names for a black key) stack upwards from the usual position, one
                // centred line at a time.
                let lines = label.split(separator: "\n")
                let lineHeight = max(8, min(13, unit * 0.42)) * 1.15
                // White-key labels stay clear of the black keys, even on a short keyboard.
                let extra: CGFloat = CGFloat(lines.count - 1) * lineHeight
                let whiteBottom: CGFloat = max(size.height - 1.25 * unit, blackHeight + 0.75 * lineHeight + extra)
                let bottom: CGFloat = key.isBlack ? blackHeight - 0.45 * unit : whiteBottom
                for (i, line) in lines.enumerated() {
                    let y = bottom - CGFloat(lines.count - 1 - i) * lineHeight
                    context.draw(Text(line).font(labelFont).foregroundStyle(textColor), at: CGPoint(x: rect.midX, y: y))
                }
            }
            if let isStrong = dots[key.midi] {
                // On white keys where the note name goes, so show one or the other; above any label on black ones.
                let diameter = min(10, unit * 0.34)
                let center = CGPoint(x: rect.midX, y: key.isBlack ? blackHeight * 0.45 : size.height - 0.4 * unit)
                let dot = Path(ellipseIn: CGRect(x: center.x - diameter / 2, y: center.y - diameter / 2, width: diameter, height: diameter))
                let color: Color = isLit ? .white : .accentColor
                if isStrong { context.fill(dot, with: .color(color)) } else { context.stroke(dot, with: .color(color), lineWidth: 2) }
            }
            if let finger = fingers[key.midi] {
                let diameter = min(24, unit * 0.62), center = CGPoint(x: rect.midX, y: size.height - 0.45 * unit)
                context.fill(Path(ellipseIn: CGRect(x: center.x - diameter / 2, y: center.y - diameter / 2, width: diameter, height: diameter)),
                             with: .color(textColor.opacity(isLit ? 0.25 : 0.1)))
                context.draw(Text(verbatim: "\(finger)").font(.system(size: diameter * 0.68, weight: .bold, design: .rounded)).foregroundStyle(textColor),
                             at: center)
            } else if noteNames.labels(key.midi) || named.contains(key.midi) {
                let name = SpelledPitch(midi: Int(key.midi)).name(naming)
                let y = key.isBlack
                    ? blackHeight - (keyLabels[key.midi] == nil ? 0.45 : 1.15) * unit
                    : size.height - 0.4 * unit
                context.draw(Text(name).font(nameFont).foregroundStyle(textColor.opacity(0.7)),
                             at: CGPoint(x: rect.midX, y: y))
            }
        }

        // Thin shadow line along the top edge, the felt strip on a real piano.
        context.fill(Path(CGRect(x: 0, y: 0, width: size.width, height: 2)),
                     with: .color(.black.opacity(dark ? 0.6 : 0.25)))
    }

    /// Zero-distance drag: fires on press, follows the pointer across keys, ends on release.
    private func playGesture(_ layout: PianoLayout) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                guard let input, size.width > 0, size.height > 0 else { return }
                let unit = size.width / CGFloat(layout.whiteKeyCount)
                let inside = CGRect(origin: .zero, size: size).contains(value.location)
                let yFraction = value.location.y / size.height
                let note = inside
                    ? layout.key(atX: value.location.x / unit, yFraction: yFraction,
                                 blackKeyHeight: PianoLayout.blackKeyHeightFraction)
                    : nil
                // Velocity is relative to the key that was hit: black keys are shorter.
                let isBlack = note.map { PianoLayout.isBlack(Int($0)) } ?? false
                let keyFraction = isBlack ? yFraction / PianoLayout.blackKeyHeightFraction : yFraction
                input.drag(to: note, yFraction: keyFraction)
            }
            .onEnded { _ in input?.release() }
    }
}

/// Which keys show their note name.
enum NoteNameLabels: String, CaseIterable, Identifiable {
    case none, cOnly, whiteKeys, all
    var id: Self { self }

    var title: String {
        switch self {
        case .none: "None"
        case .cOnly: "C Keys Only"
        case .whiteKeys: "White Keys"
        case .all: "All Keys"
        }
    }

    func labels(_ midi: UInt8) -> Bool {
        switch self {
        case .none: false
        case .cOnly: midi % 12 == 0
        case .whiteKeys: !PianoLayout.isBlack(Int(midi))
        case .all: true
        }
    }
}
