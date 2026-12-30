import AppKit
import MiddleCCore
import SwiftUI

/// The standard macOS Settings window (⌘,).
struct SettingsView: View {
    /// The tab last shown; set it before opening Settings to show a certain one.
    static let tabKey = "settingsTab"
    static let defaultTab = "noteID"
    @AppStorage(SettingsView.tabKey) private var tab = SettingsView.defaultTab

    var body: some View {
        TabView(selection: $tab) {
            // Grouped: a builder takes ten tabs at most.
            Group {
                Tab("Notes", systemImage: "music.note", value: "noteID") {
                    PracticeSettingsForm()
                }
                Tab("Geography", systemImage: "hand.point.up.left", value: "geography") {
                    GeographySettingsForm()
                }
                Tab("Play It Back", systemImage: "ear", value: "playBack") {
                    PlayBackSettingsForm()
                }
                Tab("Intervals", systemImage: "arrow.up.and.down", value: "intervals") {
                    IntervalSettingsForm()
                }
                Tab("Scales", systemImage: "stairs", value: "scales") {
                    ScaleSettingsForm()
                }
                Tab("Chords", systemImage: "pianokeys.inverse", value: "chords") {
                    ChordSettingsForm()
                }
                Tab("Fingers", systemImage: "waveform.path", value: ScaleRunItem.mode) {
                    ScaleRunSettingsForm()
                }
                Tab("Keys", systemImage: "music.note.list", value: "keySignatures") {
                    KeySignatureSettingsForm()
                }
                Tab("Phrases", systemImage: "music.quarternote.3", value: "sightReading") {
                    SightReadingSettingsForm()
                }
                Tab("Rhythm", systemImage: "metronome", value: "rhythm") {
                    RhythmSettingsForm()
                }
            }
            Tab("Tunes", systemImage: "hand.raised.fingers.spread", value: TuneItem.mode) {
                FirstTunesSettingsForm()
            }
            Tab("Backing", systemImage: "music.mic", value: BackingItem.mode) {
                BackingSettingsForm()
            }
            Tab("Touch", systemImage: "speaker.wave.3", value: DynamicsItem.mode) {
                DynamicsSettingsForm()
            }
            Tab("Pedal", systemImage: "link", value: ConnectionItem.mode) {
                ConnectionSettingsForm()
            }
            Tab("Ornaments", systemImage: "sparkle", value: OrnamentItem.mode) {
                OrnamentSettingsForm()
            }
            Tab("Drums", systemImage: "square.grid.3x3.fill", value: "drums") {
                DrumSettingsForm()
            }
            Tab("Daily", systemImage: "calendar", value: "daily") {
                DailySettingsForm()
            }
            Tab("Sound", systemImage: "speaker.wave.2", value: "sound") {
                SoundSettingsForm()
            }
            Tab("General", systemImage: "gearshape", value: "general") {
                GeneralSettingsForm()
            }
        }
        .frame(width: 1140)
        .frame(minHeight: 420)
    }
}

private struct PracticeSettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section {
                Picker("Staff", selection: $settings.value.clefSetting) {
                    ForEach(ClefSetting.allCases, id: \.self) { Text($0.title) }
                }
                Picker("Practise", selection: $settings.value.noteSet) {
                    ForEach(NoteSet.allCases, id: \.self) { Text($0.title) }
                }
                Toggle("Show names of new notes", isOn: $settings.value.namesFade)
                    .help("Above the note at first, then only on its key, and gone once you know it")
                Toggle("Include sharps and flats", isOn: $settings.value.includeAccidentals)
                    .disabled(settings.value.noteSet == .landmarks || settings.value.noteSet == .custom)
                Toggle("Include E♯, B♯, F♭ and C♭", isOn: $settings.value.includeRareSpellings)
                    .disabled(!settings.value.includeAccidentals || settings.value.noteSet == .landmarks
                              || settings.value.noteSet == .custom)
            } header: {
                Text("Notes")
            } footer: {
                Text(NoteSetDescription.text(for: settings.value))
            }

            ForEach(settings.value.clefSetting.clefs, id: \.self) { clef in
                RangeSection(clef: clef)
            }

            Section {
                Toggle("Accept any octave", isOn: $settings.value.acceptAnyOctave)
            } header: {
                Text("Answers")
            } footer: {
                Text("On: any octave of the right note counts, so F5 and F6 are both correct for F5. Off: the exact key is required. Enharmonics (C♯ for D♭) always count.")
            }
        }
        .formStyle(.grouped)
    }
}

/// What the chosen note set means for the current settings, shared by Settings and the Practice screen.
enum NoteSetDescription {
    static func text(for settings: PracticeSettings) -> String {
        let naming = settings.octaveNaming
        switch settings.noteSet {
        case .all:
            return "Every note in the range below."
        case .growing:
            return "Three notes at first, around the line the clef is named for, and one more each time you know them all. The range below says how far it goes."
        case .landmarks:
            let names = settings.clefSetting.clefs.map { clef in
                "\(clef.title): " + NoteSet.landmarks(for: clef).map { $0.name(naming) }.joined(separator: ", ")
            }
            return "Anchor notes to read the others from. \(names.joined(separator: "; ")). The range and accidentals don't apply."
        case .lines:
            return "Notes on staff lines and ledger lines, within the range below."
        case .spaces:
            return "Notes in spaces, within the range below."
        case .custom:
            if settings.noteSetIsEmpty {
                return "No notes picked for this staff, so all notes in range are practised. Pick notes in Statistics with Choose Notes."
            }
            let count = settings.noteSetCandidates().count
            return "\(count) \(count == 1 ? "note" : "notes") picked in Statistics with Choose Notes. The range and accidentals don't apply."
        }
    }
}

private struct GeographySettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        let naming = settings.value.octaveNaming
        let geography = settings.value.geography
        Form {
            Section {
                Toggle("Include sharps and flats", isOn: $settings.value.geography.includeAccidentals)
                Toggle("Include E♯, B♯, F♭ and C♭", isOn: $settings.value.geography.includeRareSpellings)
                    .disabled(!geography.includeAccidentals)
            } header: {
                Text("Notes")
            }

            Section {
                Picker("Octave", selection: $settings.value.geography.octaveMode) {
                    ForEach(GeographySettings.OctaveMode.allCases, id: \.self) { Text($0.title) }
                }
                .pickerStyle(.radioGroup)
                Picker("Lowest octave", selection: $settings.value.geography.lowestOctave) {
                    ForEach(GeographySettings.octaveChoices, id: \.self) { octave in
                        Text(Self.octaveName(octave, naming)).tag(octave)
                    }
                }
                .disabled(geography.octaveMode == .any)
                Picker("Highest octave", selection: $settings.value.geography.highestOctave) {
                    ForEach(GeographySettings.octaveChoices, id: \.self) { octave in
                        Text(Self.octaveName(octave, naming)).tag(octave)
                    }
                }
                .disabled(geography.octaveMode == .any)
            } header: {
                Text("Answers")
            } footer: {
                Text(geography.octaveMode == .any
                     ? "Any Octave: the note name is shown without an octave; play it anywhere."
                     : "Given Octave: the name includes the octave (\(SpelledPitch(.f, .sharp, octave: 3).name(naming))), and only that key counts. Octave numbers follow the convention in General.")
            }
        }
        .formStyle(.grouped)
    }

    /// "C2–B2" for octave 2, in the chosen naming.
    private static func octaveName(_ octave: Int, _ naming: OctaveNaming) -> String {
        "\(SpelledPitch(.c, octave: octave).name(naming))–\(SpelledPitch(.b, octave: octave).name(naming))"
    }
}

private struct IntervalSettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section {
                ForEach(Array(IntervalSettings.numberChoices), id: \.self) { number in
                    Toggle(SpelledInterval.numberName(number).capitalizedFirst, isOn: numberBinding(number))
                }
            } header: {
                Text("Intervals")
            } footer: {
                Text("Start with 2nds to 5ths. Odd numbers (3rd, 5th, 7th) go line to line or space to space; even numbers go from a line to a space.")
            }

            Section {
                ForEach(IntervalPresentation.allCases, id: \.self) { presentation in
                    Toggle(presentation.title, isOn: presentationBinding(presentation))
                }
            } header: {
                Text("Written")
            } footer: {
                Text("Stacked intervals are played together; upward and downward ones one note after the other.")
            }

            Section {
                Picker("Staff", selection: $settings.value.intervals.clef) {
                    ForEach(ClefSetting.allCases, id: \.self) { Text($0.title) }
                }
                Toggle("Include sharps and flats", isOn: $settings.value.intervals.includeAccidentals)
            } header: {
                Text("Notes")
            } footer: {
                Text("Notes stay on the staff or one ledger line away. You play the written keys, in the written octave.")
            }
        }
        .formStyle(.grouped)
    }

    /// At least one interval and one way of writing stay on.
    private func numberBinding(_ number: Int) -> Binding<Bool> {
        Binding {
            settings.value.intervals.numbers.contains(number)
        } set: { on in
            if on {
                settings.value.intervals.numbers.insert(number)
            } else if settings.value.intervals.numbers.count > 1 {
                settings.value.intervals.numbers.remove(number)
            }
        }
    }

    private func presentationBinding(_ presentation: IntervalPresentation) -> Binding<Bool> {
        Binding {
            settings.value.intervals.presentations.contains(presentation)
        } set: { on in
            if on {
                settings.value.intervals.presentations.insert(presentation)
            } else if settings.value.intervals.presentations.count > 1 {
                settings.value.intervals.presentations.remove(presentation)
            }
        }
    }
}

private struct ScaleSettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        let scales = settings.value.scales.scales
        Form {
            ForEach(ScaleType.Family.allCases, id: \.self) { family in
                Section(family.title) {
                    ForEach(family.types, id: \.self) { type in
                        Toggle(type.title.capitalizedFirst, isOn: ScaleTypeMenu.binding(type, in: $settings.value.scales.types))
                    }
                }
            }

            Section {
                Picker("Keys", selection: $settings.value.scales.maxAccidentals) {
                    ForEach(Array(ScaleSettings.accidentalChoices), id: \.self) { Text(ScaleKeysLabel.text($0)).tag($0) }
                }
            } header: {
                Text("Keys")
            } footer: {
                Text("\(scales.count) scales. Counts the sharps or flats in each scale's own notes; keys are added round the circle of fifths, a sharp key and a flat key at a time.")
            }

            Section {
                Picker("Answer", selection: $settings.value.scales.answerMode) {
                    ForEach(ScaleAnswerMode.allCases, id: \.self) { Text($0.title) }
                }
                .pickerStyle(.radioGroup)
            } header: {
                Text("Answers")
            } footer: {
                Text("Up an Octave: from the tonic to the tonic above, in order, in any octave. Any Order: each note once. Statistics per degree come from in-order answers.")
            }

            if settings.value.scales.answerMode == .ascending {
                TempoSettingsSection(tempo: $settings.value.scales.tempo)
            }
        }
        .formStyle(.grouped)
    }
}

private struct ChordSettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section {
                ChordChoiceMenu.toggles(ChordQuality.triads, in: $settings.value.chords.qualities)
            } header: {
                Text("Triads")
            } footer: {
                Text("Start with major and minor. Diminished and augmented are less common colours.")
            }

            Section {
                ChordChoiceMenu.toggles(ChordQuality.sevenths, in: $settings.value.chords.qualities)
            } header: {
                Text("Sevenths")
            } footer: {
                Text("Start with dominant, major and minor. All four notes count, so don’t leave out the 5th.")
            }

            ForEach(ChordQuality.Group.allCases.dropFirst(2), id: \.self) { group in
                Section(group.title) { ChordChoiceMenu.toggles(group.qualities, in: $settings.value.chords.qualities) }
            }

            Section {
                ForEach(ChordPresentation.allCases, id: \.self) { presentation in
                    Toggle(presentation.title, isOn: ChordChoiceMenu.binding(presentation, in: $settings.value.chords.presentations))
                }
                Picker("Staff", selection: $settings.value.chords.clef) {
                    ForEach(ClefSetting.allCases, id: \.self) { Text($0.title) }
                }
                .disabled(!settings.value.chords.presentations.contains(.staff))
            } header: {
                Text("Shown As")
            } footer: {
                Text("Symbol: a chord name such as Am; play it in any voicing. Staff: play the written notes, with the written bottom note lowest, in any octave.")
            }

            Section {
                Toggle("Inversions", isOn: $settings.value.chords.inversions)
                Toggle("Roots on black keys", isOn: $settings.value.chords.blackKeyRoots)
            } header: {
                Text("Chords")
            } footer: {
                Text("Inversions put the 3rd, 5th or 7th in the bass: written on the staff, or as slash chords such as C/E.")
            }
        }
        .formStyle(.grouped)
    }
}

private struct PlayBackSettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        let naming = settings.value.octaveNaming
        let playBack = settings.value.playBack
        Form {
            Section {
                Picker("Exercise", selection: $settings.value.playBack.exercise) {
                    ForEach(PlayBackExercise.allCases, id: \.self) { Text($0.title) }
                }
                if playBack.exercise != .melody {
                    Toggle("Include black keys", isOn: $settings.value.playBack.includeBlackKeys)
                }
                Picker("Lowest octave", selection: $settings.value.playBack.lowestOctave) {
                    ForEach(PlayBackSettings.octaveChoices, id: \.self) { Text(octaveName($0, naming)).tag($0) }
                }
                Picker("Highest octave", selection: $settings.value.playBack.highestOctave) {
                    ForEach(PlayBackSettings.octaveChoices, id: \.self) { Text(octaveName($0, naming)).tag($0) }
                }
            } header: {
                Text("What You Hear")
            } footer: {
                Text("Notes, and the first note of intervals and chords, come from these octaves. Melodies stay on the white keys. Start with one octave and white keys only.")
            }

            if playBack.exercise == .interval {
                Section("Intervals") {
                    ForEach(PlayBackDirection.allCases, id: \.self) {
                        Toggle("Going \($0.rawValue)", isOn: $settings.value.playBack.directions.including($0))
                    }
                    ForEach(Array(PlayBackSettings.intervalChoices), id: \.self) { semitones in
                        Toggle(PlayBackItem.intervalName(semitones).capitalizedFirst,
                               isOn: $settings.value.playBack.intervals.including(semitones))
                    }
                }
            }
            if playBack.exercise == .melody {
                Section("Length") {
                    ForEach(Array(PlayBackSettings.melodyLengthChoices), id: \.self) {
                        Toggle("\($0) notes", isOn: $settings.value.playBack.melodyLengths.including($0))
                    }
                }
            }
            if playBack.exercise == .chord {
                Section("Chords") {
                    ForEach(ChordQuality.allCases, id: \.self) {
                        Toggle($0.title.capitalizedFirst, isOn: $settings.value.playBack.chordQualities.including($0))
                    }
                }
            }

            // Intervals and chords start on a marked key, and are played from there.
            if [.note, .melody].contains(playBack.exercise) {
                Section {
                    Toggle("Play C first", isOn: $settings.value.playBack.playReference)
                    Picker("Octave", selection: $settings.value.playBack.octaveMode) {
                        ForEach(OctaveMode.allCases, id: \.self) { Text($0.title) }
                    }
                    .pickerStyle(.radioGroup)
                } header: {
                    Text("Listening")
                } footer: {
                    Text(playBack.playReference
                         ? "C plays first, so you hear the notes relative to it. That's relative pitch, which anyone can learn."
                         : "Without a reference, finding the first note takes absolute pitch. Try it once the reference version is easy.")
                }
            }
        }
        .formStyle(.grouped)
    }
}

/// "C2–B2" for octave 2, in the chosen naming.
private func octaveName(_ octave: Int, _ naming: OctaveNaming) -> String {
    "\(SpelledPitch(.c, octave: octave).name(naming))–\(SpelledPitch(.b, octave: octave).name(naming))"
}

private struct RangeSection: View {
    let clef: Clef
    @Environment(SettingsStore.self) private var settings

    /// Naturals from C1 to C7: plenty of room for custom ranges on either clef.
    private static let choices = NoteRange(low: SpelledPitch(.c, octave: 1), high: SpelledPitch(.c, octave: 7)).naturals

    var body: some View {
        let naming = settings.value.octaveNaming
        let current = settings.value.rangeSetting(for: clef)
        Section("\(clef.title) Range") {
            Picker("Range", selection: binding(\.preset)) {
                ForEach(RangePreset.allCases, id: \.self) { preset in
                    if let range = preset.range(for: clef) {
                        Text("\(preset.title)  (\(range.low.name(naming))–\(range.high.name(naming)))")
                    } else {
                        Text(preset.title)
                    }
                }
            }
            if current.preset == .custom {
                Picker("Lowest note", selection: customBound(low: true)) {
                    ForEach(Self.choices) { Text($0.name(naming)).tag($0) }
                }
                Picker("Highest note", selection: customBound(low: false)) {
                    ForEach(Self.choices) { Text($0.name(naming)).tag($0) }
                }
            }
        }
    }

    private func binding<T>(_ keyPath: WritableKeyPath<RangeSetting, T>) -> Binding<T> {
        Binding {
            settings.value.rangeSetting(for: clef)[keyPath: keyPath]
        } set: { newValue in
            var setting = settings.value.rangeSetting(for: clef)
            setting[keyPath: keyPath] = newValue
            settings.value.setRangeSetting(setting, for: clef)
        }
    }

    /// Picking a low above the high (or vice versa) is allowed: `NoteRange` swaps the bounds.
    private func customBound(low: Bool) -> Binding<SpelledPitch> {
        Binding {
            let range = settings.value.rangeSetting(for: clef).custom
            return low ? range.low : range.high
        } set: { pitch in
            var setting = settings.value.rangeSetting(for: clef)
            setting.custom = low ? NoteRange(low: pitch, high: setting.custom.high)
                                 : NoteRange(low: setting.custom.low, high: pitch)
            settings.value.setRangeSetting(setting, for: clef)
        }
    }
}

private struct DailySettingsForm: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section("Session") {
                Picker("Length", selection: $settings.value.daily.minutes) {
                    ForEach(DailyPlanner.sessionMinutes, id: \.self) { Text("\($0) minutes").tag($0) }
                }
                Toggle(isOn: $settings.value.daily.followsPath) {
                    Text("Follow my learning path")
                    Text("Once you’ve begun a path, sessions start with its next lesson or practice and otherwise keep to what you’ve met.")
                }
            }
            ReminderSettingsSection()
            ForEach(Instrument.allCases) { instrument in
                Section {
                    ForEach(PracticeMode.practised(on: instrument)) { mode in
                        Toggle(isOn: Binding { settings.value.daily.includes(mode.id) }
                               set: { settings.value.daily.setIncluded($0, mode.id) }) {
                            Label(mode.title, systemImage: mode.symbol)
                        }
                    }
                } header: {
                    Text("Include for \(instrument.title)")
                } footer: {
                    if instrument == Instrument.allCases.last {
                        Text("Each instrument has its own session, which picks a few of its modes: ones you find hard, and ones you haven’t practised for a while. Each part uses that mode’s own settings, or the learning path’s.")
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}

private struct ReminderSettingsSection: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(ReminderController.self) private var reminders
    @Environment(\.calendar) private var calendar
    @Environment(\.openURL) private var openURL

    var body: some View {
        @Bindable var settings = settings
        let reminder = settings.value.daily.reminder
        Section {
            Toggle("Remind me to practise", isOn: $settings.value.daily.reminder.isOn)
            if reminder.isOn {
                Picker("Remind me on", selection: $settings.value.daily.reminder.place) {
                    ForEach(ReminderSettings.Place.allCases, id: \.self) { Text($0.title) }
                }
                DatePicker("Time", selection: time, displayedComponents: .hourAndMinute)
                LabeledContent("Days") {
                    HStack(spacing: 4) {
                        ForEach(0..<7, id: \.self) { offset in dayToggle((calendar.firstWeekday - 1 + offset) % 7 + 1) }
                    }
                }
                if let problem = reminders.problem { problemRow(problem) }
            }
        } header: {
            Text("Reminders")
        } footer: {
            Text(footer(reminder))
        }
    }

    private var time: Binding<Date> {
        Binding {
            let reminder = settings.value.daily.reminder
            return calendar.date(bySettingHour: reminder.hour, minute: reminder.minute, second: 0, of: .now) ?? .now
        } set: { date in
            var daily = settings.value.daily
            daily.reminder.hour = calendar.component(.hour, from: date)
            daily.reminder.minute = calendar.component(.minute, from: date)
            settings.value.daily = daily
        }
    }

    private func dayToggle(_ weekday: Int) -> some View {
        Toggle(calendar.shortStandaloneWeekdaySymbols[weekday - 1], isOn: Binding {
            settings.value.daily.reminder.weekdays.contains(weekday)
        } set: { isOn in
            if isOn { settings.value.daily.reminder.weekdays.insert(weekday) } else { settings.value.daily.reminder.weekdays.remove(weekday) }
        })
        .toggleStyle(.button)
        .accessibilityLabel(calendar.standaloneWeekdaySymbols[weekday - 1])
    }

    private func footer(_ reminder: ReminderSettings) -> String {
        guard reminder.isOn else { return "Reminders skip days when you’ve already practised." }
        if reminder.weekdays.isEmpty { return "Choose at least one day." }
        return switch reminder.place {
        case .thisMac:
            "A notification on this Mac, unless you’ve already practised that day. Reminders are set two weeks ahead each time you use Middle C."
        case .allDevices:
            "Adds reminders to a Middle C list in the Reminders app, which iCloud brings to your iPhone, iPad and Apple Watch. When you practise, the day’s reminder is ticked off. Reminders are set two weeks ahead each time you use Middle C."
        }
    }

    @ViewBuilder private func problemRow(_ problem: ReminderController.Problem) -> some View {
        switch problem {
        case .notAnswered:
            Label("macOS is asking whether Middle C may remind you. If you don’t see the question, look in Notification Center.",
                  systemImage: "questionmark.circle.fill")
        case .notificationsBlocked:
            warning("Notifications from Middle C are turned off.", settingsPane: "com.apple.Notifications-Settings.extension")
        case .remindersBlocked:
            warning("Middle C isn’t allowed to use Reminders.", settingsPane: "com.apple.settings.PrivacySecurity.extension?Privacy_Reminders")
        case .onlyOnThisMac:
            warning("Your reminders are only kept on this Mac. Turn on Reminders for iCloud to get them on other devices.",
                    settingsPane: "com.apple.systempreferences.AppleIDSettings")
        case .failed(let message):
            Label("Reminders couldn’t be set: \(message)", systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
        }
    }

    private func warning(_ text: String, settingsPane: String) -> some View {
        LabeledContent {
            Button("Open System Settings…") {
                if let url = URL(string: "x-apple.systempreferences:\(settingsPane)") { openURL(url) }
            }
        } label: {
            Label(text, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
        }
    }
}

private struct GeneralSettingsForm: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(StatsController.self) private var stats
    @Environment(\.openWindow) private var openWindow
    @State private var confirmingReset = false

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section("Note Names") {
                Picker("Octave numbering", selection: $settings.value.octaveNaming) {
                    ForEach(OctaveNaming.allCases, id: \.self) { Text($0.title) }
                }
            }

            Section {
                LabeledContent("After a correct answer") {
                    DelaySlider(value: $settings.value.delayAfterCorrect, range: 0.2...3)
                }
                LabeledContent("After notes in a row with slips") {
                    DelaySlider(value: $settings.value.delayAfterWrong, range: 0.5...5)
                }
            } header: {
                Text("Next Note")
            } footer: {
                Text("A missed note or chord stays until you find it. After a scale, melody or phrase with slips, a longer pause gives you time to look at them.")
            }

            Section {
                Toggle("Musical Typing", isOn: $settings.value.musicalTypingEnabled)
                LabeledContent("Check your keyboard") {
                    Button("Open Input Monitor…") { openWindow(id: InputMonitorView.windowID) }
                }
            } header: {
                Text("Input")
            } footer: {
                Text("Play with the Mac keyboard: A S D F G H J K L ; for white keys, W E T Y U O P for black keys, Z and X to change octave.")
            }

            Section {
                LabeledContent("Notes practised", value: "\(stats.book.entries.count)")
                if let problem = stats.problem {
                    Label(problem, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
                HStack {
                    if let url = stats.fileURL {
                        Button("Show in Finder") { NSWorkspace.shared.activateFileViewerSelecting([url]) }
                    }
                    Spacer()
                    Button("Reset All Statistics…", role: .destructive) { confirmingReset = true }
                        .disabled(stats.book.entries.isEmpty)
                }
            } header: {
                Text("Statistics")
            } footer: {
                Text("Practice adapts to these: notes you miss or answer slowly come up more often.")
            }
        }
        .formStyle(.grouped)
        .confirmationDialog("Reset all statistics?", isPresented: $confirmingReset) {
            Button("Reset All Statistics", role: .destructive) { stats.resetAll() }
        } message: {
            Text("Accuracy, response times, milestones and your practice calendar will be erased. This can't be undone.")
        }
    }
}

private struct DelaySlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>

    var body: some View {
        HStack {
            Slider(value: $value, in: range, step: 0.1)
                .frame(width: 160)
            Text(value, format: .number.precision(.fractionLength(1)))
                .monospacedDigit()
                .frame(width: 28, alignment: .trailing)
            Text("s").foregroundStyle(.secondary)
        }
    }
}
