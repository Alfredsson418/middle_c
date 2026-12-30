# AGENTS.md

Guidance for coding agents (Claude Code, Codex, etc.) working in this repo. `CLAUDE.md` imports this file.

## What this is

**Middle C**: a native macOS app (Swift 6 + SwiftUI) for practising piano note reading. A note is shown on a
staff, and the user answers by playing it on a USB MIDI keyboard, the Mac keyboard (Logic-style Musical Typing),
or by clicking the on-screen piano. All three are `NoteInputSource`s merged into one stream.


## Toolchain

- **Command Line Tools only, no Xcode.** Never use `xcodebuild`, XcodeGen or `.xcodeproj` files.
- SwiftPM + `scripts/bundle.sh` (wraps the binary into `build/MiddleC.app`). Deployment target macOS 15.
- Swift 6 language mode, so strict concurrency checking is on. Fix warnings; don't silence them.
- **No third-party dependencies** unless clearly justified and agreed with the user first.

## Commands

```sh
make build              # swift build (CONFIG=release for release)
make run                # bundle + launch; logs go to this terminal
make run ARGS=--debug   # also enables the fake input source
make test               # swift test (adds the CLT Testing.framework paths, see below)
make bundle             # build/MiddleC.app
make install            # release build, copied to /Applications/Middle C.app (INSTALL_DIR=... to change)
make snapshot           # renders staff, keyboard, heatmap (light/dark) to build/snapshots/*.png (ONLY=songs for some of them)
make sound-check        # loads built-in piano, every AU instrument, MIDI virtual port, metronome timing; plays nothing
make band-samples       # every style of the improvising band as build/band/*.wav, to listen to
make clean
```

Always run tests through `make test`. Under Command Line Tools, SwiftPM doesn't search the directory where
`Testing.framework` lives, so plain `swift test` fails with `no such module 'Testing'`. The Makefile adds
`-F`/`-rpath` flags only when `xcode-select -p` points at CommandLineTools.

## Layout

- `Sources/MiddleCCore/`: pure logic: pitch model, clefs and staff geometry, Musical Typing mapping, MIDI UMP
  parsing, quiz state machine, stats, weighted selection. **No AppKit, SwiftUI, CoreMIDI or AVFoundation
  imports.** Anything that can be tested goes here.
- `Sources/MiddleC/`: the app: SwiftUI views and adapters for system APIs (CoreMIDI, NSEvent, AVAudioEngine).
- `Tests/MiddleCCoreTests/`: Swift Testing (`import Testing`, `@Test`, `#expect`), not XCTest.

## Conventions

- **Native look and feel.** It should look and behave like a first-party Apple app:
  - Standard SwiftUI controls and layouts (`NavigationSplitView`, `Form` with `.formStyle(.grouped)`, toolbars,
    a `Settings` scene opened with ⌘,).
  - SF Symbols, system fonts, semantic colours (`.primary`, `.secondary`, `.tint`, system green/red for
    right/wrong), materials. Automatic light/dark mode.
  - On a page that scrolls, use `PageGrid`, not `LazyVGrid`: a lazy grid guesses the height of rows off screen, and the page jumps when
    they come into view. Lazy stacks are for long lists of equal rows.
  - No custom window chrome, hard-coded colours or web-style UI. Custom drawing is limited to the staff and
    piano keyboard (`Canvas`), and even those use system colours.
- **Concurrency.** View models are `@Observable @MainActor`. CoreMIDI callbacks run on CoreMIDI's own thread:
  build those blocks in `nonisolated static` functions so they aren't inferred `@MainActor`. A `@MainActor`
  closure called off the main thread traps at runtime in Swift 6. Yield to `AsyncStream.Continuation`
  (`Sendable`) on the hot path, then hop to the main actor for state.
- **Screen sleep**: macOS doesn't count MIDI as activity, so `InputHub` tells `ScreenWake` about every note, which keeps the
  screen on until ten minutes after the last one. Modes needn't do anything.
- **Pitch.** Keep the MIDI number separate from the spelled pitch (letter, accidental, octave). Staff position
  comes from the spelled pitch (diatonic steps), never from the MIDI number. Answers compare MIDI numbers, so
  enharmonics count as correct.
- **Musical Typing** maps by physical `keyCode` (layout-independent, as in Logic), not by characters. It must
  not react while a text field has focus, and it ignores key repeats.
- **Middle C is Next** where a screen has a way on and the key isn't an answer: `.goesOnWithMiddleC` on the view (the one in front gets it),
  and a `MiddleCHint` by the button. Not in practice, where it's an answer or starts the next run.
- **A missed answer is found, not judged**, in every mode at the player's own pace. Where a miss ends the answer (one note, or notes
  together), `AnswerSearch` keeps the question until it's found; the first try alone goes into the stats. Notes in a row wait for the
  right one anyway (`AnswerJudge.missesInARow`, `nextKeys`). Either way a hint says what was played and where to look, and the second
  miss marks the keys. A new mode's item is a `HintingItem`; views show `ModeController`'s `hint`, `marks`, `tint` and `showsAnswer`.
  Keep the wording descriptive ("That was E"), without "wrong", red or a cross; notes that took another try are orange. Only sprints
  and playing with the beat, where there's no second try, mark misses in red.
- **Missed answers come back**: `Comebacks` (Core) asks a missed item again after three other questions, then after eight. The mode
  controllers consult it before `WeightedSelector`. Off (`missedComeBack: false`) where items are only good once, as phrases are.
- **Persistence**: stats are Codable JSON in `~/Library/Application Support/<bundle id>/stats.json`, written
  atomically (not SwiftData); `--debug` runs use `<bundle id>.debug/` so fake answers never touch real data.
  Settings aren't kept apart: a debug run changes the player's own, so to try settings out, use a copy with another bundle id.
  Settings are JSON in UserDefaults with hand-written decoding that defaults missing keys: keep that pattern
  when adding settings fields.
- **README screenshots** (`docs/images/*-{light,dark}.png`; on a Retina display, all but `screenshot-*` scaled to 1280 pixels wide; without one they come out 960 wide, never scale up) are real window captures, not snapshots:
  launch with `--open noteID.practice` (with fake input, set `MIDDLEC_DEBUG=1`: `--debug --open …` opens no window) (light: run the binary with `-NSRequiresAquaSystemAppearance YES`, then
  `open build/MiddleC.app` to bring it to the front, since an inactive window greys its controls), and
  `screencapture -l <window id> -o`. Needs Screen Recording permission. `ImageRenderer` and `cacheDisplay` can't
  draw the sidebar and toolbar materials. Use a copy with another bundle id and made-up stats, never the user's own.
  The window is 960 × 720 points (the sidebar scrolls a little at that height); take light and dark of the same screen.
- **App icon**: drawn by `scripts/make-icon.swift`. After changing it, renew the README's copy, `docs/images/icon.png` (the
  256-pixel size).
- **Check drawing changes with `make snapshot`** and look at the PNGs (`Sources/MiddleC/Snapshots.swift` defines
  the sheet; add cases there for new notation; `chords` covers multi-note layout). Multi-note layout (stems, seconds, accidental columns) is
  `ChordLayout` in Core; `NotationDrawing.drawChord` only turns it into points. Clefs and accidentals are glyph outlines from Apple Symbols
  (ships with macOS), mapped onto staff positions by bounding box; the grand-staff brace is a drawn path.
  Key signatures are `KeySignature` in Core (positions, and which sign each note needs); `StaffView(…, key:)`
  draws them, and the `keys` sheet shows every one.
- **Music with note values** is a `Score` (Core: events on one staff or two, in ticks, 12 to a quarter), drawn by `ScoreView`;
  `ScoreEngraver` decides spacing and line breaks, and beams and stem directions come from Core. `StaffView` stays for single
  notes and exercises without a rhythm. The `score` snapshot sheet shows both hands, ties, rests and line breaks.
- **Sound** (`Sources/MiddleC/Sound/`): one `NoteSink` interface; `AudioEngineSink` (AVAudioEngine with the GM
  piano from gs_instruments.dls, or an Audio Unit instrument loaded in-process so plugin editors work; plugin
  state persisted per plugin) and `MIDIOutputSink` (virtual source "Middle C" or a destination, MIDI 1.0
  `MIDIEventList`). MIDI output must never loop back as input: the virtual source is excluded from input and
  `LoopbackGuard` drops matching MIDI input within 150 ms. Logic's own instruments can't be hosted outside Logic.
- **Sustain pedal**: `InputEvent` is a note or a `PedalEvent`, in one stream, as their order matters. `InputHub` keeps `pedal` and
  tells the sound (`NoteSink.sustain`, as controller 64, so half-pedalling works). Answers are keys, and those are let go as usual while it's down, so
  only what's about the pedal listens (`addPedalHandler`). ⇧ is the pedal in Musical Typing. It sounds where its keyboard's notes are echoed, and goes through `LoopbackGuard` too.
- **Timing** (`Sources/MiddleCCore/Timing/`, `Sound/Metronome.swift`): everything is on `ContinuousClock`; `HostClock`
  converts to and from host time. `NoteEvent` times are when the key went down, not when the event arrived. Judge
  playing against `Metronome.grid` (when each beat is *heard*), never against timers. Clicks are scheduled ahead in
  samples; `make sound-check` measures them against the grid.
- **Practice history** (`Sources/MiddleCCore/Daily/`): `StatsBook.record` also adds the answer to its day and mode, so every
  mode must record through it (or call `history.record`, as rhythm runs do). Pass whether it was right, for the
  accuracy on the Progress page. Days are local-date strings; pass the
  `Calendar` in.
- **Milestones** (`Sources/MiddleCCore/Milestones/`): `Milestone.all` is data: words, a symbol and a rule over `Milestone.Facts` (stats, lessons, paths);
  one that's counted gives a `Count`, shown as "6 of 9".
  Its `Level` (starting, further, mastery) is how much it takes, and gives the badge its shape as well as its colour.
  `StatsBook.keep` stores each once, with its day, and nothing takes it away. What the stats don't show is an `Event`, noted with
  `StatsController.note`. `MilestoneController` shows a notice, except for what was already true at launch. No points, no days in a row,
  nothing that can be lost: keep it that way.
- **Daily session**: `DailySession` (Core) is the state and clock, saved in the stats file; `DailyController` follows answers
  through `StatsController.addAnswerHandler`, so modes know nothing about it. A new mode takes part by being in `PracticeMode.all`. On a learning path
  (`DailyPath.swift`) the first block is the path's next step, and a block's `stage` means practice with that stage's setup.
- **Looking back** (`Daily/LookBack.swift`): averages don't say what they were, so `StatsBook.beginWeek` keeps what was known and how fast
  before a week's first answer (two weeks at most). Anything that records must call it first, as `StatsController` does. The card only
  mentions gains.
- **Warm-up**: `WarmUp` (Core) plans two minutes of what's learnt already. It's a `DailySession` too, but never saved, and runs on the path's
  controllers with `PracticeSettings.onlyItems`, which `asking(_:)` narrows a mode's items to. Modes with one-key or one-chord answers only.
- **Learning paths** (`Sources/MiddleCCore/Paths/`): `LearningPath.all` is data: stages of lesson ids and a `PathPractice`, whose
  `setUp` must set everything in its mode that decides what's asked (`LearningPathTests` checks this). `PathController` runs that
  practice on a second set of mode controllers over an unsaved `SettingsStore`, so the player's settings never change; tempo,
  click volume and calibration are copied back. A new mode needs its controller there and its keys in `statsKeys(ofMode:)`.
  Practice screens leave out controls that change what's asked when `\.hasFixedSetup` is true.
  A stage can suggest `songs` that come with the app (not part of its goal): choose pieces that really use what it's about, easier before harder.
- **Reminders**: `ReminderController` brings either `MacReminders` (notifications) or `AppleReminders` (EventKit) in line with
  the settings; what to add, tick off or remove is decided in Core (`ReminderChanges`). Only touch reminders with our title
  in our own list. Off in `--debug`. Permission questions can stay unanswered for long, so never wait for them in an update.
  To test live, use a copy with another bundle id inside the project folder.
- **Rhythm** (`Sources/MiddleCCore/Rhythm/`): `RhythmPattern` is bars of `RhythmFigure`s; onsets, beams and stats all come
  from the figures. `RhythmStaffView` draws it; rests and flags are our own paths (no macOS font has them). The
  `rhythm` snapshot sheet shows every figure. `RhythmSession` runs one rhythm (count-in,
  judging, listening) for practice (`RhythmController`) and lessons. The time in rhythm stats is the distance from
  the beat, so show it with `Mastery.Measure.beatDistance`. Calibration is stored per sound output UID.
  It's a `BeatSession` of a `TimedRun`: `RhythmRun` judges when, `KeyRun` which key as well, for any number of notes at once.
  **Swing** is a pattern's `feel` (`RhythmFeel`): `onsets` are where notes are written, `heardOnsets` where they're played, so use those for anything
  in time. What swing moves has its own stats (`rhythm:swing:eighths`, `RhythmFigure.statsKey(_:)`). Only levels with eighths and nothing
  shorter swing (`RhythmSettings.heardFeel`).
  **Compound time**: figures with `isCompound` fill beats of a dotted quarter, and a pattern has either those or the others. Use `ticksPerBeat`,
  `timeSignature` and `count(atTick:)`, never 4 or a quarter; `beatsPerBar` is 2 in 6/8, and the tempo counts dotted quarters.
  Modes played with the beat give their `ModeController` a `pace`; it then runs a `KeySession` of its own and judges with
  `TempoResult` instead of `AnswerJudge`.
- **Both hands**: a `PhraseItem` with `hands` has a two-staff `Score`; `HandsGenerator` makes it up. Notes that start together
  are a moment (`moments`), answered with `ExpectedAnswer.groups`. The `hands` snapshot sheet shows both kinds.
- **Scale Practice** (`Sources/MiddleCCore/ScalePractice/`): `RunFigure.isForOneHand` (thirds, octaves, repeated notes) is one octave for a single hand;
  thirds and octaves have a `writtenAbove`, played with `written`. `ExpectedAnswer.run` is a sequence that stays in the octave it starts in.
  A `ScaleRunItem` is a scale, an arpeggio or broken chords (`RunFigure`), for one hand or both (`RunHands`; both are `.groups`, as written, and
  `StaffEvent.isWithPrevious` draws the lower hand under the upper). Its stats key gets a suffix for all but a right-hand scale. `RunFingering` has the
  usual fingers for major and minor keys, but for thirds only where the thumb stays on white keys; `ScalePracticeTests` checks that they can be played.
  `Evenness` needs no click: it compares `Attempt.onsets` with the steady pace that fits them best. Its stats keep the unevenness
  (`QuizItem.statsTime`) where others keep seconds, so show it with `Mastery.Measure.unevenness`. `Drone` has an audio engine of its
  own.
- **Jam** (`Views/JamView.swift`; Core in `ScalePractice/`): improvising with a band, and call and response. A page of its own like Songs, not a
  `PracticeMode`: nothing there is scored or recorded. Its scale and band are `JamSettings`, and each kind of help is a
  `JamHint` the player can switch off: new help there needs one. A mode's practice page can go there with
  `\.openPage`, which is nil in a daily session and on a path.
  The band there is a `BandTune` (Core: a chord for each bar, built from the scale, and what each part plays) that `Band` renders to a
  buffer and loops (`BandRenderer` renders one at a time: CoreAudio crashes when two samplers load a bank at once); `BandTests` checks that every chord fits its scale, and `make sound-check` that every style sounds.
  `BandForm` (Core) is how long it goes on: a short loop, 12-bar blues twice, AABA, verse and chorus, or the player's own chords (degrees, so they follow the scale), as `BandSection`s with an `Energy` that
  decides how full the band plays. `BandPatterns` is data: bars that take turns, and fills that end sections. Everything else (First Tunes, Chord
  Backing, call and response) uses the loop, without fills. `BandVariation` picks progression, patterns and instruments, another each time the
  band starts to improvise or for call and response; 0 is the usual one, and all that First Tunes and Chord Backing use. A style's instruments are in `BandRenderer.program`, its room, tone and tape or record sound in `BandTone`, and pop and lo-fi have synthesised drums (`BandDrums`); velocities vary by place, never
  at random, so a tune always renders the same.
  With `BandForm.follow` the chords are the player's: `ChordListener` finds them, and `BassFollower` (Core) decides each bass note just ahead of time
  and moves it when a chord comes late. `Band` plays those on a live sampler, by `grid`; only the drums are rendered. `make sound-check` measures it.
  The style decides the beats in a bar (`beatsPerBar`: a waltz has three) and how long a turn is in call and response (`phraseBeats`).
  Call and response is on the same page, and isn't recorded either: `CallAndResponse` (Core) makes up the phrases and decides what comes
  next, `CallController` schedules them on `Band.grid`, which follows the audio device's clock (the Mac's drifts away from it).
- **Small steps** (`Practice/SmallSteps.swift`): with the note set `.growing`, Note Identification asks `PracticeSettings.asked(stats:)`, three
  notes and one more as they're learnt; `candidates()` is still all that can come up, for goals and the keyboard's range. `namesFade`
  shows a note's name above it, then only on its key, then not at all. Both are worked out from the stats, never saved, and off in a sprint.
  First Steps sets both.
- **First Tunes** (`Sources/MiddleCCore/FirstTunes/`): `Tune.all` is data: a line of letters with note values, a chord per bar, all on five
  white keys from its `HandPosition` (`FirstTunesTests` checks that), and the band's style. Only melodies that are traditional or long out
  of copyright, or our own (`isOurs`).
  With both hands (`TuneHands.both`, `.chords`) the left holds what lies under it of the bar's chord, so nothing about it is written per tune. `TuneController` waits
  for each note by itself, and with the band judges a `KeyRun` per round on `Band.grid`; nothing is red there, as it's for beginners.
  `FollowingTempo` (Core) decides each round's tempo from the one before; `Band.getReady` renders what it could be, and `goOver` changes
  at the end of a round without a gap (`make sound-check` measures it).
  A round only goes into the tune's stats when every note was found. "Answer the Band" is `CallAndResponse` with `isEasy`.
  The daily session leaves the mode out until it's been opened (`DailyPlanner.waitToBeOpened`). The `first-tunes` snapshot sheet shows it.
- **Music for both hands in a lesson** is a step's `score` (`ScoreIllustration`, a text per hand as in the included songs), with Listen; its
  `task` is playing it, with notes together in any order. The `lesson-scores` snapshot sheet shows them.
- **Melodic minor** (`ScaleType.melodicMinor`) is the way up; down is natural minor, so Scale Practice only goes up in it.
- **Chord Backing** (`Sources/MiddleCCore/Backing/`): `Backing.all` is data: a chord per bar, a style and a scale; the melody is made from the
  chords, or is a tune's. The band leaves the chords out (`BandTune.hasChords`, `melody`), as it can on the Jam page (`BandSettings.playsChords`). By yourself it's `ExpectedAnswer.chords`, any
  voicing, together or broken; with the band `BackingRun` judges by the bar, so any rhythm counts. The `backing` snapshot sheet shows it.
- **Kinds of chords**: `ChordQuality.Group` sorts them, and decides their lesson and where they stand in menus and settings. Use a quality's
  `tones`, not its template's: a 9th belongs on top, an octave up. Chords with one have fewer inversions (`inversionCount`). A new kind needs
  its group, a tip in Endless for chords and for ear, and a lesson that explains its symbol. The improvising band keeps to triads and sevenths.
- **Loud and Soft** (`Sources/MiddleCCore/Dynamics/`): `ShapeReading` judges a line's velocities on the player's own `TouchRange` (set up on
  the practice screen) and puts it into words. Musical Typing has no touch, so its notes aren't judged; the on-screen piano has (lower on
  a key is stronger). `Shaping.balances` are several notes at once with a melody in front (`Balance`); they're off until picked, as beginners start here.
  It has no time (`Mastery.Measure.none`). The daily session leaves it out without a MIDI keyboard. The `dynamics`
  snapshot sheet shows every shape and its signs.
- **Legato and Pedal** (`Sources/MiddleCCore/Connection/`): `ConnectionRecorder` takes down when keys and pedal go down and come up, and
  `ConnectionReading` judges that against how the line is meant to be joined (`Joining`), in words. `ConnectionItem.example` is how it could be played: the
  chart, Listen and the tests use it. It has no time either. A lesson's `.pressPedal` never holds anyone back, as not everyone has one.
  The `connection` snapshot sheet shows every way.
- **Two Against Three** (`Sources/MiddleCCore/CrossRhythm/`): `CrossRun` is a `TimedRun` of two `RhythmRun`s, one per hand, so a note of one is never taken for one
  of the other; keys below E4 are the left hand's. The tolerance is never wider than 40% of the gap between the hands. `CrossRun.gaveIn` finds the usual
  slip. Bars with a cross rhythm (`Score.crossedBars`) are engraved true to time, in songs too. Its time is the distance from the beat (`Mastery.Measure.beatDistance`), and it uses the strictness and calibration of Rhythm Reading. The
  `cross-rhythm` snapshot sheet shows every one.
- **Ornaments** (`Notation/Ornament.swift`, `Sources/MiddleCCore/Ornaments/`): a `Score.Event` can have an `ornament` and `graces`; `Decoration.strikes` is
  a usual way to play them, used by every Listen. In songs their keys are `free`: neither asked for nor counted as slips, in `SongWalk` and `KeyRun`.
  In text: `E4:tr` (`:m`, `:i`, `:s` for mordent, upper mordent, turn), `(D4)E4` crushed, `{F4}E4` leaning. The mode asks a short line with one ornament;
  `OrnamentRecorder` takes a trill of any length, begun on either note, and `OrnamentReading` judges against the beat of the plain notes. It has no
  time (`Mastery.Measure.none`). The `ornaments` snapshot sheet shows every kind.
- **Technique** (`TechniqueLessons`) is lessons about what the app can't judge: posture, tension, fingers, practising, interpretation. It's a
  `PracticeMode` without `practice`, so nothing is asked or recorded: use `PracticeMode.practised(on:)` where that matters (daily session, Progress).
  Each step says what to look, feel or listen for, and may show a `symbol`. Say plainly that the app can't check it, and that pain means stop.
- **Endless** (`Sources/MiddleCCore/Endless/`): one page with four `EndlessSkill`s, and a level for each `EndlessTrack` (reading has one per
  hand and one for both) in `StatsBook.endlessLevels`. Steps are data: an `EndlessPlan` per track, an ordered list of `EndlessChange`s that each
  make one thing harder, then longer and busier for ever. A step's demand is all that may come up, and what's new surely does:
  `EndlessTests` and `EndlessSkillTests` check that for every step. `EndlessLevel` moves both ways, after pieces (reading, rhythm) or after
  rounds of five questions (ear, chords); `furthest` only grows, by playing well and never by choosing. It never changes other modes' settings.
  Results go into the history as `endless` (`QuizItem.historyMode`) and into the stats of the ordinary mode; only what that mode doesn't have
  gets a key with `endless:`. `ReadingComposer` makes the reading pieces. Rhythm has its own `EndlessRhythmController`; the others are
  `ModeController`s. Of the triplets only `eighthTriplet` comes up here, and nothing in compound time; rhythms from here have no MusicXML export.
  It's a `PracticeMode` without a group (its own row, no lessons or statistics page). The daily session leaves it out until it's been opened. The
  `endless` and `endless-more` snapshot sheets show it.
- **Songs** (`Sources/MiddleCCore/Songs/`): `Song(data:name:)` reads MusicXML into a `Score`. What it can't show is either refused with
  the bar's number or listed in `omissions`; never dropped silently. Its files come from anywhere, so never trust a length or count in
  them. `SongPassage` turns bars and hands into keys to press (ties and doubled notes are one key), `SongWalk` judges at the player's own
  pace and `KeyRun` in time. A `Score` counts in its time signature's beats (`beatUnit`), its bars can differ in length, and a staff can
  have two voices. Songs are drawn a line at a time (`ScoreLineView`). The `song` snapshot sheet shows all that.
  55 come with the app: `IncludedSong.all` is data, a text per hand (the notation is described on `IncludedSong`), in a file per level and kind. Only tunes that are
  traditional or whose composers died long enough ago, with left hands of our own or the notes as the composer wrote them, never another
  arranger's. Check notes against a public edition (Mutopia, for one). `IncludedSongTests` checks bars and reach; the `songs-easy-1`, `-medium-1`, `-hard-1` … sheets draw them.
  Write the notes where the composer did, over all 88 keys: `Score.fitted(to:)` (`KeyboardSize.swift`) makes a song fit the player's keyboard
  (`SongSettings.keyboard`), whole bars by octaves first, then single notes. It works on imported songs too, and never changes what's stored:
  `SongController` fits on opening. The `songs-fitted` sheet shows a piece before and after. What's left out goes in `omissions`. An id names its best runs: a song that gets longer gets a new one
  (`twinkle-2`), as a best run of the short one says nothing about it. Take sources only from public-domain editions, not Creative Commons ones that ask for more.
  `Score.dynamics` are the letters and wedges on the page, read from MusicXML or a piece's `dynamics` text (the composer's own, from a public-domain
  edition; none where it has none). `SongTouch` says after a run how strong it was, on the player's `TouchRange`: the top line against the rest, the signs, or
  where it led to. It describes and never lowers the score. The `song-touch` sheet shows it.
  `SongFingering` suggests fingers: the least effort for each hand, keeping what a file has written (`Score.Note.finger`). It shows only where the hand
  moves, is off until chosen, and is always called a suggestion. The `songs-fingers` sheet shows it.
  It isn't a `PracticeMode`: its history is under `songs`, its best runs in `StatsBook.songBests`.
- **Finger Drumming** (`Sources/MiddleCCore/Drums/`): everything is judged as a `DrumPiece`, never as the note that came in: `PadLayout`
  (the player's own, set up on the practice screen) turns one into the other, and `piece.note` stands for the piece from there on.
  `Groove.all` is data, a row of `x` and `.` per piece; `GrooveTake` repeats one and is judged by `KeyRun`. A screen with pads uses
  `.playsPads(layout)`: the Mac's keys are then pads, and hits sound `DrumKitSink` (or channel 10 over MIDI) instead of the
  piano. Two modes share `DrumController` and `DrumSettings`: `drumPads` (timed to find the pad) and `drumGrooves` (a key per groove,
  and `drumGrooves:hit:` per drum, by distance from the beat). Keep what changes with every hit in small views of its own, so redrawing doesn't delay the next
  hit's sound. Lessons use `groove:`, `pads:` and `.hitPads`. The `drums` snapshot sheet shows it.
- **MusicXML** (`Sources/MiddleCCore/Export/MusicXML.swift`): element order matters. `make snapshot` writes examples to
  `build/snapshots/*.musicxml`; validate them against the official MusicXML 4.0 XSD after changing the writer.
- **Lessons are written for three kinds of player**: pianists reading sheet music (classical or not), players
  who improvise, and people producing music in a DAW (Logic, piano rolls, MIDI). For every lesson, new or
  revised:
  - Fundamentals first, in plain words. Then, where it's genuinely useful (not in every lesson), a step on what
    the skill means when improvising (playing by ear, which notes fit, chord tones, jamming) or producing (piano
    roll semitones, MIDI note numbers, DAW conventions such as Logic's C3, scale snapping, keys of samples).
  - Tag lessons with that material: `audiences: [.sheetMusic | .improvising | .production]` (`LessonAudience`).
    Untagged means fundamentals for everyone. Tags are labels in the lesson list, never a filter.
  - Keep facts checkable and general: describe sounds and uses ("power chord", "blue note") rather than
    naming songs; name DAW features only when sure they exist. Wording, examples and drawings are our own.
  - Rhythm drawings are `RhythmIllustration`s; `.playRhythm` steps are played with the click and let you go on after two
    tries, so a delay in the headphones can't lock anyone out.
  - Every try-it step must be playable and match what's drawn; `LessonTests` checks lessons in `.all`.
  - Every new lesson for the piano goes on a learning path too: into a stage it belongs to, or a stage of its own with something to practise,
    on each path it's useful for (`LearningPaths.swift`). `LearningPathTests` fails for one that's on no path; if it has no place there,
    list it in `leftOut` with the reason. Drum lessons have no path yet.
  - Think about a milestone whenever there are new lessons or something new to practise: usually one for the first time (`starting`) and one for having
    mastered it (`mastery`), decided from the stats if they show it (`Milestone.swift`).
  - Every lesson has a `cheatSheet` (3–7 term/detail rows, at most one staff, keyboard or rhythm drawing) that sums up
    only what the lesson teaches. It opens from the lesson list and the player's toolbar; `make snapshot`
    renders them all in `cheatsheets-*.png` (a sheet over 16,384 pixels tall isn't written: split it), and a printed page in `cheatsheet-print.pdf` (⌘P prints via `CheatSheetPrinter`).
- **Instruments** (`Instrument` in Core): the menu on top of the sidebar decides which modes, daily session and Progress are shown;
  `Instrument(mode:)` says which one a mode belongs to. The history is shared, so the calendar and days in a row count everything.
  A new instrument is a case there, its modes in `PracticeMode.all` and a symbol. Opening a page brings its instrument along.
- **App structure**: under the instrument menu, the sidebar is Today (daily practice), Learning Path and Endless (piano), Progress (every mode's statistics over time, Swift Charts), Play Freely, Jam and Songs (piano), then one row per practice mode under the headings of
  `PracticeMode.Group`. A mode's Lessons, Practice and Statistics are switched in the `PageBar` under the toolbar, and
  each mode remembers its page. Modes are registered in `PracticeMode.all` (`Views/ContentView.swift`); the sidebar and
  detail view are built from it. The Input Monitor is a window of its own; while it's in front `InputHub` holds back
  note-ons from the modes (`addPauseHandler` for what else has to stop). See `docs/ROADMAP.md`. A new
  practice mode is an entry there plus its own Settings tab, controller (`ModeController<Item>` for single-key
  answers, over its own `QuizItem`; multi-note answers use `QuizItem.expectation` and `AnswerJudge`), nested
  settings struct, and its lessons as data in `Sources/MiddleCCore/Lessons/`. Keep modes independent (own state,
  stats keys prefixed with the mode, e.g. `geography:`).
- Randomness is injected (`some RandomNumberGenerator`) so tests can use a seeded RNG.

## Process

The work follows milestones: (1) input layer + debug view, (2) pitch model + tests, (3) staff rendering + an on-screen piano keyboard (Canvas) that shows the
Musical Typing key caps on the piano keys it plays (following the Z/X octave shift) and highlights held notes,
(4) quiz loop, (5) persistence + adaptive selection, (6) stats view, (7) sound. Commit after each milestone
with a clear message. Run `make test` and `make build` before committing.

## Git

- **`main` always works.** It's what gets installed and pushed. New work goes on a branch; only small fixes to these
  instructions or the docs go straight to `main`.
- **One branch per feature**, named for what it does: `feature/ear-training`, `fix/late-clicks`, `docs/readme-screenshots`.
  Start it from `main`. If it needs a feature that isn't merged yet, start it from that branch and say so in the first
  commit message.
- **Commits** are small and complete: each one builds and passes the tests. The first line says what changed for the player or
  the code, in under 72 characters; why goes in the body. Tests, the roadmap, README and this file change in the same branch as
  the feature.
- **Before switching branches**, commit, so nothing is left lying around. Look at `git status` before `git add`, and add files
  by name or folder. Never add `songs/` (the user's own files), build products or anything personal.
- **Merging, pushing and installing are the user's decision.** Ask first, each time. Merge with `git merge --no-ff` so a feature
  stays one unit, run `make test` and `make build` on the result, then delete the merged branch.
- **Never** force-push, rewrite commits that were pushed, or discard changes you didn't make.
