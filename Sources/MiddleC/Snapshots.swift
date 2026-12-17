import AppKit
import MiddleCCore
import SwiftUI

/// Renders the custom-drawn views to PNG files (`MiddleC --snapshot <dir>`), in light and dark mode.
@MainActor
enum Snapshots {
    static func render(to directory: URL) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for scheme in [ColorScheme.light, .dark] {
            let name = scheme == .light ? "sheet-light.png" : "sheet-dark.png"
            let view = sheet
                .padding(20)
                .frame(width: 900)
                .background(Color(nsColor: .windowBackgroundColor))
                .environment(\.colorScheme, scheme)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            guard let image = renderer.nsImage,
                  let tiff = image.tiffRepresentation,
                  let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else {
                print("Could not render \(name)")
                continue
            }
            let url = directory.appendingPathComponent(name)
            do { try png.write(to: url); print("Wrote \(url.path)") } catch { print("\(name): \(error)") }
        }
    }

    private static func p(_ text: String) -> SpelledPitch { SpelledPitch(text)! }

    private static var sheet: some View {
        let cases: [(String, StaffKind, PracticeItem)] = [
            ("Treble: C4, one ledger below", .single(.treble), PracticeItem(pitch: p("C4"), clef: .treble)),
            ("Treble: F♯5, top line", .single(.treble), PracticeItem(pitch: p("F#5"), clef: .treble)),
            ("Treble: B♭3, flat below", .single(.treble), PracticeItem(pitch: p("Bb3"), clef: .treble)),
            ("Treble: C6, two ledgers above", .single(.treble), PracticeItem(pitch: p("C6"), clef: .treble)),
            ("Bass: C4, middle C above", .single(.bass), PracticeItem(pitch: p("C4"), clef: .bass)),
            ("Bass: E♭2, flat below", .single(.bass), PracticeItem(pitch: p("Eb2"), clef: .bass)),
            ("Bass: D3, middle line", .single(.bass), PracticeItem(pitch: p("D3"), clef: .bass)),
            ("Bass: G♯3, sharp in space", .single(.bass), PracticeItem(pitch: p("G#3"), clef: .bass)),
        ]
        var typing = MusicalTypingKeyboard()
        _ = typing.keyDown(MusicalTypingKeyboard.octaveDownKey)

        return VStack(alignment: .leading, spacing: 16) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(cases, id: \.0) { title, kind, note in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.caption).foregroundStyle(.secondary)
                        StaffView(kind: kind, note: note).frame(height: 150)
                            .background(.quaternary.opacity(0.3))
                    }
                }
            }
            HStack(spacing: 12) {
                VStack(alignment: .leading) {
                    Text("Grand: A3 on treble (2 ledgers)").font(.caption).foregroundStyle(.secondary)
                    StaffView(kind: .grand, note: PracticeItem(pitch: p("A3"), clef: .treble), noteColor: .green)
                        .frame(height: 260).background(.quaternary.opacity(0.3))
                }
                VStack(alignment: .leading) {
                    Text("Grand: E4 on bass (2 ledgers), wrong").font(.caption).foregroundStyle(.secondary)
                    StaffView(kind: .grand, note: PracticeItem(pitch: p("E4"), clef: .bass), noteColor: .red)
                        .frame(height: 260).background(.quaternary.opacity(0.3))
                }
            }
            Text("Keyboard: typing octave −1 (A = C3), held E3 + G3, marks C4 green / D♯4 red")
                .font(.caption).foregroundStyle(.secondary)
            PianoKeyboardView(
                range: PianoLayout.displayRange(covering: [typing.playableRange, 48...72]),
                heldNotes: [52, 55],
                marks: [60: .green, 63: .red],
                keyLabels: typing.noteLabels
            )
            .frame(height: 130)
        }
    }
}
