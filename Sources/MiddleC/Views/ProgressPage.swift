import AppKit
import Charts
import MiddleCCore
import SwiftUI
import UniformTypeIdentifiers

/// Every mode's practice over time: how much, how well, and how far each has come.
struct ProgressPage: View {
    @Environment(StatsController.self) private var stats
    @SceneStorage("progressPeriod") private var period: TrendPeriod = .month
    /// Empty for every mode.
    @SceneStorage("progressMode") private var savedMode = ""
    @Environment(SettingsStore.self) private var settings

    /// One that belongs to the other instrument is as good as none.
    private var mode: Binding<String> {
        Binding { Instrument(mode: savedMode) == settings.value.instrument ? savedMode : "" } set: { savedMode = $0 }
    }

    var body: some View {
        TimelineView(.everyMinute) { context in
            ScrollView {
                ProgressContent(book: stats.book, instrument: settings.value.instrument, period: period, mode: mode, today: context.date)
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .navigationTitle("Progress")
        .navigationSubtitle(mode.wrappedValue.isEmpty ? "All Modes" : PracticeMode.title(of: mode.wrappedValue))
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("Period", selection: $period) {
                    ForEach(TrendPeriod.allCases, id: \.self) { Text($0.title) }
                }
                .pickerStyle(.segmented)
                .fixedSize()
            }
            ToolbarItem {
                Picker("Mode", selection: mode) {
                    Text("All Modes").tag("")
                    Divider()
                    ForEach(PracticeMode.practised(on: settings.value.instrument)) { Text($0.title).tag($0.id) }
                }
                .help("Show one mode or all of them")
            }
            ToolbarItem {
                Menu("Export", systemImage: "square.and.arrow.up") { StatsExportButtons(stats: stats) }
                    .help("Save your statistics as a file for a spreadsheet or another app")
            }
        }
    }
}

struct ProgressContent: View {
    let book: StatsBook
    let instrument: Instrument
    let period: TrendPeriod
    @Binding var mode: String
    let today: Date

    @Environment(\.calendar) private var calendar

    var body: some View {
        let trend = mode.isEmpty ? PracticeTrend(book.history, period: period, instrument: instrument, today: today, calendar: calendar)
            : PracticeTrend(book.history, period: period, mode: mode, today: today, calendar: calendar)
        VStack(alignment: .leading, spacing: 28) {
            HStack(spacing: 12) {
                StatTile(title: "Practice Time", value: PracticeTime.short(trend.total.seconds), detail: timeDetail(trend))
                StatTile(title: "Days Practised", value: "\(trend.daysPractised)",
                         detail: "\(trend.total.answers.formatted()) \(trend.total.answers == 1 ? "answer" : "answers")")
                StatTile(title: "Accuracy", value: trend.total.accuracy.map { $0.formatted(.percent.precision(.fractionLength(0))) } ?? "—",
                         detail: accuracyDetail(trend))
            }
            if mode.isEmpty { MilestoneSection(book: book, instrument: instrument) }
            TimeChart(trend: trend, period: period)
            AccuracyChart(trend: trend, period: period)
            ModeTable(book: book, instrument: instrument, period: period, selected: $mode, today: today)
        }
    }

    private func timeDetail(_ trend: PracticeTrend) -> String {
        let change = trend.total.seconds - trend.before.seconds
        guard trend.before.seconds > 0 else { return "Nothing before that to compare with" }
        if abs(change) < 60 { return "Same as the period before" }
        return "\(PracticeTime.short(abs(change))) \(change > 0 ? "more" : "less") than the period before"
    }

    private func accuracyDetail(_ trend: PracticeTrend) -> String {
        guard let now = trend.total.accuracy else { return "No results in this period" }
        guard let before = trend.before.accuracy else { return "Right on the first try" }
        let points = Int((now * 100).rounded()) - Int((before * 100).rounded())
        if points == 0 { return "Same as the period before" }
        return "\(abs(points)) \(abs(points) == 1 ? "point" : "points") \(points > 0 ? "up" : "down") from the period before"
    }
}

// MARK: - Charts

/// One hue throughout, as each chart shows one thing.
private struct TrendColor {
    static func color(_ scheme: ColorScheme) -> Color { MasteryPalette.fill(tier: 2, scheme: scheme) }
}

private extension TrendPeriod {
    var stepName: String {
        switch self {
        case .month: "day"
        case .quarter: "week"
        case .year: "month"
        }
    }
}

private extension PracticeTrend.Step {
    /// "Mon 5 May", "5–11 May", "May 2026".
    func title(_ period: TrendPeriod) -> String {
        switch period {
        case .month: start.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
        case .quarter: (start..<end.addingTimeInterval(-3600)).formatted(.interval.day().month(.abbreviated))
        case .year: start.formatted(.dateTime.month(.wide).year())
        }
    }
}

private struct TimeChart: View {
    let trend: PracticeTrend
    let period: TrendPeriod
    @State private var selection: Date?
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let selected = trend.steps.step(at: selection)
        VStack(alignment: .leading, spacing: 10) {
            Text("Practice Time").font(.headline)
            Chart {
                ForEach(trend.steps) { step in
                    BarMark(x: .value("Date", step.start, unit: period.component), y: .value("Minutes", step.activity.seconds / 60),
                            width: .ratio(0.7))
                        .foregroundStyle(TrendColor.color(scheme))
                        .opacity(selected == nil || selected == step ? 1 : 0.4)
                        .cornerRadius(3)
                        .accessibilityLabel(step.title(period))
                        .accessibilityValue(PracticeTime.short(step.activity.seconds))
                }
                if let selected {
                    TrendCallout(step: selected, period: period, value: PracticeTime.short(selected.activity.seconds),
                                 detail: "\(selected.activity.answers) \(selected.activity.answers == 1 ? "answer" : "answers")")
                }
            }
            .chartXSelection(value: $selection)
            .chartXScale(domain: trend.steps[0].start...trend.steps[trend.steps.count - 1].end)
            // Room for a few minutes, so an empty chart still has a scale.
            .chartYScale(domain: 0...max(5, (trend.steps.map(\.activity.seconds).max() ?? 0) / 60 * 1.05))
            .chartXAxis { trendAxis(period) }
            .chartYAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine()
                    AxisValueLabel { if let minutes = value.as(Double.self) { Text("\(Int(minutes)) min") } }
                }
            }
            .frame(height: 170)
        }
    }
}

private struct AccuracyChart: View {
    /// Fewer answers than this say too little: one miss would send the line to 0%.
    private static let fewest = 5

    let trend: PracticeTrend
    let period: TrendPeriod
    @State private var selection: Date?
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let steps = trend.steps.filter { $0.activity.judged >= Self.fewest }
        let hidesSome = trend.steps.contains { (1..<Self.fewest).contains($0.activity.judged) }
        let selected = steps.step(at: selection)
        VStack(alignment: .leading, spacing: 10) {
            Text("Accuracy").font(.headline)
            if steps.isEmpty {
                Text("Your accuracy over time shows up here as you practise.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 120)
            } else {
                Chart {
                    ForEach(steps) { step in
                        LineMark(x: .value("Date", step.start, unit: period.component), y: .value("Accuracy", step.activity.accuracy ?? 0))
                            .lineStyle(StrokeStyle(lineWidth: 2))
                            .foregroundStyle(TrendColor.color(scheme))
                            .accessibilityHidden(true)
                        PointMark(x: .value("Date", step.start, unit: period.component), y: .value("Accuracy", step.activity.accuracy ?? 0))
                            .symbolSize(selected == step ? 110 : 50)
                            .foregroundStyle(TrendColor.color(scheme))
                            .accessibilityLabel(step.title(period))
                            .accessibilityValue(Self.percent(step))
                    }
                    if let selected {
                        TrendCallout(step: selected, period: period, value: Self.percent(selected),
                                     detail: "\(selected.activity.correct) of \(selected.activity.judged) right")
                    }
                }
                .chartXSelection(value: $selection)
                .chartXScale(domain: trend.steps[0].start...trend.steps[trend.steps.count - 1].end)
                .chartYScale(domain: 0...1)
                .chartXAxis { trendAxis(period) }
                .chartYAxis {
                    AxisMarks(values: [0, 0.5, 1]) { value in
                        AxisGridLine()
                        AxisValueLabel { if let share = value.as(Double.self) { Text(share, format: .percent) } }
                    }
                }
                .frame(height: 150)
            }
            if hidesSome, !steps.isEmpty {
                Text("Only with at least \(Self.fewest) answers in a \(period.stepName).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if trend.total.judged < trend.total.answers {
                Text("Results have been kept per day since this page was added. Practice from before that has no accuracy here.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private static func percent(_ step: PracticeTrend.Step) -> String {
        (step.activity.accuracy ?? 0).formatted(.percent.precision(.fractionLength(0)))
    }
}

private extension [PracticeTrend.Step] {
    func step(at date: Date?) -> PracticeTrend.Step? {
        date.flatMap { date in first { $0.start <= date && date < $0.end } }
    }
}

/// The step under the pointer.
private struct TrendCallout: ChartContent {
    let step: PracticeTrend.Step
    let period: TrendPeriod
    let value: String
    let detail: String

    var body: some ChartContent {
        RuleMark(x: .value("Date", step.start, unit: period.component))
            .foregroundStyle(.secondary.opacity(0.4))
            .lineStyle(StrokeStyle(lineWidth: 1))
            .annotation(position: .top, spacing: 0, overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(step.title(period)).font(.caption).foregroundStyle(.secondary)
                    Text(value).font(.callout.weight(.semibold))
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                }
                .padding(8)
                .background(.regularMaterial, in: .rect(cornerRadius: 6))
            }
            .accessibilityHidden(true)
    }
}

@AxisContentBuilder @MainActor
private func trendAxis(_ period: TrendPeriod) -> some AxisContent {
    switch period {
    case .month:
        AxisMarks(values: .stride(by: .day, count: 7)) { _ in
            AxisGridLine()
            AxisValueLabel(format: .dateTime.day().month(.abbreviated))
        }
    case .quarter, .year:
        AxisMarks(values: .stride(by: .month)) { _ in
            AxisGridLine()
            AxisValueLabel(format: .dateTime.month(.abbreviated))
        }
    }
}

// MARK: - Modes

/// A row per mode; click one to see only its charts.
private struct ModeTable: View {
    let book: StatsBook
    let instrument: Instrument
    let period: TrendPeriod
    @Binding var selected: String
    let today: Date

    @Environment(\.calendar) private var calendar

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Modes").font(.headline)
            GroupBox {
                Grid(alignment: .trailing, horizontalSpacing: 20, verticalSpacing: 0) {
                    GridRow {
                        Text("Mode").gridColumnAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                        Text("Time")
                        Text("Answers")
                        Text("Accuracy")
                        Text("Solid")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 4)
                    ForEach(PracticeMode.practised(on: instrument)) { mode in
                        Divider()
                        row(mode)
                    }
                }
                .padding(.horizontal, 6)
            }
            Text("Solid counts the notes, chords or other items rated Solid or Mastered, of those you’ve practised at any time. The other columns are for the period above.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func row(_ mode: PracticeMode) -> some View {
        let total = PracticeTrend(book.history, period: period, mode: mode.id, today: today, calendar: calendar).total
        let standing = ModeStanding(book, mode: mode.id)
        let isSelected = selected == mode.id
        return GridRow {
            Button { selected = isSelected ? "" : mode.id } label: {
                Label { Text(mode.title) } icon: { Image(systemName: isSelected ? "checkmark" : mode.symbol).frame(width: 20) }
                    .fontWeight(isSelected ? .semibold : .regular)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .help(isSelected ? "Show all modes" : "Show only \(mode.title)")
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            Text(total.answers == 0 ? "—" : PracticeTime.short(total.seconds))
            Text(total.answers == 0 ? "—" : total.answers.formatted())
            Text(total.accuracy.map { $0.formatted(.percent.precision(.fractionLength(0))) } ?? "—")
            Text(standing.seen == 0 ? "—" : "\(standing.solid) of \(standing.seen)")
        }
        .monospacedDigit()
        .padding(.vertical, 6)
    }
}

// MARK: - Export

/// The kinds of export, in the page's toolbar and in File → Export Statistics.
struct StatsExportButtons: View {
    let stats: StatsController

    var body: some View {
        ForEach(StatsExport.allCases, id: \.self) { kind in
            Button(kind.title) { save(kind) }
        }
        .disabled(stats.book.entries.isEmpty && stats.book.history.days.isEmpty)
    }

    private func save(_ kind: StatsExport) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(kind.fileName) \(PracticeDay(.now, calendar: .current).id)"
        if let type = UTType(filenameExtension: kind.fileExtension) { panel.allowedContentTypes = [type] }
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try kind.data(from: stats.book).write(to: url, options: .atomic) } catch { NSAlert(error: error).runModal() }
    }
}

private extension StatsExport {
    var title: String {
        switch self {
        case .days: "Practice per Day (CSV)…"
        case .items: "Results per Item (CSV)…"
        case .everything: "Everything (JSON)…"
        }
    }

    var fileName: String {
        switch self {
        case .days: "Middle C Practice"
        case .items: "Middle C Results"
        case .everything: "Middle C Statistics"
        }
    }
}
