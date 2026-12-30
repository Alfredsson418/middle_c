# Practice Modes Roadmap

Where Middle C goes after Note Identification: which practice modes to build next, in what order, and the
shared groundwork they need. Written for whoever builds them, whether that's a human or an agent working from
`AGENTS.md`. [What's next](#whats-next) lists the coming steps in order; only the first is specified. Ideas without a
place in the order are under [Future work](#future-work).

## Principles

- **Order follows the learner.** Read single notes fluently in both clefs, then shapes (intervals, chords,
  scales), then keys and continuous reading. Each step uses skills the previous one trained.
- **Every mode is a sidebar row with the same parts:** a lesson (once written), a practice screen, a
  statistics screen, a Settings tab, and adaptive selection over its own items. Modes don't share state or
  stats.
- **Lessons and practice are independent.** A lesson explains; it never unlocks or changes practice. Its last
  step can offer a "Practise this" button that opens the section's Practice screen.
- **Three kinds of player.** Middle C is for pianists who read sheet music, and equally for those who
  improvise and who make music in a DAW. Fundamentals come first and serve everyone; then each mode and lesson
  shows where its skill matters for improvising (playing by ear, jamming, which notes fit) and for production
  (piano rolls, MIDI, keys and scales in a DAW), wherever that's genuinely useful. Lessons with such material
  carry audience tags (`LessonAudience`: Sheet Music, Improvising, Production), shown as labels, not filters.
- **Build shared groundwork once, right before the first mode that needs it,** not upfront.
- **Every answer is played on the keyboard** (MIDI, Musical Typing or on-screen). No multiple-choice buttons:
  the point is linking the page to the hands.

## Where things stand

| Area | Status |
|---|---|
| Instruments: Piano or Finger Drumming, chosen on top of the sidebar; each with its own modes, daily session and progress, and shared practice days | Done |
| Play Freely (free play, note/interval/chord naming) | Done |
| Finding a missed answer: in every mode at your own pace, what you missed stays, with hints, until you find it; only the first try counts | Done |
| Missed answers come back after a few other questions, and once more later | Done |
| Note Identification (quiz with adaptive selection, stats heatmap, note sets, a few notes at a time, names that fade as they're learnt, timed sprint) | Done |
| First Tunes: sixteen short melodies from C, G, D and A, in four or three beats, either hand, or both with long notes or chords in the left, with the next key lit and finger numbers; then with the band, whose tempo follows how it goes; an easy call and response with three notes; stats per tune and hands | Done |
| Chord Backing: a chord for each bar from a chart, in any voicing, by yourself and then under the melody of a band whose tempo follows how it goes; 19 backings from two chords to seventh chords, a blues and tunes; keys shown with the root lowest or close together; stats per backing | Done |
| Loud and Soft: seven ways of shaping a line (soft, strong, echo, louder, softer, swell, accents), judged by velocity on a scale set up for the player's own keyboard and hands; says what happened and what to try; then balance, a melody in front of the rest in either hand or on top of a chord; stats per shape | Done |
| Keyboard Geography (note name → key, any or given octave, own stats) | Done |
| Play It Back: notes after a reference C, intervals, chords and short melodies by ear; own stats | Done |
| Interval Reading (stacked or melodic, play both notes; stats per interval and direction) | Done |
| Scale Identification: major, minor (natural, harmonic), pentatonic, blues, four modes; in order or any order; stats per scale and degree | Done |
| Scale Practice: scales, arpeggios and broken chords with either hand or both, and thirds, octaves and repeated notes in one hand, with the usual fingers for every major and minor key; how far apart the hands were; up and down one or two octaves at any speed, over a drone; evenness measured without a click, and where you waited; stats per scale | Done |
| Jam: improvising with a band (pop, blues, swing, lo-fi, waltz, bossa nova) whose chords fit the scale, in a short loop, 12-bar blues, AABA or verse and chorus, with fills; the player's own chords, or a bass that follows whatever they play; other rhythms and instruments each time; call and response with the band, from two notes to six | Done |
| Chord Identification: triads (major, minor, diminished, augmented) and sevenths (dominant, major, minor, half-diminished, diminished) as symbols or on the staff, inversions as slash chords; then suspended, sixth, added-ninth, ninth and rarer seventh chords, also by ear and in Endless | Done |
| Key Signatures: name the major or minor key of a signature, or read a note in the key; up to 1–7 sharps or flats; stats per signature and exercise | Done |
| Finger Drumming: finding the pads of a kit, and 13 grooves on a step grid with the click; pad layout per controller, drum-kit sound, Mac keys as pads; stats per pad, groove and drum, with which way each leans | Done |
| Songs: MusicXML import (`.musicxml`, `.mxl`), listening, playing at your own pace or in time, one hand or both, any bars, looped; best runs; dynamics on the page, and after a run how strong the melody and the rest were, and whether the signs could be heard; fitted to keyboards with 88, 76, 61, 49 or 37 keys; 46 pieces that are free of copyright, in three levels | Done |
| Sight-Reading Phrases: 4–8 note melodies in a major key, bass or treble, played in order with a cursor; built around weak notes; stats per key and clef | Done |
| Lessons: player, progress, cheat sheets; 6 for Note Identification, 4 for Keyboard Geography, 5 for Play It Back, 4 for Interval Reading, 10 for Scale Identification, 13 for Chord Identification, 4 for Key Signatures, 5 for Sight-Reading Phrases, 10 for Rhythm Reading, 5 for Scale Practice, 5 for First Tunes, 2 for Chord Backing, 3 for Loud and Soft, 4 for Finger Drumming; audience tags | Done |
| Rhythm Reading: made-up rhythms played against a click on any key; six levels, 2/4 to 4/4 and 6/8 to 12/8, with triplets; calibration per sound output; stats per figure | Done |
| Milestones: more than sixty things worth remembering, from first times to what the statistics rate and measure, in three levels with a badge each, noted quietly as they happen and collected on the Progress page; no points, nothing to lose | Done |
| Two-minute warm-up on the Today page: what the statistics say you know best, in two modes; nothing new, nothing saved beside the answers | Done |
| Looking back on the week, on the Today page: practice, what was learnt, what got faster, milestones, and what to try next; nothing about a slower or shorter week | Done |
| Swing: straight, light or full in Rhythm Reading, with the sign on the staff, a hint when it comes out even, stats of its own and Listen; a Swing band and backing; two lessons on all three later paths; two milestones | Done |
| Endless reading: pieces made up for the right hand, the left or both, in steps that each make one thing harder (about thirty bring something new, then longer and busier without end); the step follows how it goes, both ways, quickly at first; at your own pace or with the beat; results also count in Sight-Reading Phrases; three milestones | Done |
| More of Endless: rhythm (24 steps with something new, among them triplets), playing by ear (33) and chords, alone and in a row in a key (27), each with a level of its own, then longer and busier without end; ear and chords go by rounds of five; an all-round milestone | Done |
| Learning paths: First Steps (9 stages), Sheet Music (19), Going Further (13), Improvising (24) and Producing (20), each stage with lessons, practice in its own setup and a goal, and on Going Further songs that use it | Done |
| Metronome on the Play Freely screen: tempo, accents, volume, beat lights | Done |
| MusicXML export of the rhythm or phrase on screen | Done |
| Input (MIDI, Musical Typing, on-screen), sound (GM piano, Audio Units, MIDI out) | Done |
| Sustain pedal: heard in the sound, with half-pedalling where the instrument knows it; seen in the Input Monitor; ⇧ in Musical Typing | Done |
| Legato and Pedal: seven ways of joining notes, four with the fingers and three with the pedal, judged by when keys and pedal come up; says where the gap or the blur was; stats per way; three lessons | Done |
| Ornaments: crushed and leaning notes, mordents, turns and trills, judged against the player's own beat; signs and small notes in scores, imported songs and lessons, where playing them is up to the player; three lessons | Done |
| Two Against Three: a rhythm in each hand with the click, two over three and four over three, either way round; each hand judged by itself, and it says when one gave in to the other; two lessons | Done |
| Suggested fingers in Songs: for each hand, where it moves; what an imported file has written is kept | Done |
| Harmony and rhythm of longer pieces: lessons on cadences, secondary dominants, changing key, melodic minor, triplets, 6/8 and reading both staves; backings with cadences, borrowed chords and changes of key; triplets and compound time in Rhythm Reading | Done |
| Technique: seven lessons on what the app can't judge (sitting, loose hands, choosing fingers, practising, interpreting, styles, memory and performing), in a section without practice | Done |

G1 is done: answers are judged by an `AnswerJudge` (one note, chord, sequence or pitch-class set), every stats
key carries its mode's prefix, and the sidebar comes from a mode registry. G2 is done too: `StaffView` draws chords
and left-to-right sequences. What's left is below:


| Piece | Today | Limitation |
|---|---|---|
| `PracticeItem` | spelled pitch + clef | one note only |
| `StaffView` | chords, sequences and key signatures | no rhythm; `RhythmStaffView` draws rhythm on one line, without pitch |
| `HeatmapGrid` | built from `PracticeItem`s | each mode lays out its own grid (`HeatmapCell` is shared) |

## Plan

Sizes: **S** = a day or two, **M** = about a week, **L** = several weeks (part-time pace).

| Step | Feature | What it trains | Size |
|---|---|---|---|
| 1.1 | ✓ **Note sets** in Note Identification: landmark notes (C2, C3, F3, middle C, G4, C5, C6), lines only, spaces only, a custom pick from the heatmap | Anchors to read from | S |
| 1.2 | ✓ **Timed sprint**: 60 s, as many as possible, best score kept | Speed once accuracy is there | S |
| 1.3 | ✓ **Keyboard Geography** (new section): a note *name* is shown, play it anywhere or in a given octave | Finding keys without looking | S |
| 1.4 | ✓ **Play It Back** (new section): hear a note, play it back (any octave at first) | Linking sound to keys | S |
| 1.5 | ✓ **Lessons** (below): the lesson player, plus Note Identification's lessons | Understanding before drilling | M |
| 1.6 | ✓ Lessons for Keyboard Geography and Play It Back | Same | S |
| 2.1 | ✓ **Groundwork G1 + G2** (below) | n/a | M + M |
| 2.2 | ✓ **Interval Reading**: two notes on the staff (stacked or one after the other), play both | Seeing a 3rd/5th/6th as a shape; the bridge from notes to chords | M |
| 3.1 | ✓ **Scale Identification** (major, minor, pentatonic, blues, modes): the app names a scale ("E♭ major"), you play its notes | What each scale contains, and how it's spelled | M |
| 3.2 | ✓ **Chord Identification** (triads and sevenths): a chord on the staff, or a symbol like "Am7", play it (any voicing; inversions optional) | Triads, then sevenths, in reading and in the hand | M |
| 4 | ✓ **Key Signatures** (groundwork G3 + mode): identify a key from its signature, and read notes in a key (F♯ in G major with no accidental drawn) | The step from single notes to real sheet music | M + M |
| 5 | ✓ **Sight-Reading Phrases**: 4–8 note melodies in one clef and key, played in order at your own pace, with a cursor | Reading ahead, keeping your place | L |
| 6 | ✓ **Metronome and Rhythm Reading** (below): a steady click, then written rhythms played against it | Playing in time; the groundwork for tempo in every other mode | L |

1.1–1.4 needed no new groundwork: Keyboard Geography and Play It Back share `ModeController<Item>`, a
single-key quiz over their own `QuizItem`. Ear training beyond single notes is under Future work; until then,
musictheory.net's ear trainers cover intervals and chords.

**Interval Reading** comes right after G2 because it costs little once several notes can be drawn, and it
trains the shapes that Chord Identification and sight-reading rely on. Stats are keyed by interval and
direction (`intervals:M3-up`, `-down`, `-stacked`). Answers are the written keys in the written octave (another octave
would be a different shape; matching note names alone would accept an inversion). Only m/M/P qualities plus the
tritone are asked: other augmented and diminished intervals are spellings, not new shapes.

**Scale Identification.** Answer one octave up from the tonic (default) or every tone in any order. Right notes
show their *spelled* name (E♭ F G A♭ B♭ C D); after a miss a hint says which way to look, and you carry on. Start with major
scales around the circle of fifths, then natural minor. Stats are keyed `scales:Eb-major`, and per degree
(`scales:Eb-major:4`) from in-order answers (a wrong note before a degree counts against it). `ScaleType` in
Core gives semitones and letter steps per degree, so spelling follows (pentatonic scales skip letters; the blues
scale's ♭5 shares a letter with the 5th). Each type offers every tonic it can spell with single accidentals,
ordered by accidentals, then round the circle of fifths from its home key; tested over every type and tonic.
More types (melodic minor, locrian, …) are one case each.

**Chord Identification.** A `SpelledChord` spells each tone from `ChordAnalyzer`'s templates (strictly: chords
needing a double sharp or flat, like B+, are left out). Symbols are judged on pitch-class sets; written chords and
slash chords also need the bass. Stats are keyed `chords:A-minor-symbol` / `-staff` (inversions share their
chord's key); the heatmap is roots × qualities per presentation. Sevenths need all four notes and add a third
inversion; C°7 and F°7 need double flats, so they're left out.

**Key Signatures.** Two exercises, both answered with one key. *Name the Key*: a signature on its own and
"Major key?" (or "Minor key?"); play the key note in any octave. *Read in the Key*: a signature and a note
with no sign of its own; play it as the signature makes it, at the written pitch (F on the top line in G
major is F♯5). Signatures up to 2 sharps or flats by default (C, G, D, F, B♭, as in Scale Identification),
up to 7 in settings; reading skips C major, and can ask only the notes the key changes. Stats are keyed per
signature, written as its major key: `keySignatures:name-major-Eb`, `name-minor-Eb` (C minor), `read-Eb`
(every note read in the key shares it). Lessons: what a key signature is, naming the major key (last sharp,
second-to-last flat), minor keys.

**Sight-Reading Phrases** is the mode closest to real playing, and the one the earlier steps lead to. First
version: one clef, quarter notes only, no rhythm judged, in C major plus the keys you've enabled in Key
Signatures. Phrases are generated from steps and small leaps within the selected range and key, biased towards
weak notes from Note Identification's stats.

1. ✓ **Generator** (`PhraseGenerator` in Core): each phrase is built around a focus note picked by
   `WeightedSelector` from Note Identification's stats (read only), so every note in range keeps coming up and weak
   ones come up more. The rest is mostly steps, some 3rds, a few 4ths; it starts on a note of the key's triad and
   ends on the tonic. Major keys only. Needs a range of at least five notes. `PhraseItem` is judged as a sequence at
   the written pitch, with stats keyed per clef and signature (`sightReading:bass-G`).
2. ✓ **Practice screen**: the phrase on the staff with a cursor, each note marked as it's played (after a miss
   the cursor waits, with a hint, and the note ends up orange). Uses Note Identification's range for the clef. Stats keep the time
   per note (`QuizItem.timedNoteCount`), so phrases of different lengths compare.
3. ✓ **Statistics** (keys × clefs), **settings** (clef, phrase length) and three **lessons**, with a new task type for
   playing a melody in order (`LessonTask.playInOrder`).

**Metronome and Rhythm Reading** is the first step where *when* you play counts. Pitch is left out: any key taps the
rhythm, so attention stays on the durations.

1. ✓ **Timing engine and metronome**: `BeatGrid` (beats ↔ time) and `RhythmJudge` (each tap on time, early or late;
   missed and extra notes) in Core, tested with made-up timestamps. `Metronome` schedules its clicks ahead on the audio
   clock and reports when each one is heard. Note events carry the time the key went down (CoreMIDI's packet time, the
   Mac key event's time), not when the app got round to them. `make sound-check` measures the clicks against the grid.
2. ✓ **Rhythm notation and practice screen**: note values, rests, beams and bar lines on a one-line staff; a count-in,
   then play the rhythm over the click and see each note marked early, on time or late. Rhythms are built from
   `RhythmFigure`s (a quarter, two eighths, a dotted quarter with an eighth …), which are also what stats are kept for
   (`rhythm:eighths`); the time stored is how far off the beat the notes were. Four levels, in 2/4, 3/4 or 4/4. No ties
   or triplets yet.
3. ✓ **Latency calibration** (`TapCalibration`: tap along to the click; the median offset is kept per sound output and
   added to the beats the player is judged against), **statistics** (accuracy per figure, and how far off the beat),
   **settings** (how strict "on time" is, the count under the notes) and six **lessons**, with a new task type for
   playing a rhythm with the click (`LessonTask.playRhythm`). `RhythmSession` runs a rhythm for both practice and
   lessons.

### Lessons

Short interactive lessons, in the spirit of musictheory.net's: one idea per step, a drawing that changes from
step to step, and occasional "try it" steps answered on the keyboard. The wording, examples and drawings are
our own.

- **Placement:** a **Lessons** page in each practice mode, next to Practice and Statistics. A mode with several lessons lists them on its Lesson screen, each with a checkmark once done.
- **Player:** one screen shared by every section. Text and a staff or keyboard illustration (the existing
  `StaffView` and `PianoKeyboardView`, with highlighted lines, spaces, keys and labels); Next and Back with
  → and ←; a progress indicator.
- **"Try it" steps:** a prompt judged from a click on the staff ("Click the 2nd line", done) or from the
  keyboard (play one of a set of keys: "Play this note", "Play any F"; or all of them, in any order: "Play
  the four bass landmarks"). Steps can also show a keyboard with highlighted, labelled keys, and play a
  sound; a task with a sound plays it automatically. A wrong answer says what it was and lets you try
  again; nothing is recorded in the statistics.
- **Content as data in Core:** `Lesson { id, title, steps }` and `LessonStep` (explanation or try-it, with an
  illustration description). Pure and tested: every try-it step has a playable answer, every illustration
  fits its staff. Progress (completed lessons, last step) is stored in UserDefaults.
- **First lessons:**

| Section | Lessons |
|---|---|
| Note Identification | The staff · Treble clef · Bass clef · Ledger lines · Grand staff and landmarks · Sharps and flats |
| Keyboard Geography | Groups of black keys · Finding C and F · Sharps and flats on the keys · Octaves and octave numbers |
| Play It Back | High and low · Steps up from C |
| Interval Reading | What is an interval? · Seconds and thirds · Fourths and fifths · Sixths, sevenths and octaves |
| Chord Identification | Triads · Major and minor · Diminished and augmented · Chords in a key · Inversions · Seventh chords |
| Key Signatures | What a key signature is · Naming the major key · Minor keys |
| Sight-Reading Phrases | Reading by shape · Before you play · How melodies move |
| Scale Identification | Whole and half steps · The major scale · G and F major · D and B♭ major · Minor scales · Pentatonic scales · The blues scale · Modes · Scales for improvising and producing |
| First Tunes | Your hand on the keys · Listen and answer · Tunes with all five fingers · Other places for your hand · Both hands together |
| Chord Backing | Chords behind a melody · Small moves |
| Loud and Soft | Loud and soft · Shaping a line · Melody and accompaniment |
| Scale Practice | Playing a scale evenly · Fingers for every key · Scales with both hands · Arpeggios and broken chords · Thirds, octaves and repeated notes · Improvising over a drone |

Each new mode adds its lessons when it's built.

### G1: Generic exercise engine ✓

- **`QuizItem`** in Core: a pitch, a namespaced `statsKey`, and an `ExpectedAnswer` that `AnswerJudge` checks:
  *single note* (optionally any octave); *chord* (exact keys, pitch classes, or pitch classes over a given bass;
  done as soon as everything played matches, otherwise judged when every key is up, so a rolled chord counts
  without a settle timer); *sequence* (ordered; a wrong note counts as a mistake and you carry on); *set* (pitch
  classes in any order, repeats ignored).
- **`Quiz<Item>`** feeds note-ons and note-offs to the judge and keeps its guarantees: it ignores input during the
  reveal and events stamped before the prompt appeared. `InputHub.addEventHandler` delivers releases too.
- **Stats namespaced by mode:** keys are `"<mode>:<item>"`. `StatsBook` is version 2; loading a version 1 file
  prefixes its keys with `noteID:` and keeps the old file as `stats.v1.json`.
- **`WeightedSelector` and `Mastery` work on any `QuizItem`;** each mode owns its heatmap layout.
- **Sidebar rows come from `PracticeMode.all`** (`Views/ContentView.swift`). Settings tabs stay hand-written
  in `SettingsView`: each mode's form is different enough that a registry wouldn't save anything.

### G2: Multi-note notation ✓

- `ChordLayout` in Core (tested): stem direction from the note furthest from the middle line (ties down);
  seconds on the other side of the stem, alternating in clusters; accidentals in columns from the top, sharing
  a column only a 7th or more apart; ledger lines for every head.
- `StaffView(kind:events:cursor:)` lays `StaffEvent`s out left to right by their real width (accidentals,
  flipped heads), growing the staff when needed; per-note colours and a tinted cursor. Still no rhythm: every
  note is a quarter note.
- Snapshot sheet `chords` (`make snapshot`), light and dark.

### G3: Key signatures ✓

- `KeySignature` in Core (a line-of-fifths position, −7…7), derived from a `Scale`'s spelled notes: major,
  natural minor and modes use their own notes, harmonic minor uses natural minor's (the raised 7th is written
  as an accidental), pentatonic and blues have none of their own. It gives the letters in written order
  (sharps F C G D A E B, flats reversed), their standard staff positions in both clefs, the pitch a position
  is read as in the key, and the sign a note needs: none when the key supplies it, a natural sign when it
  leaves the key. Tested over every major and minor key.
- Written signs (`AccidentalSign`: sharp, flat, natural) are separate from what a pitch is (`Accidental`), so
  `ChordLayout` gives natural signs accidental columns like any other sign.
- `StaffView(…, key:)` draws the signature after the clef on every staff and moves the notes along to make
  room; without a key nothing changes. Answers are still compared by MIDI number; only what's drawn changes.
  No carrying of accidentals through a bar yet (there are no bars).
- Snapshot sheet `keys` (`make snapshot`): all 15 signatures in both clefs, and notes and chords in a key.

## What's next

In order. All of these are done. A step is specified when it's about to be built; the order can change.

| Step | Feature | Why here | Size |
|---|---|---|---|
| 7 | ✓ **Daily Practice and reminders** (below) | Ties the nine modes together and makes practice a habit; needs no new notation or audio | M |
| 8 | ✓ **Learning paths** (below): First Steps, Sheet Music, Improvising, Producing, and the daily session that follows them | Lessons and modes are all there, but nothing says where to begin | M |
| 9 | ✓ **More ear training**: Play It Back with intervals, chords and short melodies, with a tonic reference | The Improvising path is thin without it | M |
| 10 | ✓ **Playing at a tempo** (below): sight-reading and scales against the metronome | The timing engine and calibration are ready | M |
| 11 | ✓ **Grand-staff sight-reading** (below): hands together, with real rhythm on the staff | The last piece of notation that Songs needs | L |
| 12 | ✓ **Songs** (below): open MusicXML, listen, then play | Builds on 10 and 11 | L |
| 13 | ✓ **Scale Practice**: a scale over a held tonic drone, every note checked, with evenness measured; plus a free mode to improvise in the scale | Technique, and a place to try scales out | M |
| 14 | ✓ **Statistics overview** (below) with trends over time, and export as CSV or JSON | More useful once there's more history | M |
| 15 | ✓ **Finger Drumming** (below) | Decided: it belongs in the app | L |
| 16 | ✓ **A band to improvise with**: drums, bass and chords in five styles, any scale and tempo, on the Improvise page | Playing should feel like music from the first five notes | M |

### Daily Practice

One short session a day, put together from what needs work, so there's no deciding what to practise.

- **A Today page**, first in the sidebar: today's session, a Start button, and whether today is done.
- **The session:** 5, 10 or 15 minutes, split into blocks of a few minutes, one mode each (switching mode at every question
  would be tiring). Blocks are picked by weakness and by how long ago a mode was practised, among the modes you've
  included. Each uses that mode's own screen, settings and stats, so modes stay independent.
- **At the end:** a short summary per block.
- **A practice calendar** on the Today page: a square per day, darker the longer you practised, like GitHub's contribution
  graph. The stats file keeps minutes and answers per day and mode; days from before that are recovered as "practised"
  from each item's last-seen date.
- **Reminders** (off by default): a time of day and which weekdays, in Settings, either as notifications on this Mac or,
  for iPhone, iPad and Watch, in a "Middle C" list in Apple's Reminders. Nothing on days you've already practised.

Possible steps:

1. ✓ **Groundwork**: practice per day in the stats file (`PracticeHistory`), the calendar on a first Today page, and the
   **session planner** in Core (`DailyPlanner`: picks blocks from the stats, with injected randomness and dates).
2. ✓ **Session** (`DailySession`, `DailyController`): the blocks run on the Today page, each on its mode's own screen
   under a bar with the time left; then a summary. Nothing is cut off when a block's time is up: you go on when ready.
3. ✓ **Reminders** (`ReminderSettings` and `ReminderChanges` in Core, `ReminderController`): set two weeks ahead and
   renewed whenever the app is used. Checked with ad hoc signed apps: notification permission survives a rebuild, but
   access to Reminders doesn't, as macOS ties it to the exact build. A signing certificate of our own would fix that.

### Playing at a tempo

*With the Beat* in Sight-Reading Phrases and Scale Identification (when the scale is played in order): a bar is counted in,
then one note per beat, without waiting. Off by default, as reading at your own pace comes first.

- Any key or Space starts the count-in. After a clean run, a key shows the next phrase or scale and another starts it; after a
  mistake, a key starts the same one again. Runs where nothing was played aren't counted.
- A note is right when both the key and the timing are (`TempoResult`); early and late are marked apart from wrong keys. How
  strict the timing is, and the sound delay, are Rhythm Reading's settings.
- Statistics are the mode's own: a phrase or scale counts as right when every note was. Scale degrees need key and timing.
- Phrases with a written rhythm (step 11) are played as written. Not yet: raising the tempo by itself as accuracy holds.

### Grand-staff sight-reading

1. ✓ **Rhythm in phrases**: *Rhythm* in the phrase options puts the notes in bars, with the note values of a Rhythm Reading
   level (sixteenths left out), in 4/4 or 3/4. At your own pace it's there to read; with the beat it's judged. How long a note
   is held isn't judged. `Score` in Core is the written music (staves, chords, ties, rests, beams), `ScoreView` draws it on as
   many lines as it needs, and `MusicXML` writes it: made for two staves and for Songs as well.
2. ✓ **Both staves**: *Both* next to the clefs. The hands take turns, a bar each, over four bars (`HandsGenerator`).
3. ✓ **Hands together**: a two-bar melody in one hand over long notes in the other. Notes that start together can be played in
   any order at your own pace; with the beat, each is judged by key and by timing (`KeyRun`). The feedback says which hand the
   mistakes were in, and statistics are per key, apart from those of one hand. Not yet: a lesson on reading two staves, as
   lesson steps can't show a `Score`.

### Statistics overview

A **Progress** page in the sidebar: practice time and accuracy over 30 days, 13 weeks or 12 months, for every mode or one,
compared with as many days before; and a row per mode with how many of its items are solid (`PracticeTrend`, `ModeStanding`).
Right and wrong answers per day have been kept since this step, so accuracy starts there; time goes back further. Export
(toolbar, or File → Export Statistics): practice per day and results per item as CSV, or everything as JSON (`StatsExport`).

### Learning paths

An order to learn things in, for those who don't know where to begin. A path suggests; it never locks a lesson or a mode.

- **A path per goal:** First Steps is shared by everyone, then Sheet Music, Improvising and Producing. No paths by level:
  what you already know is ticked off from the statistics, or by hand ("I Already Know This").
- **One path at a time:** a card per path shows how much of it is done; the chosen one's stages are listed, and "Next" follows it.
- **Stages:** a lesson or two and one practice with a goal. The goal is knowing 80 % of what the practice asks: at least three
  correct answers and "Solid" in the statistics, wherever it was practised. Goals stay reached.
- **Practice with the stage's own setup,** on the mode's ordinary screen and into the same statistics, without changing the
  player's settings.
- **Parts:** (1) ✓ the page, First Steps and Producing, with their own setup; (2) ✓ the daily session starts with the path's
  next step, once you've begun a path, and otherwise only uses modes you've met (can be turned off in Settings);
  (3) ✓ Sheet Music; (4) ✓ Improvising, after more ear training.

## Future work

Ideas without a place in the order yet.

- **A graded library** for Endless: pieces that are free of copyright, sorted by the same steps as the reading.

- **Chord Spelling:** play the tones of a chord symbol one at a time.
- **Which Scale?:** a scale is shown or played; answer with its tonic.

Songs and Finger Drumming are in the order above; what's known about them so far:

### Songs

Learn real pieces: import a MusicXML file (exported from MuseScore or another notation program), see it on the
grand staff, hear it, and play it with feedback. Feasible without third-party code, but it's the largest item
here, because it needs everything else first: multi-note notation (G2), key signatures (G3), real rhythm
notation and a timing engine (both in step 6).

**Decided: MusicXML, not MIDI.** MusicXML carries the notation itself (spelling, rhythm, ties, which hand,
sometimes fingering), so nothing has to be guessed. MIDI only says when keys go down and up; turning that into
readable notation means quantising and guessing, and would come later, if at all. The songs that
come with the app are free of copyright and written as text in Core; the user's own files never go into the repo. Possible steps:

1. ✓ **Import and listen (M):** parse a MusicXML subset in Core with Foundation's `XMLParser` (one or two
   staves, notes, rests, chords, ties, key and time signatures; `.musicxml` and compressed `.mxl`). Play it
   through the sound engine at any tempo, with the keys lighting up on the on-screen piano.
2. ✓ **Wait mode (L):** the score on a grand staff with a cursor; the app waits until you play the right notes
   (chords included), then moves on. Self-paced, so no timing engine needed. Loop a passage, hands
   separately. Needs rhythm notation: durations, rests, ties, beams, bar lines.
3. ✓ **Play in time (L):** choose a BPM, a count-in and a metronome; judge each note as on time, early, late,
   wrong or missed; per-passage accuracy and timing, with your best run kept per song.

Not yet: notes shorter than sixteenths, double dots and tuplets other than triplets (a file with them is refused, saying where);
repeats, and changes of clef, key or time signature within a piece (left out, and said so on the song's page); how
long notes are held; hearing the other hand while you play one.

### Finger Drumming

Playing beats on a pad controller (an MPC-style 4×4 grid, or the pads on a MIDI keyboard), the way
producers program drums. It serves the production audience above all. The input layer already works for it:
pads send ordinary MIDI notes, so a pad controller works as any other `NoteInputSource`. The sound is close
too: gs_instruments.dls, already used for the piano, includes a General MIDI drum kit (the percussion bank).
What's new is timing: in drumming, *when* a hit lands matters as much as *which* pad it's on, and today
nothing is judged in time.

**Decided:**

- **General MIDI drum map first:** 36 kick, 38 snare, 42 closed hi-hat, 46 open hi-hat, 49 crash, 51 ride,
  and so on. Which pad sends which note depends on the controller and the DAW's drum kit, so a **pad layout**
  setting maps pads to kit pieces (GM by default; a 4×4 grid from note 36 up is a common default on pad
  controllers). Answers compare kit pieces, so a different layout doesn't change the exercises.
- **A step grid before drum notation.** Beats are shown as a step-sequencer grid (16 steps, a row per kit
  piece), which producers already read. Drum notation (percussion clef, x noteheads for cymbals, a line or
  space per instrument) comes later, if at all.
- **An on-screen pad grid** replaces the piano keyboard in this section, and Musical Typing gets a 4×4 block of
  Mac keys for it (by `keyCode`, as for the piano).
- An instrument of its own, next to the piano, with two modes (`drumPads:`, `drumGrooves:`); lessons tagged `.production` (and `.improvising`
  where they're about jamming).

**Possible steps:**

1. ✓ **Pad Geography (S–M, no timing):** a kit piece is named ("snare", "open hi-hat"); hit its pad. Needs the
   pad grid, the drum-kit sound in `AudioEngineSink`, the layout setting, and lessons: the kit, the GM drum
   map, pad layouts and how DAW drum kits use them. Useful on its own and waits on nothing.
2. ✓ **Timing engine**, shared with Rhythm Reading (step 6) and Songs: the metronome, `BeatGrid`, `RhythmJudge` and calibration
   exist. Left for drums: judging *which* pad was hit as well as when.
3. ✓ **Grooves (M):** a beat on the step grid over the click (basic rock beat, four-on-the-floor, backbeat
   variations, simple fills), looped; every hit judged. Stats per pattern and per kit piece, including whether
   a pad tends to land early or late. Tempo goes up as accuracy holds.
4. **Later:** velocity and dynamics (accents, ghost notes), swung grooves, rudiments split between two hands, and
   reading drum notation. Also a stage on the Producing path, and playing a whole groove with the click inside a lesson.

## Not planned

- **Fingering feedback:** a MIDI keyboard can't tell which finger played a note.
- **Accounts and sync:** everything stays local.

## Open questions

1. ~~Chord Identification~~: decided and done, triads first, then sevenths.
2. ~~Sight-Reading Phrases~~: decided, bass first (the clef being learned); treble as a setting.
3. ~~Scale Identification~~: decided, major first around the circle of fifths; natural minor later (a new
   `ScaleType` case).
4. ~~Finger Drumming and the app's scope~~: decided, it belongs in Middle C.
