import SwiftUI

/// A grid for pages that scroll. It measures every cell at once, where `LazyVGrid` guesses the height of rows that aren't on screen
/// and corrects itself when they come into view, which makes the page jump. For dozens of cells, not thousands.
struct PageGrid: Layout {
    enum Columns {
        /// As many as fit, sharing the width.
        case adaptive(minimum: CGFloat)
        /// As many of this width as fit, from the leading edge.
        case fitting(width: CGFloat)
        /// This many, sharing the width.
        case count(Int)
        /// This many of this width, whatever the space.
        case fixed(count: Int, width: CGFloat)
    }

    var columns: Columns
    var spacing: CGFloat
    var rowSpacing: CGFloat? = nil

    private func layout(_ width: CGFloat?) -> (count: Int, width: CGFloat) {
        func fit(_ cell: CGFloat) -> Int { width.map { max(1, Int(($0 + spacing) / (cell + spacing))) } ?? 1 }
        func share(_ count: Int, _ least: CGFloat) -> CGFloat {
            width.map { max(0, ($0 - spacing * CGFloat(count - 1)) / CGFloat(count)) } ?? least
        }
        return switch columns {
        case .adaptive(let minimum): (fit(minimum), share(fit(minimum), minimum))
        case .fitting(let cell): (fit(cell), cell)
        case .count(let count): (count, share(count, 200))
        case .fixed(let count, let cell): (count, cell)
        }
    }

    private func rowHeights(_ subviews: Subviews, _ grid: (count: Int, width: CGFloat)) -> [CGFloat] {
        stride(from: 0, to: subviews.count, by: grid.count).map { start in
            subviews[start..<min(start + grid.count, subviews.count)]
                .map { $0.sizeThatFits(ProposedViewSize(width: grid.width, height: nil)).height }.max() ?? 0
        }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width.flatMap { $0.isFinite ? $0 : nil }
        let grid = layout(width), heights = rowHeights(subviews, grid)
        let used = CGFloat(grid.count) * (grid.width + spacing) - spacing
        return CGSize(width: used, height: heights.reduce(0, +) + (rowSpacing ?? spacing) * CGFloat(max(0, heights.count - 1)))
    }

    /// Cells in a row are offered the height of the tallest.
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let grid = layout(bounds.width), heights = rowHeights(subviews, grid)
        var y = bounds.minY
        for (row, height) in heights.enumerated() {
            for column in 0..<grid.count where row * grid.count + column < subviews.count {
                subviews[row * grid.count + column].place(at: CGPoint(x: bounds.minX + CGFloat(column) * (grid.width + spacing), y: y),
                                                          proposal: ProposedViewSize(width: grid.width, height: height))
            }
            y += height + (rowSpacing ?? spacing)
        }
    }
}
