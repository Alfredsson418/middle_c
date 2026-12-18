import AppKit
import MiddleCCore
import SwiftUI

/// Renders the custom-drawn views to PNG files (`MiddleC --snapshot <dir>`), in light and dark mode.
@MainActor
enum Snapshots {
    static func render(to directory: URL) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let sheets: [(String, AnyView)] = [("sheet", AnyView(sheet)), ("stats", AnyView(statsSheet)),
                                           ("harmony", AnyView(harmonySheet)), ("sprint", AnyView(sprintSheet)),
                                           ("lesson", AnyView(lessonSheet))]
        for (sheetName, content) in sheets {
        for scheme in [ColorScheme.light, .dark] {
            let name = "\(sheetName)-\(scheme == .light ? "light" : "dark").png"
            let view = content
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
    }

    /// Every step of the first lesson, plus a correctly clicked line.
    private static var lessonSheet: some View {
        let steps = NoteIdentificationLessons.theStaff.steps
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                VStack(spacing: 4) {
                    Text(LessonPlayerView.markdown("\(index + 1). " + step.text)).font(.caption)
                        .frame(height: 44, alignment: .top)
                    LessonStaffView(illustration: step.staff ?? StaffIllustration(),
                                    mark: index == 3 ? (2, .green) : nil)
                        .frame(height: 150)
                }
                .padding(8)
                .background(.background, in: .rect(cornerRadius: 8))
            }
        }
    }

    /// Sprint bar mid-run, the countdown, and result sheets (new best, and not).
    private static var sprintSheet: some View {
        let running = Sprint(key: "k", startsAt: .now - .seconds(52))
        let counting = Sprint(key: "k", startsAt: .now + .seconds(2.5))
        let date = Date()
        let best = QuizController.SprintOutcome(result: SprintResult(correct: 27, wrong: 2, date: date),
                                                previousBest: SprintResult(correct: 24, wrong: 1, date: date))
        let notBest = QuizController.SprintOutcome(result: SprintResult(correct: 19, wrong: 4, date: date),
                                                   previousBest: SprintResult(correct: 27, wrong: 2, date: date))
        return VStack(spacing: 24) {
            SprintBar(sprint: running, best: SprintResult(correct: 27, wrong: 2, date: date))
            SprintCountdown(sprint: counting).frame(height: 140)
            HStack(alignment: .top, spacing: 24) {
                SprintResultSheet(outcome: best) {}.background(.background, in: .rect(cornerRadius: 12))
                SprintResultSheet(outcome: notBest) {}.background(.background, in: .rect(cornerRadius: 12))
            }
        }
    }

    /// Chord readouts for typical cases, held and released.
    private static var harmonySheet: some View {
        let cases: [(String, Set<UInt8>, Bool)] = [
            ("Chord, inversion", [64, 67, 72], true),
            ("Seventh, no fifth", [55, 59, 65], true),
            ("Ambiguous", [60, 64, 67, 69], true),
            ("Interval", [60, 79], true),
            ("Single note", [61], true),
            ("Released (dimmed)", [61, 64, 68], false),
        ]
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            ForEach(cases, id: \.0) { title, notes, held in
                VStack(spacing: 6) {
                    Text(title).font(.caption).foregroundStyle(.secondary)
                    HarmonyReadout(analysis: ChordAnalyzer.analyze(notes), isHeld: held, naming: .scientific)
                        .frame(height: 190)
                        .frame(maxWidth: .infinity)
                        .background(.quaternary.opacity(0.3))
                }
            }
        }
    }

    /// Heatmaps over a deterministic spread of fake stats: every tier, plus unseen notes.
    private static var statsSheet: some View {
        var rng = SeededRandomNumberGenerator(seed: 6)
        var book = StatsBook()
        let range = { (clef: Clef) in RangePreset.oneLedgerLine.range(for: clef)! }
        let grids = Clef.allCases.map {
            HeatmapGrid(clef: $0, range: range($0), includeAccidentals: true, includeRareSpellings: false)
        }
        for item in grids.flatMap(\.items) where Int.random(in: 0..<5, using: &rng) > 0 {
            var stats = NoteStats()
            stats.attempts = Int.random(in: 3...20, using: &rng)
            stats.correct = Int.random(in: 0...stats.attempts, using: &rng)
            stats.averageResponseTime = Double.random(in: 0.8...6, using: &rng)
            stats.lastSeen = Date(timeIntervalSinceNow: -Double.random(in: 60...600_000, using: &rng))
            book.entries[item.id] = stats
        }
        var geography = GeographySettings()
        geography.includeAccidentals = true
        geography.octaveMode = .given
        geography.lowestOctave = 3
        geography.highestOctave = 4
        var anyOctave = geography
        anyOctave.octaveMode = .any
        for item in geography.candidates() + anyOctave.candidates() where Int.random(in: 0..<4, using: &rng) > 0 {
            var stats = NoteStats()
            stats.attempts = Int.random(in: 3...20, using: &rng)
            stats.correct = Int.random(in: 0...stats.attempts, using: &rng)
            stats.averageResponseTime = Double.random(in: 0.8...6, using: &rng)
            book.entries[item.statsKey] = stats
        }
        return VStack(alignment: .leading, spacing: 24) {
            GeographyHeatmap(title: "Any Octave", octaves: nil, settings: geography, book: book, naming: .scientific,
                             scrollable: false)
            GeographyHeatmap(title: "Given Octave", octaves: geography.octaves, settings: geography, book: book,
                             naming: .scientific, isPractised: false, scrollable: false)
            ForEach(grids, id: \.clef) { grid in
                HeatmapSection(grid: grid, book: book, naming: .scientific, scrollable: false)
            }
            MasteryLegend()
            Text("Custom pick (bass)").font(.caption).foregroundStyle(.secondary)
            HeatmapSection(grid: grids[1], book: book, naming: .scientific,
                           picked: Set(grids[1].items.filter { ["F2", "A2", "C3", "F#3", "Bb2"].contains($0.pitch.id) }),
                           onToggle: { _ in }, scrollable: false)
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
            Text("Keyboard: 37 keys, all note names, typing labels").font(.caption).foregroundStyle(.secondary)
            PianoKeyboardView(range: 48...84, heldNotes: [61], keyLabels: MusicalTypingKeyboard().noteLabels,
                              noteNames: .all)
            .frame(height: 160)
        }
    }
}
