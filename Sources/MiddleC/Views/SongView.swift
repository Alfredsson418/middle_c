import MiddleCCore
import SwiftUI
import UniformTypeIdentifiers

/// Pieces to learn, the player's own from MusicXML files and those that come with the app: a list, then the open one.
struct SongsView: View {
    @Environment(SongController.self) private var songs
    @Environment(SongLibrary.self) private var library

    var body: some View {
        Group {
            if let item = songs.item, let engraver = songs.engraver, let passage = songs.passage {
                SongPracticeView(item: item, engraver: engraver, passage: passage).id(item.id)
            } else {
                SongList()
            }
        }
        .task { await library.load() }
    }
}

/// How many keys the player has, for the toolbar.
private struct KeyboardSizeMenu: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Menu("Keyboard: \(settings.value.songs.keyboard.title)", systemImage: "pianokeys") {
            Picker("Your Keyboard", selection: $settings.value.songs.keyboard) {
                ForEach(KeyboardSize.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            .pickerStyle(.inline)
        }
        .help("How many keys your keyboard has. Songs that need more are fitted to it.")
    }
}

// MARK: The list

private struct SongList: View {
    @Environment(SongController.self) private var songs
    @Environment(SongLibrary.self) private var library
    @Environment(StatsController.self) private var stats
    @State private var imports = false
    @State private var isTargeted = false

    /// Compressed MusicXML has no type of its own on every Mac, so go by the names' endings.
    private static let types = SongLibrary.fileExtensions.compactMap { UTType(filenameExtension: $0) }

    var body: some View {
        @Bindable var library = library
        List {
            Section("Your Songs") {
                ForEach(library.items) { item in
                    row(item).contextMenu {
                        if let url = item.url { Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) } }
                        Button("Move to Trash", role: .destructive) { library.remove(item) }
                    }
                }
                if library.items.isEmpty, !library.isLoading { ImportHint { imports = true } }
            }
            ForEach(SongLibrary.included, id: \.level) { level, items in
                Section(level.title) { ForEach(items) { row($0) } }
            }
        }
        .listStyle(.inset)
        .overlay {
            if isTargeted { RoundedRectangle(cornerRadius: 8).strokeBorder(.tint, lineWidth: 3).padding(4).allowsHitTesting(false) }
        }
        .dropDestination(for: URL.self) { urls, _ in
            let files = urls.filter { SongLibrary.fileExtensions.contains($0.pathExtension.lowercased()) }
            Task { await library.add(files) }
            return !files.isEmpty
        } isTargeted: { isTargeted = $0 }
        .fileImporter(isPresented: $imports, allowedContentTypes: Self.types, allowsMultipleSelection: true) { result in
            if case .success(let urls) = result { Task { await library.add(urls) } }
        }
        .alert("Couldn’t Import Everything", isPresented: Binding { !library.problems.isEmpty } set: { if !$0 { library.problems = [] } }) {
            Button("OK") {}
        } message: {
            Text(library.problems.joined(separator: "\n\n"))
        }
        .navigationTitle("Songs")
        .navigationSubtitle("\(library.items.count + IncludedSong.all.count) songs")
        .toolbar {
            ToolbarItem { KeyboardSizeMenu() }
            ToolbarItem {
                Button("Import", systemImage: "plus") { imports = true }
                    .keyboardShortcut("o", modifiers: .command)
                    .help("Import MusicXML files (⌘O)")
            }
        }
    }

    private func row(_ item: SongLibrary.Item) -> some View {
        Button { songs.open(item) } label: { SongRow(item: item, best: best(item)) }.buttonStyle(.plain)
    }

    /// The best with both hands: in time if there is one.
    private func best(_ item: SongLibrary.Item) -> SongBest? {
        [true, false].lazy.compactMap { stats.book.songBests[SongBest.key(song: item.id, hands: .both, inTime: $0)] }.first
    }
}

/// In place of the player's own songs, until there are any.
struct ImportHint: View {
    let onImport: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            Text("Import a piece as a MusicXML file (.musicxml or .mxl), which notation programs such as MuseScore can export, or drop it here.")
                .foregroundStyle(.secondary)
            Spacer()
            Button("Import…", action: onImport)
        }
        .padding(.vertical, 4)
    }
}

struct SongRow: View {
    let item: SongLibrary.Item
    let best: SongBest?

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.song.title).font(.headline)
                Text([item.song.composer, "\(item.song.score.barCount) bars",
                      item.song.score.key == .none ? nil : item.song.score.key.name].compactMap { $0 }.joined(separator: " · "))
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let best { Text(best.text).font(.callout).monospacedDigit().foregroundStyle(.secondary).help("Best run with both hands") }
            Image(systemName: "chevron.right").font(.callout).foregroundStyle(.tertiary)
        }
        .padding(.vertical, 4)
        .contentShape(.rect)
    }
}

extension SongBest {
    /// "94 % at 80 BPM".
    var text: String {
        share.formatted(.percent.precision(.fractionLength(0))) + (bpm.map { " at \($0) BPM" } ?? " at your own pace")
    }
}

// MARK: One song

private struct SongPracticeView: View {
    let item: SongLibrary.Item
    let engraver: ScoreEngraver
    let passage: SongPassage
    @Environment(SongController.self) private var songs
    @Environment(SettingsStore.self) private var settings
    @Environment(StatsController.self) private var stats
    @Environment(InputHub.self) private var input
    @Environment(SoundController.self) private var sound
    @AppStorage("songs.spacing") private var spacing = 9.0
    @State private var showsOmissions = false

    private static let sizes = 6.0...14.0

    var body: some View {
        @Bindable var settings = settings
        VStack(spacing: 0) {
            SongScore(engraver: engraver, passage: passage, cursor: songs.cursor, marks: songs.marks, spacing: spacing) { bar in
                songs.choose(bar: bar, extending: NSEvent.modifierFlags.contains(.shift))
            }
            Divider()
            SongControls().padding(.horizontal, 20).padding(.vertical, 10)
            Divider()
            keyboard.frame(height: 110).padding(12)
        }
        .navigationTitle(item.song.title)
        .navigationSubtitle(subtitle)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button("All Songs", systemImage: "chevron.left") { songs.close() }.help("Back to all songs")
            }
            if engraver.score.clefs.count > 1 {
                ToolbarItem(placement: .principal) {
                    Picker("Hands", selection: $settings.value.songs.hands) {
                        Text("Left").tag(SongHands.left)
                        Text("Both").tag(SongHands.both)
                        Text("Right").tag(SongHands.right)
                    }
                    .pickerStyle(.segmented)
                    .fixedSize()
                    .help("Which hand to practise")
                }
            }
            if !notes.isEmpty {
                ToolbarItem {
                    Button("About These Notes", systemImage: "info.circle") { showsOmissions = true }
                        .help("What differs from the original")
                        .popover(isPresented: $showsOmissions, arrowEdge: .bottom) {
                            VStack(alignment: .leading, spacing: 8) { ForEach(notes, id: \.self) { Text($0) } }
                                .frame(width: 300, alignment: .leading)
                                .padding()
                        }
                }
            }
            ToolbarItem {
                Toggle("Fingers", systemImage: "hand.raised.fingers.spread", isOn: $settings.value.songs.showsFingers)
                    .help("Show suggested fingers: 1 is the thumb. Change what doesn’t suit your hand.")
            }
            ToolbarItem { KeyboardSizeMenu() }
            ToolbarItem {
                ControlGroup {
                    Button("Smaller", systemImage: "minus.magnifyingglass") { spacing = max(Self.sizes.lowerBound, spacing - 1) }
                        .keyboardShortcut("-", modifiers: .command)
                    Button("Larger", systemImage: "plus.magnifyingglass") { spacing = min(Self.sizes.upperBound, spacing + 1) }
                        .keyboardShortcut("+", modifiers: .command)
                }
                .help("Size of the music (⌘− and ⌘+)")
            }
            ToolbarItem {
                Toggle("Loop", systemImage: "repeat", isOn: $settings.value.songs.loops).help("Start again after the last note")
            }
            ToolbarItem {
                Toggle("In Time", systemImage: "metronome", isOn: $settings.value.songs.inTime)
                    .help("Play with the click, instead of at your own pace")
            }
        }
        .onAppear { songs.activate() }
        .onDisappear { songs.deactivate() }
        .onChange(of: settings.value.songs.hands) { songs.settingsChanged() }
        .onChange(of: settings.value.songs.keyboard) { songs.settingsChanged() }
        .onChange(of: settings.value.songs.showsFingers) { songs.fingersChanged() }
        .onChange(of: settings.value.songs.inTime) { songs.settingsChanged() }
        .onChange(of: songs.tempo.bpm) { songs.stop() }
        .onChange(of: settings.value.metronome.volume) { songs.session.setClickVolume(settings.value.metronome.volume) }
    }

    /// What differs from the original.
    private var notes: [String] {
        let size = settings.value.songs.keyboard
        return item.song.omissions + (songs.isFitted ? ["Some notes are in another octave, or left out where they’re doubled, to fit a keyboard with \(size.rawValue) keys."] : [])
    }

    private var subtitle: String {
        let key = SongBest.key(song: item.id, hands: passage.hands, inTime: settings.value.songs.inTime)
        return stats.book.songBests[key].map { "Best: \($0.text)" } ?? item.song.composer ?? "\(passage.score.barCount) bars"
    }

    private var keyboard: some View {
        let typing = input.musicalTyping
        let keys = passage.moments.flatMap(\.keys)
        let range = (keys.min() ?? 60)...(keys.max() ?? 72)
        return PianoKeyboardView(
            range: PianoLayout.displayRange(covering: [range] + (typing.isEnabled ? [typing.keyboard.playableRange] : []), minimumOctaves: 4),
            heldNotes: input.heldNotes,
            marks: Dictionary(uniqueKeysWithValues: songs.soundingKeys.compactMap { UInt8(exactly: $0) }.map { ($0, Color.accentColor) }),
            keyLabels: typing.isEnabled ? typing.keyboard.noteLabels : [:],
            naming: settings.value.octaveNaming, noteNames: .cOnly, input: input.onScreen)
    }
}

/// The music, line by line. It keeps the line that's being played in sight.
struct SongScore: View {
    let engraver: ScoreEngraver
    let passage: SongPassage
    let cursor: Int?
    let marks: [SongPassage.NoteRef: TempoResult.Mark]
    let spacing: CGFloat
    /// Songs mark a wrong key in red; at the player's own pace elsewhere nothing is.
    var isGentle = false
    var onBar: (Int) -> Void = { _ in }
    @State private var width: CGFloat = 0

    private static let margin: CGFloat = 20

    var body: some View {
        let systems = width > 0 ? engraver.systems(width: (width - 2 * Self.margin) / spacing - 1) : []
        let line = cursor.map { tick in systems.firstIndex { $0.contains(passage.score.bar(atTick: tick)) } ?? 0 }
        let colors = colors
        let symbols = symbols
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(systems.indices, id: \.self) { index in
                        ScoreLineView(engraver: engraver, systems: systems, index: index, colors: colors,
                                      cursor: line == index ? cursor : nil, symbols: symbols,
                                      passage: passage.isWholeSong ? nil : passage.bars, spacing: spacing, onBar: onBar)
                            .id(index)
                    }
                }
                .padding(.horizontal, Self.margin)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .onChange(of: line) { if let line { withAnimation { proxy.scrollTo(line, anchor: UnitPoint(x: 0.5, y: 0.25)) } } }
        }
        .frame(maxHeight: .infinity)
    }

    private var colors: [Int: [Color]] {
        var colors: [Int: [Color]] = [:]
        // The other hand's notes stay in the background.
        if passage.hands != .both {
            for (index, event) in passage.score.events.enumerated() where !event.isRest && (event.staff == 0) != (passage.hands == .right) {
                colors[index] = Array(repeating: .secondary.opacity(0.6), count: event.notes.count)
            }
        }
        return colors.merging(passage.score.colors(marks, isGentle: isGentle)) { $1 }
    }

    private var symbols: [Int: String] {
        isGentle ? [:] : Score.symbols(marks)
    }
}

/// Marks as the score views draw them.
extension Score {
    /// Gently, a note that took another try is orange.
    func colors(_ marks: [SongPassage.NoteRef: TempoResult.Mark], isGentle: Bool) -> [Int: [Color]] {
        marks.reduce(into: [:]) { colors, mark in
            let (note, mark) = mark
            colors[note.event, default: Array(repeating: .primary, count: events[note.event].notes.count)][note.note] = isGentle && mark != .right ? .orange : mark.color
        }
    }

    static func symbols(_ marks: [SongPassage.NoteRef: TempoResult.Mark]) -> [Int: String] {
        Dictionary(marks.compactMap { note, mark in mark.symbol.map { (note.event, $0) } }, uniquingKeysWith: { min($0, $1) })
    }
}

/// Listen, start, and how it went.
private struct SongControls: View {
    @Environment(SongController.self) private var songs
    @Environment(SettingsStore.self) private var settings
    @Environment(SoundController.self) private var sound
    @State private var showsTouch = false

    var body: some View {
        @Bindable var songs = songs
        let inTime = settings.value.songs.inTime
        HStack(spacing: 14) {
            Button(songs.listening == nil ? "Listen" : "Stop", systemImage: songs.listening == nil ? "speaker.wave.2" : "stop.fill") { songs.listenOrStop() }
                .keyboardShortcut("l", modifiers: .command)
                .disabled(sound.isSilent)
                .help(sound.isSilent ? "Sound is off. Turn it on in Settings, under Sound." : "Hear the passage (⌘L)")
            if inTime {
                TempoButtons(tempo: $songs.tempo, isRunning: songs.session.isRunning, startOrStop: songs.startOrStop)
            } else {
                Button("From the Start", systemImage: "backward.end") { songs.restart() }
                    .keyboardShortcut("r", modifiers: .command)
                    .help("Back to the start of the passage (⌘R)")
            }
            Spacer()
            message.lineLimit(2).multilineTextAlignment(.trailing)
            if let passage = songs.passage, !passage.isWholeSong {
                Button("Whole Song", systemImage: "xmark.circle") { songs.setPassage(nil) }.help("Practise all of it again")
            }
        }
    }

    @ViewBuilder private var message: some View {
        if songs.session.isRunning {
            RhythmBeat(session: songs.session, size: 24)
        } else if let result = songs.result {
            HStack(spacing: 8) {
                if result.isNewBest { Label("New best", systemImage: "star.fill").foregroundStyle(.yellow) }
                Text(result.summary).fontWeight(.semibold).foregroundStyle(result.isClean ? AnyShapeStyle(.green) : AnyShapeStyle(.primary))
                if let touch = result.touch, let score = songs.passage?.score {
                    Button("Loud and Soft", systemImage: "speaker.wave.3") { showsTouch = true }
                        .help("How strong the notes were")
                        .popover(isPresented: $showsTouch, arrowEdge: .top) { SongTouchView(touch: touch, score: score).frame(width: 440).padding() }
                }
            }
        } else if let problem = songs.session.metronome.problem {
            Label(problem, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
        } else if let passage = songs.passage {
            Text(instruction(passage)).foregroundStyle(.secondary)
        }
    }

    private func instruction(_ passage: SongPassage) -> String {
        if passage.moments.isEmpty { return "Nothing to play here with this hand" }
        if passage.isWholeSong { return "Click a bar to practise it, Shift-click to add more" }
        let number = { (bar: Int) in bar + (passage.score.hasPickup ? 0 : 1) }
        let from = number(passage.bars.lowerBound), to = number(passage.bars.upperBound - 1)
        return from == to ? "Bar \(from)" : "Bars \(from) to \(to)"
    }
}
