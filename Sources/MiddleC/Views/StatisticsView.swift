import AppKit
import MiddleCCore
import SwiftUI

/// Session numbers plus a mastery heatmap per clef, with a list view of the same data.
struct StatisticsView: View {
    enum Mode: String, CaseIterable { case heatmap = "Heatmap", list = "List" }

    @Environment(StatsController.self) private var stats
    @Environment(SettingsStore.self) private var settings
    @Environment(QuizController.self) private var quiz
    @State private var mode: Mode = .heatmap
    /// Clicking cells adds or removes them from the custom pick.
    @State private var picking = false

    private var grids: [HeatmapGrid] {
        let value = settings.value
        return Clef.allCases.map { clef in
            HeatmapGrid(clef: clef, range: value.range(for: clef), includeAccidentals: value.includeAccidentals,
                        includeRareSpellings: value.includeRareSpellings)
        }
    }

    var body: some View {
        Group {
            switch mode {
            case .heatmap:
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        if picking {
                            PickingBar(weakItems: weakItems)
                        } else {
                            SessionSummary(session: quiz.session, lifetimeAttempts: lifetimeAttempts)
                        }
                        ForEach(grids, id: \.clef) { grid in heatmap(grid) }
                        MasteryLegend()
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            case .list:
                NoteStatsTable(items: grids.flatMap(\.items), book: stats.book, naming: settings.value.octaveNaming)
            }
        }
        .navigationTitle("Note Identification")
        .navigationSubtitle("Statistics")
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("View", selection: $mode) {
                    ForEach(Mode.allCases, id: \.self) { Text($0.rawValue) }
                }
                .pickerStyle(.segmented)
                .fixedSize()
            }
            ToolbarItem {
                Toggle("Choose Notes", systemImage: "checklist", isOn: $picking)
                    .disabled(mode != .heatmap)
                    .help("Click notes in the heatmap to practise only those")
            }
        }
        .onChange(of: mode) { if mode != .heatmap { picking = false } }
    }

    private func heatmap(_ grid: HeatmapGrid) -> some View {
        let value = settings.value
        let picked: Set<PracticeItem>? = showsPick && !value.customNotes.isEmpty ? value.customNotes : nil
        var onToggle: ((PracticeItem) -> Void)?
        if picking { onToggle = { item in toggle(item) } }
        return HeatmapSection(grid: grid, book: stats.book, naming: value.octaveNaming,
                              isPractised: value.clefSetting.clefs.contains(grid.clef),
                              picked: picked, onToggle: onToggle)
    }

    private var lifetimeAttempts: Int {
        stats.book.entries.filter { $0.key.hasPrefix(PracticeItem.statsPrefix) }.values.reduce(0) { $0 + $1.attempts }
    }

    /// Show the pick while editing it, and whenever it's what Practice draws from.
    private var showsPick: Bool { picking || settings.value.noteSet == .custom }

    /// Attempted notes rated "Needs work" or "Shaky", on the clefs being practised.
    private var weakItems: [PracticeItem] {
        let clefs = settings.value.clefSetting.clefs
        return grids.filter { clefs.contains($0.clef) }.flatMap(\.items).filter { item in
            Mastery.score(stats.book[item]).map { Mastery.tier(for: $0) <= 1 } ?? false
        }
    }

    /// Editing the pick switches Practice to it: that's why you'd edit it.
    private func toggle(_ item: PracticeItem) {
        if settings.value.customNotes.contains(item) {
            settings.value.customNotes.remove(item)
        } else {
            settings.value.customNotes.insert(item)
        }
        settings.value.noteSet = .custom
    }
}

/// Replaces the session tiles while choosing notes.
private struct PickingBar: View {
    let weakItems: [PracticeItem]
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        let count = settings.value.customNotes.count
        GroupBox {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Choose Notes to Practise").font(.headline)
                    Text(count == 0 ? "Click notes below. Practice then asks only those."
                                    : "\(count) \(count == 1 ? "note" : "notes") picked. Practice asks only these.")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Add Weak Notes") {
                    settings.value.customNotes.formUnion(weakItems)
                    settings.value.noteSet = .custom
                }
                .disabled(weakItems.allSatisfy { settings.value.customNotes.contains($0) })
                .help("Add every note rated Needs work or Shaky")
                Button("Clear") { settings.value.customNotes.removeAll() }
                    .disabled(count == 0)
            }
            .padding(4)
        }
    }
}

// MARK: - Session tiles

struct SessionSummary<Item: QuizItem>: View {
    let session: Quiz<Item>
    let lifetimeAttempts: Int
    var timeTitle = "Average Time"

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("This Session").font(.headline)
            HStack(spacing: 12) {
                StatTile(title: "Accuracy",
                         value: session.accuracy.map { $0.formatted(.percent.precision(.fractionLength(0))) } ?? "—",
                         detail: session.attempts.isEmpty ? "No answers yet" : "\(session.correctCount) of \(session.attempts.count) correct")
                StatTile(title: timeTitle,
                         value: session.averageCorrectResponseTime.map(SessionSummaryFormat.seconds) ?? "—",
                         detail: "Correct answers only")
                StatTile(title: "Answered", value: "\(session.attempts.count)",
                         detail: "\(lifetimeAttempts.formatted()) all time")
            }
        }
    }

}

enum SessionSummaryFormat {
    static func seconds(_ duration: Duration) -> String {
        duration.seconds.formatted(.number.precision(.fractionLength(1))) + " s"
    }
}

struct StatTile: View {
    let title: String
    let value: String
    let detail: String

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline).foregroundStyle(.secondary)
                Text(value)
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(4)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Heatmap

/// One clef's grid. Drawn on the text-background surface: the colour ramps were checked for contrast
/// against exactly that surface (white / #1e1e1e).
struct HeatmapSection: View {
    let grid: HeatmapGrid
    let book: StatsBook
    let naming: OctaveNaming
    var isPractised = true
    /// The custom pick to mark, or nil to mark nothing.
    var picked: Set<PracticeItem>? = nil
    /// When set, cells are buttons that toggle their note in the pick.
    var onToggle: ((PracticeItem) -> Void)? = nil
    /// Off for snapshots: ImageRenderer doesn't draw ScrollView content.
    var scrollable = true

    private let cell: CGFloat = 42

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(grid.clef.title).font(.headline)
                if let low = grid.columns.first, let high = grid.columns.last {
                    Text("\(low.name(naming))–\(high.name(naming))").foregroundStyle(.secondary)
                }
                if !isPractised {
                    Text("Not in current practice").font(.caption).foregroundStyle(.tertiary)
                }
            }
            horizontalScroll {
                Grid(horizontalSpacing: 2, verticalSpacing: 2) {
                    ForEach(Array(grid.rows.enumerated()), id: \.offset) { rowIndex, accidental in
                        GridRow {
                            Text(accidental == .natural ? "♮" : accidental.symbol)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .frame(width: 18)
                                .accessibilityHidden(true)
                            ForEach(Array(grid.cells[rowIndex].enumerated()), id: \.offset) { _, item in
                                if let item {
                                    heatmapCell(for: item)
                                        .frame(width: cell, height: cell)
                                } else {
                                    Color.clear.frame(width: cell, height: cell)
                                }
                            }
                        }
                    }
                }
                .padding(12)
            }
            .background(Color(nsColor: .textBackgroundColor), in: .rect(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.separator))
        }
    }

    private func heatmapCell(for item: PracticeItem) -> HeatmapCell {
        let label = item.pitch.name(naming)
        var action: (() -> Void)?
        if let onToggle { action = { onToggle(item) } }
        return HeatmapCell(label: label, stats: book[item], name: "\(label), \(item.clef.title.lowercased()) clef",
                           isPicked: picked?.contains(item), onToggle: action)
    }

    @ViewBuilder
    private func horizontalScroll(@ViewBuilder _ content: () -> some View) -> some View {
        if scrollable {
            ScrollView(.horizontal) { content() }
        } else {
            content().frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

/// One heatmap cell: a note's mastery as a fill, with its name and accuracy. Shared by every mode's heatmap.
struct HeatmapCell: View {
    let label: String
    let stats: NoteStats?
    /// Full name for help and VoiceOver, e.g. "C♯3, bass clef".
    let name: String
    /// nil when no pick is shown.
    var isPicked: Bool? = nil
    var measure = Mastery.Measure.responseTime
    var onToggle: (() -> Void)? = nil
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if let onToggle {
            Button(action: onToggle) { content }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isPicked == true ? .isSelected : [])
        } else {
            content
        }
    }

    @ViewBuilder private var content: some View {
        let score = Mastery.score(stats, measure: measure)
        let tier = score.map(Mastery.tier(for:))
        let shape = RoundedRectangle(cornerRadius: 4)
        VStack(spacing: 1) {
            if !label.isEmpty {
                Text(label)
                    .font(.system(size: 11, weight: .semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Text(stats?.accuracy.map { $0.formatted(.percent.precision(.fractionLength(0))) } ?? "—")
                .font(.system(size: label.isEmpty ? 11 : 9))
                .opacity(0.85)
                .monospacedDigit()
        }
        .foregroundStyle(tier.map { MasteryPalette.text(tier: $0, scheme: scheme) } ?? Color.secondary)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            if let tier {
                shape.fill(MasteryPalette.fill(tier: tier, scheme: scheme))
            } else {
                // Never practised: no fill, dashed outline, so "no data" can't be mistaken for "low".
                shape.strokeBorder(.separator, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
            }
        }
        // Unpicked notes recede; picked ones get an outline and a check, which read on every tier's fill.
        .opacity(isPicked == false ? 0.35 : 1)
        .overlay {
            if isPicked == true { shape.strokeBorder(.primary, lineWidth: 2) }
        }
        .overlay(alignment: .topTrailing) {
            if isPicked == true {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 13))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, Color.accentColor)
                    .background(Circle().fill(Color(nsColor: .textBackgroundColor)).padding(1))
                    .offset(x: 5, y: -5)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(shape)
        .help(description(tier: tier))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(description(tier: tier))
    }

    private func description(tier: Int?) -> String {
        guard let stats, let accuracy = stats.accuracy, let tier else { return "\(name): not practised yet" }
        var parts = [name,
                     "\(stats.correct) of \(stats.attempts) correct (\(accuracy.formatted(.percent.precision(.fractionLength(0)))))"]
        if let time = stats.averageResponseTime {
            let average = switch measure {
            case .beatDistance: "\(Int((time * 1000).rounded())) ms off the beat on average"
            case .unevenness: "notes \(time.formatted(.percent.precision(.fractionLength(0)))) off a steady pace on average"
            case .none: "at any speed"
            case .responseTime: "average \(time.formatted(.number.precision(.fractionLength(1)))) s"
            }
            parts.append(average)
        }
        if let seen = stats.lastSeen {
            parts.append("last practised \(seen.formatted(.relative(presentation: .named)))")
        }
        parts.append(Mastery.tierNames[tier])
        return parts.joined(separator: " · ")
    }
}

/// Single-hue (blue) ordinal ramp, five tiers, light to dark for increasing mastery. Dark mode uses its own
/// steps (low = darkest, receding into the dark surface), not an inversion. Values from the dataviz reference
/// sequential ramp; checked for ≥2:1 contrast of the faintest tier against the surface, and for adjacent-step
/// separation under normal, protan and deutan vision.
enum MasteryPalette {
    private static let light: [UInt32] = [0x84B9F3, 0x519CED, 0x257DE0, 0x1B64BE, 0x0E3D7E]
    private static let dark: [UInt32] = [0x1757AC, 0x2370CD, 0x338CED, 0x6AABF1, 0xB6D5F8]

    static func fill(tier: Int, scheme: ColorScheme) -> Color {
        let hex = (scheme == .dark ? dark : light)[tier]
        return Color(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
                     blue: Double(hex & 0xFF) / 255)
    }

    /// Label colour with at least 4:1 contrast on each tier (measured).
    static func text(tier: Int, scheme: ColorScheme) -> Color {
        switch scheme {
        case .dark: tier <= 1 ? .white : .black
        default: tier <= 2 ? .black : .white
        }
    }
}

struct MasteryLegend: View {
    var explanation = "Mastery combines accuracy (70%) and speed (30%); answers under \(Mastery.fluentTime.formatted()) s count as fluent. Each cell shows the note and its accuracy; hover for details."
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 16) {
                HStack(spacing: 2) {
                    ForEach(0..<Mastery.tierCount, id: \.self) { tier in
                        VStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(MasteryPalette.fill(tier: tier, scheme: scheme))
                                .frame(width: 64, height: 12)
                            Text(Mastery.tierNames[tier]).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                }
                VStack(spacing: 4) {
                    RoundedRectangle(cornerRadius: 3)
                        .strokeBorder(.separator, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                        .frame(width: 64, height: 12)
                    Text("Not practised").font(.caption2).foregroundStyle(.secondary)
                }
            }
            Text(explanation)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - List view

private struct NoteStatsTable: View {
    struct Row: Identifiable {
        let id: String
        let name: String
        let clef: String
        /// Sort keys: optionals become sentinels so every column is sortable.
        let order: Int
        let attempts: Int
        let accuracy: Double
        let time: Double
        let mastery: Double
        let lastSeen: Date
        let accuracyText: String
        let timeText: String
        let masteryText: String
        let lastSeenText: String
    }

    let items: [PracticeItem]
    let book: StatsBook
    let naming: OctaveNaming
    @State private var sortOrder = [KeyPathComparator(\Row.order)]

    private var rows: [Row] {
        items.map { item in
            let stats = book[item]
            let score = Mastery.score(stats)
            return Row(
                id: item.id,
                name: item.pitch.name(naming),
                clef: item.clef.title,
                order: (item.clef == .treble ? 0 : 1000) + item.pitch.diatonicIndex * 3 + item.pitch.accidental.rawValue + 1,
                attempts: stats?.attempts ?? 0,
                accuracy: stats?.accuracy ?? -1,
                time: stats?.averageResponseTime ?? .infinity,
                mastery: score ?? -1,
                lastSeen: stats?.lastSeen ?? .distantPast,
                accuracyText: stats?.accuracy.map { $0.formatted(.percent.precision(.fractionLength(0))) } ?? "—",
                timeText: stats?.averageResponseTime.map { "\($0.formatted(.number.precision(.fractionLength(1)))) s" } ?? "—",
                masteryText: score.map { Mastery.tierNames[Mastery.tier(for: $0)] } ?? "Not practised",
                lastSeenText: stats?.lastSeen.map { $0.formatted(.relative(presentation: .named)) } ?? "—"
            )
        }
        .sorted(using: sortOrder)
    }

    var body: some View {
        Table(rows, sortOrder: $sortOrder) {
            TableColumn("Note", value: \.order) { Text($0.name) }
            TableColumn("Clef", value: \.clef)
            TableColumn("Attempts", value: \.attempts) { Text("\($0.attempts)").monospacedDigit() }
            TableColumn("Accuracy", value: \.accuracy) { Text($0.accuracyText).monospacedDigit() }
            TableColumn("Avg Time", value: \.time) { Text($0.timeText).monospacedDigit() }
            TableColumn("Mastery", value: \.mastery) { Text($0.masteryText) }
            TableColumn("Last Practised", value: \.lastSeen) { Text($0.lastSeenText) }
        }
    }
}
