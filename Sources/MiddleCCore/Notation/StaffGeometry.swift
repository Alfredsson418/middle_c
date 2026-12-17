/// Vertical geometry of one five-line staff, in points. Pure math, so it can be tested.
///
/// A staff position step (line to adjacent space) is half a `spacing`. y grows downward, as in SwiftUI.
public struct StaffGeometry: Sendable, Equatable {
    /// Distance between adjacent staff lines.
    public var spacing: Double
    /// y of the bottom line (staff position 0).
    public var bottomLineY: Double

    public init(spacing: Double, bottomLineY: Double) {
        self.spacing = spacing
        self.bottomLineY = bottomLineY
    }

    public func y(forPosition position: Int) -> Double {
        y(forPosition: Double(position))
    }

    /// Fractional positions, for placing glyphs that don't sit exactly on a line or space.
    public func y(forPosition position: Double) -> Double {
        bottomLineY - position * spacing / 2
    }

    public var topLineY: Double { y(forPosition: Clef.topLinePosition) }

    /// y of the five staff lines, bottom to top.
    public var lineYs: [Double] {
        stride(from: Clef.bottomLinePosition, through: Clef.topLinePosition, by: 2).map { y(forPosition: $0) }
    }
}

public enum StemDirection: Sendable, Equatable {
    case up, down

    /// Standard engraving rule: below the middle line the stem goes up; on or above it, down.
    public init(staffPosition: Int) {
        self = staffPosition < 4 ? .up : .down
    }
}
