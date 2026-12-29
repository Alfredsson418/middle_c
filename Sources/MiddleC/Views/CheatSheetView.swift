import MiddleCCore
import SwiftUI

/// A lesson's cheat sheet on one page: title, the drawing, then each term with its explanation.
struct CheatSheetCard: View {
    let lesson: Lesson
    let sheet: CheatSheet

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(lesson.title).font(.title2.bold())
                Text(lesson.summary).foregroundStyle(.secondary)
            }
            if let rhythm = sheet.rhythm {
                RhythmStaffView(pattern: rhythm.pattern, labels: rhythm.labels)
                    .frame(height: 130)
            } else if let groove = sheet.groove {
                StepGridView(groove: groove, rowHeight: 22)
            } else if let staff = sheet.staff {
                LessonStaffView(illustration: staff)
                    .frame(height: 150)
                    .frame(maxWidth: .infinity)
            } else if let keyboard = sheet.keyboard {
                CheatSheetKeyboard(illustration: keyboard)
                    .frame(height: 100)
            }
            Grid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 16, verticalSpacing: 10) {
                ForEach(Array(sheet.rows.enumerated()), id: \.offset) { index, row in
                    if index > 0 { Divider() }
                    GridRow {
                        Text(row.term)
                            .fontWeight(.semibold)
                            .gridColumnAlignment(.trailing)
                            .multilineTextAlignment(.trailing)
                        Text(LessonPlayerView.markdown(row.detail))
                            .fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}

/// The cheat sheet as a sheet over the lessons, with Done.
struct CheatSheetSheet: View {
    let lesson: Lesson
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                if let sheet = lesson.cheatSheet {
                    CheatSheetCard(lesson: lesson, sheet: sheet).padding(24)
                }
            }
            Divider()
            HStack {
                Button("Print…", systemImage: "printer") { CheatSheetPrinter.print(lesson) }
                    .keyboardShortcut("p")
                    .help("Print this cheat sheet (⌘P)")
                Spacer()
                MiddleCHint()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
            .padding(16)
        }
        .frame(minWidth: 560, idealWidth: 620, minHeight: 420, idealHeight: 560)
        .goesOnWithMiddleC { _ in
            dismiss()
            return true
        }
    }
}

/// A piano with the cheat sheet's keys tinted and labelled; just a drawing, it doesn't take input.
private struct CheatSheetKeyboard: View {
    let illustration: KeyboardIllustration

    var body: some View {
        PianoKeyboardView(
            range: PianoLayout.snugRange(around: illustration.highlighted.union(illustration.labels.keys)),
            marks: Dictionary(uniqueKeysWithValues: illustration.highlighted.compactMap { UInt8(exactly: $0) }
                .map { ($0, Color.accentColor.opacity(0.6)) }),
            keyLabels: Dictionary(uniqueKeysWithValues: illustration.labels.compactMap { key, text in
                UInt8(exactly: key).map { ($0, text) }
            }),
            noteNames: .none
        )
        .accessibilityHidden(true)
    }
}
