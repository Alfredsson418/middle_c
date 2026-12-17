# Practice Modes Roadmap

Where Middle C goes after Note Identification: which practice modes to build, in what order, and what shared
groundwork each one needs. Written for whoever builds them next, whether that's a human or an agent working
from `AGENTS.md`.

## Principles

- **Order follows the learner.** Read single notes fluently first (both clefs), then shapes (intervals,
  chords), then scales and keys, then continuous reading, then the ear. Each phase uses skills the previous
  one trained.
- **Every mode is a sidebar section with the same parts:** a practice screen, a statistics screen, a Settings
  tab, and adaptive selection over its own items. Modes don't share state or stats.
- **Build shared groundwork once, right before the first mode that needs it,** not upfront.
- **Every answer is played on the keyboard** (MIDI, Musical Typing or on-screen). No multiple-choice buttons:
  the point is linking the page to the hands.

## Where things stand

| Area | Status |
|---|---|
| Piano (free play, note/interval/chord naming) | Done |
| Note Identification (quiz, adaptive selection, stats heatmap) | Done |
| Input (MIDI, Musical Typing, on-screen), sound (GM piano, Audio Units, MIDI out) | Done |

What's specific to Note Identification today, so the first new mode has to generalise it:

| Piece | Today | Limitation |
|---|---|---|
| `PracticeItem` | spelled pitch + clef | one note only |
| `QuizSession` / `AnswerMatcher` | the first note-on is the answer | can't collect a chord or a sequence |
| `StatsBook` keys | `"bass:C#3"` | no mode namespace; other modes' keys would collide |
| `StaffView` | one note, no key signature | no chords, intervals, scales or phrases |
| `WeightedSelector`, `Mastery`, `HeatmapGrid` | keyed by `PracticeItem` | the heatmap layout is note-shaped |
| `SoundController` | short notes only | can't hold a drone |

## Phases

Sizes: **S** = a day or two, **M** = about a week, **L** = several weeks (part-time pace).

### Phase 1: Note Identification, deeper (next)

The cheapest wins with the most value for learning the bass clef.

| # | Feature | What it trains | Size |
|---|---|---|---|
| 1.1 | **Note sets**: landmark notes (C2, F3 bass line, middle C, G4, C5…), lines only, spaces only, a custom pick from the heatmap | Anchors to read from (the classic "landmark" method) | S |
| 1.2 | **Timed sprint**: 60 s, as many as possible, best score kept | Speed once accuracy is there | S |
| 1.3 | **Keyboard Geography** (new section): a note *name* is shown (e.g. "F♯"), play it anywhere, or in a given octave | Finding keys without looking, octave naming | S |

Groundwork: none. 1.1 and 1.2 are settings and a session variant on the existing engine. 1.3 reuses
`QuizSession` with an "any octave" answer and a text prompt in place of the staff.

### Phase 2: Shapes (intervals and chords)

| # | Feature | What it trains | Size |
|---|---|---|---|
| G1 | **Groundwork: generic exercise engine** (below) | n/a | M |
| G2 | **Groundwork: multi-note notation** (below) | n/a | M |
| 2.1 | **Interval Reading**: two notes on the staff (stacked or one after the other), play both | Seeing a 3rd/5th/6th as a shape, not two separate notes | M |
| 2.2 | **Chord Identification**: a chord on the staff, or a symbol like "Am7", play it (any voicing; inversions optional) | Triads, then sevenths, in reading and in the hand | M |
| 2.3 | **Chord Spelling**: name the tones of a symbol by playing them one at a time, in order | Chord construction | S |

2.2 uses `ChordAnalyzer` to judge answers: compare pitch-class sets, and the bass note when an inversion is
asked for. Stats are keyed by chord type and root (e.g. `chords:Am7`), and the heatmap becomes roots × chord types.

### Phase 3: Scales

Two modes for two different skills. **Scale Identification** asks "do you know which notes are in E♭ major?"
**Scale Practice** is "can your hands play it, cleanly and evenly?" Both use the same scale model (G3).

| # | Feature | What it trains | Size |
|---|---|---|---|
| G3 | **Groundwork: scale model and drone** (below) | n/a | M |
| 3.1 | **Scale Identification**: the app names a scale ("E♭ major", "A harmonic minor"), you play its notes | Knowing what each scale contains, and how it's spelled | M |
| 3.2 | **Scale Practice**: choose a scale and play it over a drone, with every note checked as you go | Fluent, even scales in the hands | M |
| 3.3 | **Which Scale?** (stretch goal): a scale is shown on the staff, or played; answer by playing its tonic | Recognising scales by their accidentals or sound | S |

#### 3.1 Scale Identification

- **Prompt:** a scale name, with no notation (the notes are what you're asked to supply).
- **Answer (setting):**
  - *In order:* one octave up from the tonic, starting in any octave. This is the default, because it's how
    scales are learned.
  - *Any order:* every scale tone once; the answer is checked as a set of pitch classes.
- **Feedback per note:**
  - Right notes light green with their *spelled* name: E♭ F G A♭ B♭ C D, not D♯ … G♯.
  - A wrong note flashes red and you continue from there.
  - Afterwards the full scale is shown on the staff and on the keyboard.
- **Progression:**
  1. Major scales around the circle of fifths: C, G, F, D, B♭, …
  2. Natural minor.
  3. Harmonic and melodic minor.
  4. Optionally: modes, major/minor pentatonic, blues.

  Each type can be switched on separately in Settings.
- **Stats:**
  - Keyed `scales:E♭-major`. A scale counts as correct only if every note was right.
  - Mistakes are also recorded per *scale degree*, which shows patterns like "always forgets the ♭6 in
    minor".
  - The heatmap shows roots × scale types, like chords.

#### 3.2 Scale Practice

- **Setup** (each choice is remembered):
  - root and scale type,
  - 1–2 octaves,
  - pattern: up, down, up and down; later in thirds, or hands together (two octaves apart),
  - clef for the staff display.
- **Playing against the scale:**
  - A **drone** holds the tonic (optionally the tonic and fifth) through the sound engine. Every note is heard
    against home, which trains the ear as well as the hand.
  - Scale tones are marked on the on-screen keyboard (dots), and the run is shown on the staff with a cursor.
  - Every note is checked against the expected sequence as it's played. A wrong note flashes red, the cursor
    waits on the right note, and the run continues: no restart.
- **Free mode:** improvise over the drone with no sequence to follow. Notes outside the scale are flagged red
  on the keyboard. It's for hearing what the scale sounds like.
- **Measured per run:**
  - clean or not,
  - which degrees went wrong,
  - notes per second,
  - **evenness**: the spread of time between note-ons, self-paced. Uneven scales are the usual beginner
    problem, and this makes it visible.
- **Stats:**
  - Per scale: best clean run, recent evenness, the degrees that trip you up.
  - A history chart shows speed and evenness over time.
- **With a tempo:** in Phase 6, once the metronome exists (6.3).

Scale Identification works without notation (keyboard and names only), so it could be pulled forward to
right after G1 if scales feel more urgent than intervals.

### Phase 4: Continuous reading

| # | Feature | What it trains | Size |
|---|---|---|---|
| G4 | **Groundwork: key signatures** in notation, plus a key-aware pitch model | n/a | M |
| 4.1 | **Key Signatures**: identify a key from its signature, and read notes in a key (F♯ in G major with no accidental drawn) | The step from single notes to real music | M |
| 4.2 | **Sight-Reading Phrases**: 4–8 note melodies in one clef, then hands together on the grand staff; play in order at your own pace; a cursor shows your position | Reading ahead, keeping your place | L |

4.1 builds directly on Phase 3: a major or minor scale defines its key signature. 4.2 is the mode closest to
real playing, and the one to aim the earlier phases at. First version: quarter notes only, no rhythm judged.
Phrases are generated from step-wise motion and small leaps within the selected range and key, biased towards
weak notes using Note Identification's stats.

### Phase 5: Ear

| # | Feature | What it trains | Size |
|---|---|---|---|
| 5.1 | **Play It Back**: hear a note, then an interval, then a chord (sound engine), play it back | Linking sound to keys | M |
| 5.2 | **Melodic Dictation**: hear a 3–5 note phrase, play it back | Short-term musical memory | M |

Groundwork: the sound engine already exists, and the drone from G3 helps here (a tonic reference before each
question). These need a "listen, then answer" session flow.

### Phase 6: Time

| # | Feature | What it trains | Size |
|---|---|---|---|
| G5 | **Groundwork: timing engine**: metronome (sample-accurate scheduling on the audio engine), latency calibration per input source | n/a | L |
| 6.1 | **Rhythm Reading**: tap or play rhythms (quarters, eighths, rests, ties) against the metronome | Pulse, subdivision | L |
| 6.2 | **Sight-Reading in Time**: 4.2 with a tempo | Reading without stopping | M |
| 6.3 | **Scales in Time**: 3.2 with a metronome, one, two or four notes per click; the tempo rises after clean runs | Speed with control | S |

This is last on purpose: rhythm notation (beams, rests, durations) and judging timing are the biggest
engineering jump. Earlier modes don't need them; Scale Practice gets a useful self-paced evenness measure
before this.

## Shared groundwork in detail

### G1: Generic exercise engine (before Phase 2)

- **Exercise protocol in Core:** an item ID, how to present it, and how to judge an answer from input.
  Answer collectors:
  - *Single note:* today's behaviour.
  - *Chord:* collect note-ons until every key is released, or until N distinct pitch classes arrive. Judge on
    release, with a short settle window (about 80 ms) so a slightly rolled chord counts.
  - *Sequence:* an ordered list. A wrong note shows at once, then you continue from that position. This is
    used by Chord Spelling, both scale modes and sight-reading.
  - *Set:* pitch classes in any order (Scale Identification's any-order setting).
- **`QuizSession` becomes generic over the exercise** and keeps its current guarantees: it ignores input during
  the reveal and events stamped before the prompt appeared.
- **Stats namespaced by mode:** keys become `"<mode>:<item>"`, e.g. `noteID:bass:C#3`. `StatsBook` goes to
  version 2, with a one-time migration that prefixes today's keys with `noteID:`. Keep the corrupt-file
  backup behaviour.
- **`WeightedSelector` and `Mastery` work on any item ID.** The heatmap layout becomes each mode's own view.
- **One sidebar section and one Settings tab per mode, from a registry,** so adding a mode doesn't touch
  `ContentView`'s switch.

### G2: Multi-note notation (before 2.1)

- Several noteheads on one stem. Seconds sit on opposite sides of the stem. The stem direction comes from the
  note furthest from the middle line.
- Several accidentals stacked in columns, without collisions.
- Notes laid out left to right (phrases and scales), with an optional bar line and a position cursor. Still
  no rhythm: every note is a quarter note.
- Snapshot cases for each, in light and dark mode (`make snapshot`).

### G3: Scale model and drone (before Phase 3)

- **`ScaleType` in Core,** templated like `ChordTemplate`: semitone steps plus letter steps per degree.
  - Major; natural, harmonic and melodic minor.
  - The seven modes; major and minor pentatonic; blues.
- **Spelling:** one letter per degree for seven-note scales, so E♭ major has an A♭, not a G♯. Double sharps
  are allowed where theory needs them (G♯ harmonic minor has an F𝄪), which needs `Accidental` to gain double
  sharps and flats; until then, those scales are left out.
- **Root naming:** the conventional key (D♭ major rather than C♯, and F♯ or G♭ both offered). This is shared
  with G4's key signatures.
- **Tests:** every root × every type, checking spelling, membership and that degrees ascend.
- **Drone in `SoundController`:** a sustained note or notes that stay on until stopped. They stop when you
  leave the screen, mute or quit, sent as note-offs on every output, including MIDI out.
- **Keyboard overlay:** `PianoKeyboardView` marks a set of notes (scale tones) with dots, separate from held
  notes and feedback colours.

### G4: Key signatures (before 4.1)

- Draw sharps and flats in the standard order and positions for both clefs.
- A `KeySignature` in Core, derived from G3's scale model, with tests covering every major and minor key. The
  answer check stays on MIDI numbers, so only the displayed accidentals change.

### G5: Timing (before Phase 6)

- Schedule metronome clicks on the audio engine's clock, not with timers.
- Measure input latency per source: MIDI is near zero, Musical Typing and clicks are not. Store an offset per
  source and correct timestamps with it.

## Across all modes (when it fits)

- **Daily practice:** a short mixed session drawing from every mode you've used, weighted by weakness.
  Streaks are optional and off by default.
- **Statistics overview:** a per-mode summary on one screen, plus trends over time (needs dated history:
  record per-session aggregates, not every answer).
- **Export:** stats as CSV or JSON from Settings.

## Not planned

- **Fingering feedback:** a MIDI keyboard can't tell which finger played a note. Scale Practice can show
  standard fingerings as a reference, but can't check them.
- **Score import (MusicXML, MIDI files):** a different product (a sight-reading library). Reconsider after 4.2.
- **Accounts and sync:** everything stays local; the stats file can be backed up by hand.

## Open questions

1. **Keyboard Geography (1.3):** its own section, or a variant within Note Identification? A section keeps the
   stats apart, and it trains a different skill.
2. **Chord Identification (2.2):** start with triads only, or include sevenths from day one?
3. **Sight-reading (4.2):** treble first (familiar from trumpet, so faster wins), or bass first (the clef
   being learned)?
4. **Scale Practice (3.2), "playing against":** is a tonic drone plus note-by-note checking what's meant, or a
   backing track or chord progression (e.g. I–IV–V in the key)? A backing progression is possible with the
   sound engine, but it needs the timing engine (G5) to stay in sync, so it would move to Phase 6.
5. **Scales, which first:** major only around the circle of fifths, or major and natural minor together?
6. **Scales before intervals?** Scale Identification needs only G1 (no notation), so it could come right after
   G1 if scales are the more pressing need.
