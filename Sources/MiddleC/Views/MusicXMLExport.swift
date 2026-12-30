import AppKit
import MiddleCCore
import SwiftUI
import UniformTypeIdentifiers

/// The exercise on screen, for File → Export as MusicXML.
struct ExportableScore: Equatable {
    /// Also the suggested file name.
    let title: String
    let xml: String

    init(_ pattern: RhythmPattern, bpm: Int) {
        title = "Rhythm in \(pattern.timeSignature.top)-\(pattern.timeSignature.bottom)"
        xml = MusicXML.document(for: pattern, bpm: bpm, title: title)
    }

    init(_ score: Score, title: String) {
        self.title = title
        xml = MusicXML.document(for: score, title: title)
    }

    init(_ phrase: PhraseItem) {
        title = "Phrase in \(phrase.key.majorTonic) major"
        xml = MusicXML.document(for: phrase, title: title)
    }
}

private struct ExportableScoreKey: FocusedValueKey {
    typealias Value = ExportableScore
}

extension FocusedValues {
    var exportableScore: ExportableScore? {
        get { self[ExportableScoreKey.self] }
        set { self[ExportableScoreKey.self] = newValue }
    }
}

/// File → Export as MusicXML… (⇧⌘E).
struct ExportMusicXMLCommand: View {
    @FocusedValue(\.exportableScore) private var score

    var body: some View {
        Button("Export as MusicXML…") { if let score { save(score) } }
            .keyboardShortcut("e", modifiers: [.command, .shift])
            .disabled(score == nil)
    }

    private func save(_ score: ExportableScore) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = score.title
        if let type = UTType(filenameExtension: "musicxml") { panel.allowedContentTypes = [type] }
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do { try score.xml.write(to: url, atomically: true, encoding: .utf8) } catch { NSAlert(error: error).runModal() }
    }
}
