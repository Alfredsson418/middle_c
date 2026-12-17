# Practice Modes Roadmap

Where Middle C goes after Note Identification: which practice modes to build, in what order, and what shared
groundwork each one needs. Written for whoever builds them next, whether that's a human or an agent working
from `AGENTS.md`.

## Principles

- **Order follows the learner.** Read single notes fluently first (both clefs), then shapes (intervals,
  chords), then continuous reading, then the ear. Each phase uses skills the previous one trained.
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
| `StaffView` | one note, no key signature | no chords, intervals or phrases |
| `WeightedSelector`, `Mastery`, `HeatmapGrid` | keyed by `PracticeItem` | the heatmap layout is note-shaped |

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

### Phase 3: Continuous reading

| # | Feature | What it trains | Size |
|---|---|---|---|
| G3 | **Groundwork: key signatures** in notation, plus a key-aware pitch model | n/a | M |
| 3.1 | **Key Signatures**: identify a key from its signature, and read notes in a key (F♯ in G major with no accidental drawn) | The step from single notes to real music | M |
| 3.2 | **Sight-Reading Phrases**: 4–8 note melodies in one clef, then hands together on the grand staff; play in order at your own pace; a cursor shows your position | Reading ahead, keeping your place | L |

3.2 is the mode closest to real playing, and the one to aim the earlier phases at. First version: quarter
notes only, no rhythm judged. Phrases are generated from step-wise motion and small leaps within the selected
range, biased towards weak notes using Note Identification's stats.

### Phase 4: Ear

| # | Feature | What it trains | Size |
|---|---|---|---|
| 4.1 | **Play It Back**: hear a note, then an interval, then a chord (sound engine), play it back | Linking sound to keys | M |
| 4.2 | **Melodic Dictation**: hear a 3–5 note phrase, play it back | Short-term musical memory | M |

Groundwork: the sound engine already exists. These need a "listen, then answer" session flow and a reference
note (e.g. always play C4 first at the start, as an option).

### Phase 5: Time

| # | Feature | What it trains | Size |
|---|---|---|---|
| G4 | **Groundwork: timing engine**: metronome (sample-accurate scheduling on the audio engine), latency calibration per input source | n/a | L |
| 5.1 | **Rhythm Reading**: tap or play rhythms (quarters, eighths, rests, ties) against the metronome | Pulse, subdivision | L |
| 5.2 | **Sight-Reading in Time**: Phase 3.2 with a tempo | Reading without stopping | M |

This is last on purpose: rhythm notation (beams, rests, durations) and judging timing are the biggest
engineering jump. Earlier modes don't need them.

## Shared groundwork in detail

### G1: Generic exercise engine (before Phase 2)

- **Exercise protocol in Core:** an item ID, how to present it, and how to judge an answer from input.
  Answer collectors:
  - *Single note:* today's behaviour.
  - *Chord:* collect note-ons until every key is released, or until N distinct pitch classes arrive. Judge on
    release, with a short settle window (about 80 ms) so a slightly rolled chord counts.
  - *Sequence:* an ordered list. A wrong note shows at once, then you continue from that position.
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
- Notes laid out left to right (phrases), with an optional bar line. Still no rhythm: every note is a quarter note.
- Snapshot cases for each, in light and dark mode (`make snapshot`).

### G3: Key signatures (before 3.1)

- Draw sharps and flats in the standard order and positions for both clefs.
- A `KeySignature` in Core, with tests covering every major and minor key. The answer check stays on MIDI
  numbers, so only the displayed accidentals change.

### G4: Timing (before Phase 5)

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

- **Fingering feedback:** a MIDI keyboard can't tell which finger played a note.
- **Score import (MusicXML, MIDI files):** a different product (a sight-reading library). Reconsider after 3.2.
- **Accounts and sync:** everything stays local; the stats file can be backed up by hand.

## Open questions

1. **Keyboard Geography (1.3):** its own section, or a variant within Note Identification? A section keeps the
   stats apart, and it trains a different skill.
2. **Chord Identification (2.2):** start with triads only, or include sevenths from day one?
3. **Sight-reading (3.2):** treble first (familiar from trumpet, so faster wins), or bass first (the clef
   being learned)?
