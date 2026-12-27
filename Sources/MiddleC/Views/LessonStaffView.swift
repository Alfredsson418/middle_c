import MiddleCCore
import SwiftUI

/// The staff in a lesson: optional clef, notes laid out left to right, highlighted and labelled lines and
/// spaces. With `onClick`, lines and spaces are clickable; the one under the pointer is outlined so it's clear
/// what a click would pick.
struct LessonStaffView: View {
    var illustration: StaffIllustration
    /// A clicked position and its feedback colour.
    var mark: (position: Int, color: Color)?
    var onClick: ((Int) -> Void)?

    @State private var hovered: Int?

    var body: some View {
        Canvas { context, size in
            let layout = LessonStaffLayout(size: size, hasClef: illustration.clef != nil, key: illustration.key)
            draw(layout, in: &context)
        }
        .overlay {
            if onClick != nil {
                GeometryReader { proxy in
                    let layout = LessonStaffLayout(size: proxy.size, hasClef: illustration.clef != nil, key: illustration.key)
                    Color.clear
                        .contentShape(.rect)
                        .onContinuousHover { phase in
                            if case .active(let point) = phase { hovered = layout.position(atY: point.y) } else { hovered = nil }
                        }
                        .onTapGesture { point in
                            if let position = layout.position(atY: point.y) { onClick?(position) }
                        }
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
        .accessibilityActions {
            if let onClick {
                ForEach(Array(StaffPositionName.clickable), id: \.self) { position in
                    Button(StaffPositionName.name(of: position)) { onClick(position) }
                }
            }
        }
    }

    private var accessibilityText: String {
        var parts = [illustration.clef.map { "\($0.title) staff" } ?? "Staff"]
        if let key = illustration.key { parts[0] += ", key signature \(key.name.lowercased())" }
        if !illustration.notes.isEmpty {
            parts.append(illustration.notes.map { StaffPositionName.name(of: $0.position) }.joined(separator: ", "))
        }
        return parts.joined(separator: ": ")
    }

    private func draw(_ layout: LessonStaffLayout, in context: inout GraphicsContext) {
        let g = layout.geometry
        let s = g.spacing
        let ink = GraphicsContext.Shading.color(.primary)
        let accent = Color.accentColor

        // Highlights under the lines: spaces as a tinted band, lines redrawn in the accent colour below.
        for position in illustration.highlighted where !position.isMultiple(of: 2) {
            context.fill(layout.spaceBand(position), with: .color(accent.opacity(0.22)))
        }
        if let hovered, onClick != nil, hovered != mark?.position {
            if hovered.isMultiple(of: 2) {
                context.stroke(layout.linePath(hovered), with: .color(accent.opacity(0.5)), lineWidth: max(2, 0.25 * s))
            } else {
                context.fill(layout.spaceBand(hovered), with: .color(accent.opacity(0.12)))
            }
        }
        if let mark, !mark.position.isMultiple(of: 2) {
            context.fill(layout.spaceBand(mark.position), with: .color(mark.color.opacity(0.3)))
        }

        var lines = Path()
        for y in g.lineYs {
            lines.move(to: CGPoint(x: layout.left, y: y))
            lines.addLine(to: CGPoint(x: layout.right, y: y))
        }
        context.stroke(lines, with: ink, lineWidth: max(1, 0.09 * s))

        for position in illustration.highlighted where position.isMultiple(of: 2) {
            context.stroke(layout.linePath(position), with: .color(accent), lineWidth: max(2, 0.22 * s))
        }
        if let mark, mark.position.isMultiple(of: 2) {
            context.stroke(layout.linePath(mark.position), with: .color(mark.color), lineWidth: max(2, 0.25 * s))
        }

        if let clef = illustration.clef {
            context.fill(NotationDrawing.clefPath(clef, geometry: g, x: layout.left + 0.5 * s), with: ink)
            if let key = illustration.key {
                NotationDrawing.drawKeySignature(key, clef: clef, geometry: g,
                                                 x: layout.left + NotationDrawing.keySignatureStart * s, in: &context)
            }
        }

        for (position, label) in illustration.positionLabels {
            context.draw(Text(label).font(.system(size: 0.95 * s, weight: .semibold)).foregroundStyle(accent),
                         at: CGPoint(x: layout.left - 0.9 * s, y: g.y(forPosition: position)), anchor: .center)
        }

        let columns = illustration.columns
        let xs = layout.noteXs(count: columns.count)
        for (column, x) in zip(columns, xs) {
            let chord = ChordLayout(signs: column.map { ($0.position, illustration.sign(for: $0)) })
            NotationDrawing.drawChord(chord, geometry: g, x: x, color: .primary, noteColor: { _ in .primary },
                                      in: &context)
            let labels = column.compactMap(\.label)
            if !labels.isEmpty {
                let label = labels.joined(separator: "–")
                context.draw(Text(label).font(.system(size: 0.9 * s)).foregroundStyle(.secondary),
                             at: CGPoint(x: x, y: g.y(forPosition: -7)), anchor: .center)
            }
        }
    }
}

/// Where things go on a lesson staff, shared by drawing and hit-testing.
private struct LessonStaffLayout {
    let geometry: StaffGeometry
    let left: CGFloat
    let right: CGFloat
    let notesLeft: CGFloat

    init(size: CGSize, hasClef: Bool, key: KeySignature? = nil) {
        // Height budget in spaces: the staff (4), two ledger lines and stems either side, note labels below.
        let s = max(2, min(size.height / 15, size.width / 22))
        let width = min(size.width - 4 * s, 20 * s)
        left = (size.width - width) / 2 + s
        right = left + width - s
        let clefRoom: CGFloat = hasClef ? (key.map { NotationDrawing.leadIn(key: $0) } ?? 4) : 1.5
        notesLeft = left + clefRoom * s
        geometry = StaffGeometry(spacing: s, bottomLineY: size.height / 2 + 2.5 * s)
    }

    /// Evenly spread note positions across the staff after the clef.
    func noteXs(count: Int) -> [CGFloat] {
        guard count > 0 else { return [] }
        let step = (right - notesLeft) / CGFloat(count)
        return (0..<count).map { notesLeft + step * (CGFloat($0) + 0.5) }
    }

    /// The nearest clickable line or space.
    func position(atY y: CGFloat) -> Int? {
        let position = Int(((geometry.bottomLineY - y) / (geometry.spacing / 2)).rounded())
        return StaffPositionName.clickable.contains(position) ? position : nil
    }

    func linePath(_ position: Int) -> Path {
        let y = geometry.y(forPosition: position)
        var path = Path()
        path.move(to: CGPoint(x: left, y: y))
        path.addLine(to: CGPoint(x: right, y: y))
        return path
    }

    func spaceBand(_ position: Int) -> Path {
        let top = geometry.y(forPosition: position + 1)
        let bottom = geometry.y(forPosition: position - 1)
        return Path(CGRect(x: left, y: top, width: right - left, height: bottom - top))
    }
}
