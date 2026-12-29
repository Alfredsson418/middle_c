import MiddleCCore
import SwiftUI

/// Today's session, and how much you've practised: today, lately, and a square for every day of the last year.
struct TodayView: View {
    @Environment(StatsController.self) private var stats
    @Environment(DailyController.self) private var daily
    @Environment(SettingsStore.self) private var settings
    @Environment(\.calendar) private var calendar
    var open: (SidebarItem) -> Void = { _ in }

    var body: some View {
        // Looks again every minute, so the page is right after midnight.
        TimelineView(.everyMinute) { context in
            ScrollView {
                VStack(spacing: 28) {
                    DailySessionCard()
                    if let lookBack = LookBack(stats.book, instrument: settings.value.instrument, modes: daily.modes, today: context.date, calendar: calendar) {
                        LookBackCard(lookBack: lookBack, pathStep: daily.pathStep.map { DailyBlock(step: $0, minutes: 0).title }, open: open)
                    }
                    TodayContent(history: stats.book.history, today: context.date)
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .onChange(of: PracticeDay(context.date, calendar: .current)) { daily.updatePlan() }
        }
        .navigationTitle("Today")
        .navigationSubtitle(Date.now.formatted(date: .complete, time: .omitted))
    }
}

struct TodayContent: View {
    let history: PracticeHistory
    let today: Date

    @Environment(\.calendar) private var calendar

    var body: some View {
        let activity = history.activity(on: PracticeDay(today, calendar: calendar))
        let streak = history.streak(today: today, calendar: calendar)
        VStack(alignment: .leading, spacing: 28) {
            HStack(spacing: 12) {
                StatTile(title: "Practised Today", value: activity?.answers == 0 ? "—" : PracticeTime.short(activity?.seconds ?? 0),
                         detail: Self.detail(activity))
                StatTile(title: "Days in a Row", value: "\(streak)",
                         detail: activity == nil && streak > 0 ? "Practise today to keep it going" : "Up to today")
                StatTile(title: "Last 30 Days",
                         value: "\(history.daysPractised(inLast: 30, today: today, calendar: calendar))",
                         detail: "Days with practice")
            }
            PracticeCalendarView(history: history, today: today)
        }
    }
}

extension TodayContent {
    private static func detail(_ activity: PracticeActivity?) -> String {
        guard let activity else { return "Nothing yet" }
        // The day the app started keeping times: known from last-seen dates only.
        guard activity.answers > 0 else { return "Practised, but not timed" }
        return "\(activity.answers.formatted()) \(activity.answers == 1 ? "answer" : "answers")"
    }
}

enum PracticeTime {
    /// "0 min", "<1 min", "12 min", "1 h 5 min".
    static func short(_ seconds: Double) -> String {
        if seconds > 0, seconds < 60 { return "<1 min" }
        return Duration.seconds((seconds / 60).rounded(.down) * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }
}

/// A square per day, a column per week, darker (lighter in dark mode) the longer you practised. As many weeks as fit,
/// up to a year.
struct PracticeCalendarView: View {
    let history: PracticeHistory
    let today: Date

    @Environment(\.calendar) private var calendar
    @Environment(\.colorScheme) private var scheme
    @State private var width: CGFloat = 700

    private static let cell: CGFloat = 11
    private static let gap: CGFloat = 3
    private static let labelWidth: CGFloat = 30
    private static var step: CGFloat { cell + gap }

    var body: some View {
        let weekCount = min(53, max(8, Int((width - Self.labelWidth) / Self.step)))
        let layout = PracticeCalendar(weekCount: weekCount, today: today, calendar: calendar)
        VStack(alignment: .leading, spacing: 10) {
            Text("Practice Calendar").font(.headline)
            VStack(alignment: .leading, spacing: 4) {
                months(layout)
                HStack(alignment: .top, spacing: 0) {
                    weekdays
                    HStack(spacing: Self.gap) {
                        ForEach(layout.weeks.indices, id: \.self) { column in
                            VStack(spacing: Self.gap) {
                                ForEach(0..<7, id: \.self) { row in square(layout.weeks[column][row]) }
                            }
                        }
                    }
                }
            }
            legend
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }

    private func months(_ layout: PracticeCalendar) -> some View {
        ZStack(alignment: .topLeading) {
            Color.clear.frame(height: 14)
            ForEach(layout.monthStarts, id: \.column) { month in
                // No room for a name in the last two columns.
                if month.column < layout.weeks.count - 2 {
                    Text(month.date, format: .dateTime.month(.abbreviated))
                        .fixedSize()
                        .offset(x: Self.labelWidth + CGFloat(month.column) * Self.step)
                }
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
    }

    /// Every other weekday, as there's only room for that.
    private var weekdays: some View {
        VStack(alignment: .leading, spacing: Self.gap) {
            ForEach(0..<7, id: \.self) { row in
                Text(row.isMultiple(of: 2) ? calendar.shortStandaloneWeekdaySymbols[(calendar.firstWeekday - 1 + row) % 7] : " ")
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
                    .frame(width: Self.labelWidth, height: Self.cell, alignment: .leading)
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder private func square(_ date: Date?) -> some View {
        if let date {
            let day = PracticeDay(date, calendar: calendar)
            let activity = history.activity(on: day)
            PracticeSquare(activity: activity, isToday: calendar.isDate(date, inSameDayAs: today))
                .frame(width: Self.cell, height: Self.cell)
                .help(description(of: day, date: date, activity: activity))
                .accessibilityElement()
                .accessibilityLabel(description(of: day, date: date, activity: activity))
                // Days off would be hundreds of stops for VoiceOver.
                .accessibilityHidden(activity == nil)
        } else {
            Color.clear.frame(width: Self.cell, height: Self.cell)
        }
    }

    private var legend: some View {
        HStack(spacing: 14) {
            legendItem("No practice", nil)
            ForEach(PracticeActivity.levelNames.indices, id: \.self) { level in
                legendItem(PracticeActivity.levelNames[level], Self.example(level: level))
            }
            if history.days.values.contains(where: { $0.values.reduce(PracticeActivity(), +) == PracticeActivity() }) {
                legendItem("Practised, time not kept", PracticeActivity())
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
    }

    private func legendItem(_ title: String, _ activity: PracticeActivity?) -> some View {
        HStack(spacing: 5) {
            PracticeSquare(activity: activity, isToday: false).frame(width: Self.cell, height: Self.cell)
            Text(title).fixedSize()
        }
    }

    private static func example(level: Int) -> PracticeActivity {
        var activity = PracticeActivity()
        activity.answers = 1
        activity.seconds = [60.0, 360, 900, 1800][level]
        return activity
    }

    /// The date, the total, then each mode, longest first.
    private func description(of day: PracticeDay, date: Date, activity: PracticeActivity?) -> String {
        let title = date.formatted(date: .complete, time: .omitted)
        guard let activity else { return "\(title)\nNo practice" }
        guard activity.answers > 0 else { return "\(title)\nPractised (time wasn’t kept yet)" }
        let modes = (history.days[day.id] ?? [:]).filter { $0.value.answers > 0 }.sorted { $0.value.seconds > $1.value.seconds }
        return (["\(title)", "\(PracticeTime.short(activity.seconds)), \(activity.answers) \(activity.answers == 1 ? "answer" : "answers")"]
            + modes.map { "\(PracticeMode.title(of: $0.key)): \(PracticeTime.short($0.value.seconds))" })
            .joined(separator: "\n")
    }
}

/// One day. Days known only from last-seen dates are outlined: practised, but not how long.
private struct PracticeSquare: View {
    let activity: PracticeActivity?
    let isToday: Bool
    @Environment(\.colorScheme) private var scheme

    /// Four of the heatmaps' five blues, skipping the middle one to keep the steps easy to tell apart.
    private static let tiers = [0, 1, 3, 4]

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 2.5)
        ZStack {
            if let activity, activity.answers > 0 {
                shape.fill(MasteryPalette.fill(tier: Self.tiers[activity.level], scheme: scheme))
            } else {
                shape.fill(.quaternary.opacity(0.6))
                if activity != nil { shape.strokeBorder(MasteryPalette.fill(tier: 2, scheme: scheme), lineWidth: 1.5) }
            }
        }
        .overlay { if isToday { shape.inset(by: -1.5).stroke(.primary, lineWidth: 1) } }
    }
}
