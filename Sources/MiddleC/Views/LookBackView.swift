import MiddleCCore
import SwiftUI

/// The week in a few lines, on the Today page.
struct LookBackCard: View {
    let lookBack: LookBack
    /// The learning path's next step, for those who are on one.
    var pathStep: String?
    let open: (SidebarItem) -> Void

    var body: some View {
        GroupBox {
            LookBackLines(lookBack: lookBack, pathStep: pathStep, open: open)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
        }
    }
}

struct LookBackLines: View {
    let lookBack: LookBack
    let pathStep: String?
    let open: (SidebarItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(lookBack.isLastWeek ? "Last Week" : "This Week So Far").font(.headline)
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 12, verticalSpacing: 10) {
                line("clock", practised, more)
                if !lookBack.learnt.isEmpty { line("checkmark.seal", "Learnt", learnt) }
                if let faster = lookBack.faster { line("hare", title(faster), detail(faster)) }
                if !lookBack.milestones.isEmpty {
                    line("rosette", lookBack.milestones.count == 1 ? "A milestone" : "\(lookBack.milestones.count) milestones",
                         lookBack.milestones.prefix(3).map(\.title).joined(separator: ", ") + (lookBack.milestones.count > 3 ? "…" : ""))
                }
                if let next { line("arrow.forward.circle", next.title, next.detail) }
            }
            if let next { Button(next.button) { open(next.page) } }
        }
    }

    private func line(_ symbol: String, _ title: String, _ detail: String?) -> some View {
        GridRow {
            Image(systemName: symbol).foregroundStyle(.tint).gridColumnAlignment(.center).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                if let detail { Text(detail).font(.callout).foregroundStyle(.secondary) }
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var practised: String {
        "\(PracticeTime.short(lookBack.seconds)) of practice on \(lookBack.daysPractised) \(lookBack.daysPractised == 1 ? "day" : "days")"
    }

    private var more: String? {
        lookBack.moreSeconds.map { "\(PracticeTime.short($0)) more than \(lookBack.isLastWeek ? "the week before" : "all of last week")" }
    }

    /// "5 in Note Identification, 2 in Chord Identification"
    private var learnt: String {
        lookBack.learnt.prefix(3).map { "\($0.count) in \(PracticeMode.title(of: $0.mode))" }.joined(separator: ", ")
    }

    private func title(_ faster: LookBack.Faster) -> String {
        switch faster.measure {
        case .beatDistance: "Closer to the beat in \(PracticeMode.title(of: faster.mode))"
        case .unevenness: "More even in \(PracticeMode.title(of: faster.mode))"
        case .responseTime, .none: "Faster in \(PracticeMode.title(of: faster.mode))"
        }
    }

    private func detail(_ faster: LookBack.Faster) -> String {
        func text(_ value: Double) -> String {
            switch faster.measure {
            case .beatDistance: "\(Int((value * 1000).rounded())) ms"
            case .unevenness: value.formatted(.percent.precision(.fractionLength(0)))
            case .responseTime, .none: "\(value.formatted(.number.precision(.fractionLength(1)))) s"
            }
        }
        let what = switch faster.measure {
        case .beatDistance: "off the beat on average"
        case .unevenness: "off a steady pace on average"
        case .responseTime, .none: "on average"
        }
        return "From \(text(faster.before)) to \(text(faster.after)) \(what)"
    }

    private var next: (title: String, detail: String, button: String, page: SidebarItem)? {
        if let pathStep { return ("Try next", "\(pathStep), the next step on your path", "Open Learning Path", .path) }
        guard let next = lookBack.next, let mode = PracticeMode.mode(id: next.mode) else { return nil }
        let reason = switch next.reason {
        case .notLately: "you haven’t been there for a while"
        case .onTheirWay(let count): "\(count) \(count == 1 ? "thing is" : "things are") on the way to being learnt"
        }
        return ("Try next", "\(mode.title): \(reason)", "Practise \(mode.title)", .mode(mode.id, .practice))
    }
}
