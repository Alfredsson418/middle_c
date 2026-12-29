import MiddleCCore
import SwiftUI

/// Shown for a moment, in the sidebar or in a corner of the page. It takes no clicks, so it's never in the way.
struct MilestoneNotice: View {
    @Environment(MilestoneController.self) private var milestones

    var body: some View {
        if let milestone = milestones.notice {
            MilestoneCard(milestone: milestone)
                .padding(10)
                .allowsHitTesting(false)
                .transition(.opacity)
        }
    }
}

struct MilestoneCard: View {
    let milestone: Milestone

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: milestone.symbol).font(.title2).foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 0) {
                Text("Milestone").font(.caption).foregroundStyle(.secondary)
                Text(milestone.title).font(.headline).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .frame(maxWidth: 230)
        .background(.regularMaterial, in: .rect(cornerRadius: 10))
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(.separator) }
        .accessibilityElement(children: .combine)
    }
}

/// The collection on the Progress page: the latest ones and what could come next, or all of them.
struct MilestoneSection: View {
    let book: StatsBook
    let instrument: Instrument
    @State var showsAll = false
    @Environment(\.calendar) private var calendar

    /// Two rows of the narrowest window.
    private static let latest = 3, next = 3

    var body: some View {
        let (reached, ahead) = book.milestones(on: instrument)
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Milestones").font(.headline)
                Text(reached.isEmpty ? "None yet" : "\(reached.count) so far").foregroundStyle(.secondary)
                Spacer()
                Button(showsAll ? "Show Fewer" : "Show All") { withAnimation { showsAll.toggle() } }
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 12)], spacing: 12) {
                ForEach(showsAll ? reached : Array(reached.prefix(Self.latest)), id: \.milestone.id) { milestone, day in
                    MilestoneCell(milestone: milestone, isReached: true, detail: day.flatMap(date).map { "Reached \($0)" } ?? "Reached")
                }
                ForEach(showsAll ? ahead : book.nextMilestones(on: instrument, Self.next)) { milestone in
                    MilestoneCell(milestone: milestone, isReached: false, detail: milestone.detail, count: milestone.count(in: book))
                }
            }
            Text("They’re kept once you’ve reached them, and come in any order.").font(.caption).foregroundStyle(.secondary)
        }
    }

    private func date(_ day: PracticeDay) -> String? {
        let parts = day.id.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        return gregorian.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12))?
            .formatted(.dateTime.day().month(.abbreviated).year())
    }
}

private struct MilestoneCell: View {
    let milestone: Milestone
    let isReached: Bool
    let detail: String
    var count: Milestone.Count?

    var body: some View {
        GroupBox {
            HStack(spacing: 10) {
                Image(systemName: milestone.symbol)
                    .font(.title2)
                    .foregroundStyle(isReached ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                    .frame(width: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(milestone.title).fontWeight(.semibold).foregroundStyle(isReached ? .primary : .secondary).lineLimit(1)
                    Text(detail).font(.caption).foregroundStyle(.secondary).lineLimit(2, reservesSpace: true)
                    if let count, count.done > 0 {
                        ProgressView(value: count.share) { EmptyView() } currentValueLabel: { Text("\(count.done.formatted()) of \(count.total.formatted())") }
                            .controlSize(.small)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(4)
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .help(milestone.detail)
        .accessibilityElement(children: .combine)
        .accessibilityValue(isReached ? "Reached" : "Not reached yet")
    }
}
