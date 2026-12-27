import MiddleCCore
import SwiftUI

/// The 4×4 pads, laid out as on a controller. Hit them with the mouse, the Mac keys in their corners, or the real thing.
struct PadGridView: View {
    var layout: PadLayout
    var heldNotes: Set<UInt8> = []
    /// Feedback, by piece.
    var marks: [DrumPiece: Color] = [:]
    var showsNames = true
    var showsKeys = true
    var input: OnScreenKeyboardInput?
    @State private var size = CGSize.zero

    private let spacing: CGFloat = 6

    var body: some View {
        VStack(spacing: spacing) {
            ForEach((0..<PadLayout.columns).reversed(), id: \.self) { row in
                HStack(spacing: spacing) {
                    ForEach(0..<PadLayout.columns, id: \.self) { column in pad(row * PadLayout.columns + column) }
                }
            }
        }
        .contentShape(.rect)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size = $0 }
        .gesture(playGesture, isEnabled: input != nil)
    }

    private func pad(_ index: Int) -> some View {
        let pad = layout.pads[index]
        let isHeld = UInt8(exactly: pad.note).map(heldNotes.contains) ?? false
        let lit = pad.piece.flatMap { marks[$0] } ?? (isHeld ? Color.accentColor : nil)
        let shape = RoundedRectangle(cornerRadius: 7)
        return shape
            .fill(lit.map(AnyShapeStyle.init) ?? AnyShapeStyle(.quaternary))
            .overlay { shape.strokeBorder(.separator) }
            .overlay {
                if showsNames, let piece = pad.piece {
                    Text(piece.shortTitle)
                        .font(.callout.weight(.medium))
                        .minimumScaleFactor(0.7)
                        .lineLimit(1)
                        .padding(.horizontal, 6)
                }
            }
            .overlay(alignment: .topLeading) {
                if showsKeys {
                    Text(PadTypingKeyboard.labels[index])
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .opacity(0.6)
                        .padding(.leading, 7)
                        .padding(.top, 4)
                }
            }
            .foregroundStyle(lit == nil ? AnyShapeStyle(.primary) : AnyShapeStyle(.white))
            .accessibilityElement()
            .accessibilityLabel(pad.piece?.title ?? "Empty pad")
    }

    private var playGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in input?.drag(to: note(at: value.location), yFraction: 0.7) }
            .onEnded { _ in input?.release() }
    }

    private func note(at point: CGPoint) -> UInt8? {
        guard CGRect(origin: .zero, size: size).contains(point) else { return nil }
        let count = PadLayout.columns
        let column = min(count - 1, Int(point.x / size.width * CGFloat(count)))
        let row = count - 1 - min(count - 1, Int(point.y / size.height * CGFloat(count)))
        return UInt8(exactly: layout.pads[row * count + column].note)
    }
}

/// A groove on its grid: a row per piece, sixteen steps to the bar, a gap between beats. The squares are drawn in one go, as
/// they change with every hit while the next one is already on its way.
struct StepGridView: View {
    let groove: Groove
    var marks: [Groove.Cell: TempoResult.Mark] = [:]
    /// The step that sounds now.
    var playhead: Int?
    /// Mac keys by piece, after the names.
    var keyLabels: [DrumPiece: String] = [:]
    var rowHeight: CGFloat = 26

    private static let headerHeight: CGFloat = 20
    private static let rowSpacing: CGFloat = 4
    /// For the playhead's outline.
    private static let bottomRoom: CGFloat = 3

    private var height: CGFloat {
        Self.headerHeight + CGFloat(groove.pieces.count) * (rowHeight + Self.rowSpacing) - Self.rowSpacing + Self.bottomRoom
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .trailing, spacing: Self.rowSpacing) {
                ForEach(groove.pieces, id: \.self) { name($0).frame(height: rowHeight) }
            }
            .fixedSize()
            .padding(.top, Self.headerHeight)
            Canvas { context, size in draw(in: &context, size: size) }
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel(groove.title)
    }

    private func name(_ piece: DrumPiece) -> some View {
        HStack(spacing: 6) {
            Text(piece.title)
            if let key = keyLabels[piece] {
                Text(key)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .frame(width: 16, height: 16)
                    .background(.quaternary, in: .rect(cornerRadius: 4))
            }
        }
        .font(.callout)
    }

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        let columns = StepGridColumns(stepCount: groove.stepCount, width: size.width)
        for step in stride(from: 0, to: groove.stepCount, by: Groove.stepsPerBeat) {
            let beat = Text(verbatim: "\(step / Groove.stepsPerBeat % Groove.beatsPerBar + 1)").font(.caption).foregroundStyle(.secondary)
            context.draw(beat, at: CGPoint(x: columns.x(step) + columns.width / 2, y: 8))
        }
        for (row, piece) in groove.pieces.enumerated() {
            let y = Self.headerHeight + CGFloat(row) * (rowHeight + Self.rowSpacing)
            for step in 0..<groove.stepCount {
                let cell = Groove.Cell(piece, step), rect = CGRect(x: columns.x(step), y: y, width: columns.width, height: rowHeight)
                let shape = Path(roundedRect: rect, cornerRadius: min(4, columns.width / 4))
                guard groove.cells.contains(cell) else {
                    context.fill(shape, with: .color(.primary.opacity(0.07)))
                    continue
                }
                let mark = marks[cell]
                context.fill(shape, with: .color(mark?.color ?? .accentColor))
                if let symbol = mark?.symbol {
                    let image = Text(Image(systemName: symbol)).font(.system(size: min(10, columns.width * 0.65), weight: .bold)).foregroundStyle(.white)
                    context.draw(image, at: CGPoint(x: rect.midX, y: rect.midY))
                }
            }
        }
        if let playhead {
            let column = CGRect(x: columns.x(playhead), y: Self.headerHeight, width: columns.width, height: size.height - Self.headerHeight - Self.bottomRoom)
            context.stroke(Path(roundedRect: column.insetBy(dx: -1.5, dy: -1.5), cornerRadius: 5), with: .color(.primary), lineWidth: 2)
        }
    }
}

/// Where the steps go: all as wide, with more room between beats, and more still between bars.
private struct StepGridColumns {
    let width: CGFloat
    private let gap: CGFloat = 3, beatGap: CGFloat = 5, barGap: CGFloat = 14

    init(stepCount: Int, width total: CGFloat) {
        let bars = stepCount / Groove.stepsPerBar, beats = stepCount / Groove.stepsPerBeat
        // The playhead's outline sticks out by a point or two at either end.
        let gaps = CGFloat(stepCount - 1) * gap + CGFloat(beats - bars) * beatGap + CGFloat(bars - 1) * barGap + 6
        width = max(1, (total - gaps) / CGFloat(stepCount))
    }

    func x(_ step: Int) -> CGFloat {
        let bar = step / Groove.stepsPerBar, beat = step / Groove.stepsPerBeat
        return 3 + CGFloat(step) * (width + gap) + CGFloat(beat - bar) * beatGap + CGFloat(bar) * barGap
    }
}
