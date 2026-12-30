import Charts
import MiddleCCore
import SwiftUI

/// How strong a song was, once through: the top line and the rest, with the signs on the page over them, and in words.
struct SongTouchView: View {
    let touch: SongTouch
    let score: Score

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("How Strong It Was").font(.headline)
            chart.frame(height: 150)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(touch.comments, id: \.text) { comment in
                    Label {
                        Text(comment.text).fixedSize(horizontal: false, vertical: true)
                    } icon: {
                        Image(systemName: comment.isGood ? "checkmark.circle" : "lightbulb").foregroundStyle(comment.isGood ? AnyShapeStyle(.green) : AnyShapeStyle(.orange))
                    }
                }
            }
            Text("Measured on your own range from soft to strong, which you set up in Loud and Soft.").font(.callout).foregroundStyle(.secondary)
        }
    }

    private var bars: ClosedRange<Double> {
        let places = touch.notes.map { score.position(ofTick: $0.tick) }
        return (places.min() ?? 0).rounded(.down)...((places.max() ?? 0).rounded(.down) + 1)
    }

    private var chart: some View {
        let top = touch.line(top: true, in: score), rest = touch.line(top: false, in: score), offset = Double(score.number(ofBar: 0))
        let range = bars
        let signs: [(place: Double, text: String)] = score.dynamics.compactMap { mark in
            let place = score.position(ofTick: mark.tick)
            guard range.contains(place), case .level(let level) = mark.kind else { return nil }
            return (place, level.rawValue)
        }
        return Chart {
            ForEach(rest, id: \.bar) { LineMark(x: .value("Bar", $0.bar + offset), y: .value("Strength", $0.level), series: .value("Notes", "The rest")) }
                .foregroundStyle(by: .value("Notes", "The rest"))
            ForEach(top, id: \.bar) { LineMark(x: .value("Bar", $0.bar + offset), y: .value("Strength", $0.level), series: .value("Notes", "Top line")) }
                .foregroundStyle(by: .value("Notes", "Top line"))
                .lineStyle(StrokeStyle(lineWidth: 3))
            ForEach(signs, id: \.place) { sign in
                PointMark(x: .value("Bar", sign.place + offset), y: .value("Strength", 1.12)).opacity(0)
                    .annotation(position: .overlay) { Text(sign.text).font(.system(size: 15, weight: .bold, design: .serif)).italic() }
            }
        }
        .chartForegroundStyleScale(["Top line": AnyShapeStyle(.tint), "The rest": AnyShapeStyle(.secondary)])
        .chartXScale(domain: (range.lowerBound + offset)...(range.upperBound + offset))
        .chartYScale(domain: 0...(signs.isEmpty ? 1 : 1.2))
        .chartYAxis {
            AxisMarks(values: [0.0, 1.0]) { value in
                AxisGridLine()
                AxisValueLabel(value.as(Double.self) == 0 ? "Soft" : "Strong")
            }
        }
        .chartXAxisLabel("Bar")
        .accessibilityLabel("How strong each bar was")
    }
}
