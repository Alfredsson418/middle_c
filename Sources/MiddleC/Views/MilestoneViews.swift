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
            MilestoneBadge(milestone: milestone)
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

/// A shape and a colour for each level, filled once it's reached: a blue circle, a purple hexagon, a golden seal.
struct MilestoneBadge: View {
    let milestone: Milestone
    var isReached = true

    var body: some View {
        ZStack {
            Image(systemName: isReached ? "\(shape).fill" : shape)
                .resizable()
                .scaledToFit()
                .fontWeight(.ultraLight)
                .foregroundStyle(isReached ? AnyShapeStyle(color.gradient) : AnyShapeStyle(color.opacity(0.6)))
            Group {
                if let letters = milestone.letters {
                    Text(letters).font(.system(size: letters.count > 1 ? 15 : 18, weight: .bold, design: .rounded))
                } else {
                    Image(systemName: milestone.symbol).resizable().scaledToFit().frame(width: 20, height: 18)
                }
            }
            .foregroundStyle(isReached ? AnyShapeStyle(ink) : AnyShapeStyle(.secondary))
        }
        .frame(width: 42, height: 42)
        .accessibilityHidden(true)
    }

    private var shape: String {
        switch milestone.level {
        case .starting: "circle"
        case .further: "hexagon"
        case .mastery: "seal"
        }
    }

    private var color: Color {
        switch milestone.level {
        case .starting: .blue
        case .further: .purple
        case .mastery: .yellow
        }
    }

    /// White is hard to see on yellow.
    private var ink: Color { milestone.level == .mastery ? .black.opacity(0.75) : .white }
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
            if showsAll {
                ForEach(Milestone.Level.allCases, id: \.self) { level in
                    let done = reached.filter { $0.milestone.level == level }, rest = ahead.filter { $0.level == level }
                    HStack(alignment: .firstTextBaseline) {
                        Text(level.title).font(.subheadline.weight(.semibold))
                        Text("\(done.count) of \(done.count + rest.count)").font(.subheadline).foregroundStyle(.secondary)
                    }
                    .padding(.top, 8)
                    grid(done, rest)
                }
            } else {
                grid(Array(reached.prefix(Self.latest)), book.nextMilestones(on: instrument, Self.next))
            }
            Text("They’re kept once you’ve reached them, and come in any order.").font(.caption).foregroundStyle(.secondary)
        }
    }

    private func grid(_ reached: [(milestone: Milestone, day: PracticeDay?)], _ ahead: [Milestone]) -> some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 200), spacing: 12)], spacing: 12) {
            ForEach(reached, id: \.milestone.id) { milestone, day in
                MilestoneCell(milestone: milestone, isReached: true, detail: day.flatMap(date).map { "Reached \($0)" } ?? "Reached")
            }
            ForEach(ahead) { milestone in
                MilestoneCell(milestone: milestone, isReached: false, detail: milestone.detail, count: milestone.count(in: book))
            }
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
                MilestoneBadge(milestone: milestone, isReached: isReached)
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
        .help("\(milestone.detail) (\(milestone.level.title))")
        .accessibilityElement(children: .combine)
        .accessibilityValue("\(milestone.level.title), \(isReached ? "reached" : "not reached yet")")
    }
}
