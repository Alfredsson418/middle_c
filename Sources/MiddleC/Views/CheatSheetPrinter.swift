import AppKit
import MiddleCCore
import PDFKit
import SwiftUI

/// The lesson on screen, for File → Print Cheat Sheet. (Written out by hand: the `@Entry` macro's plugin
/// ships with Xcode, not the Command Line Tools.)
private struct CheatSheetLessonKey: FocusedValueKey {
    typealias Value = Lesson
}

extension FocusedValues {
    var cheatSheetLesson: Lesson? {
        get { self[CheatSheetLessonKey.self] }
        set { self[CheatSheetLessonKey.self] = newValue }
    }
}

/// File → Print Cheat Sheet… (⌘P), for the lesson on screen.
struct PrintCheatSheetCommand: View {
    @FocusedValue(\.cheatSheetLesson) private var lesson

    var body: some View {
        Button("Print Cheat Sheet…") { if let lesson { CheatSheetPrinter.print(lesson) } }
            .keyboardShortcut("p")
            .disabled(lesson?.cheatSheet == nil)
    }
}

/// Prints a cheat sheet on one page. The card is rendered to a vector PDF page the size of the paper
/// (always light, since it's going on paper), and that page is printed.
@MainActor
enum CheatSheetPrinter {
    static func print(_ lesson: Lesson) {
        let info = (NSPrintInfo.shared.copy() as? NSPrintInfo) ?? NSPrintInfo()
        info.horizontalPagination = .fit
        info.verticalPagination = .fit
        guard let data = pdf(for: lesson, paper: info.paperSize),
              let document = PDFDocument(data: data),
              let operation = document.printOperation(for: info, scalingMode: .pageScaleDownToFit, autoRotate: false)
        else {
            NSSound.beep()
            return
        }
        operation.jobTitle = "\(lesson.title) Cheat Sheet"
        if let window = NSApp.keyWindow {
            operation.runModal(for: window, delegate: nil, didRun: nil, contextInfo: nil)
        } else {
            operation.run()
        }
    }

    /// One PDF page of `paper` size with the card at the top, inside a margin; scaled down if it's too tall.
    static func pdf(for lesson: Lesson, paper: CGSize, margin: CGFloat = 48) -> Data? {
        guard let sheet = lesson.cheatSheet, paper.width > 2 * margin, paper.height > 2 * margin else { return nil }
        let width = paper.width - 2 * margin
        let renderer = ImageRenderer(content: CheatSheetCard(lesson: lesson, sheet: sheet)
            .frame(width: width, alignment: .topLeading)
            .environment(\.colorScheme, .light))
        renderer.proposedSize = ProposedViewSize(width: width, height: nil)

        let data = NSMutableData()
        var page = CGRect(origin: .zero, size: paper)
        guard let consumer = CGDataConsumer(data: data),
              let context = CGContext(consumer: consumer, mediaBox: &page, nil) else { return nil }
        renderer.render { size, draw in
            let scale = min(1, (paper.height - 2 * margin) / max(size.height, 1))
            context.beginPDFPage(nil)
            // PDF origin is bottom left: put the card's top at the top margin.
            context.translateBy(x: margin, y: paper.height - margin - size.height * scale)
            context.scaleBy(x: scale, y: scale)
            draw(context)
            context.endPDFPage()
        }
        context.closePDF()
        return data as Data
    }
}
