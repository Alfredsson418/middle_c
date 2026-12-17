# Practice Modes Roadmap

Where Middle C goes after Note Identification: which practice modes to build next, in what order, and the
shared groundwork they need. Written for whoever builds them, whether that's a human or an agent working from
`AGENTS.md`. Only the next few steps are specified; everything else is listed under [Future work](#future-work).

## Principles

- **Order follows the learner.** Read single notes fluently in both clefs, then shapes (chords, scales), then
  continuous reading. Each step uses skills the previous one trained.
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
| `StaffView` | one note, no key signature | no chords, scales or phrases |
| `WeightedSelector`, `Mastery`, `HeatmapGrid` | keyed by `PracticeItem` | the heatmap layout is note-shaped |

## Plan

Sizes: **S** = a day or two, **M** = about a week, **L** = several weeks (part-time pace).

| Step | Feature | What it trains | Size |
|---|---|---|---|
| 1.1 | **Note sets** in Note Identification: landmark notes (C2, F3, middle C, G4, C5…), lines only, spaces only, a custom pick from the heatmap | Anchors to read from | S |
| 1.2 | **Timed sprint**: 60 s, as many as possible, best score kept | Speed once accuracy is there | S |
| 1.3 | **Keyboard Geography** (new section): a note *name* is shown, play it anywhere or in a given octave | Finding keys without looking | S |
| 2 | **Groundwork G1 + G2** (below) | n/a | M + M |
| 3.1 | **Scale Identification**: the app names a scale ("E♭ major"), you play its notes | What each scale contains, and how it's spelled | M |
| 3.2 | **Chord Identification**: a chord on the staff, or a symbol like "Am7", play it (any voicing; inversions optional) | Triads, then sevenths, in reading and in the hand | M |
| 4 | **Sight-Reading Phrases**: 4–8 note melodies in one clef, played in order at your own pace, with a cursor | Reading ahead, keeping your place | L |

Step 1 needs no groundwork: it's settings and a session variant on the existing engine (1.3 reuses
`QuizSession` with an "any octave" answer and a text prompt in place of the staff).

**Scale Identification.** Answer one octave up from the tonic (default) or every tone in any order. Right notes
show their *spelled* name (E♭ F G A♭ B♭ C D); a wrong note flashes red and you carry on. Start with major
scales around the circle of fifths, then natural minor. Stats are keyed `scales:E♭-major`, with mistakes also
recorded per scale degree. Needs a `ScaleType` in Core, templated like `ChordTemplate` (semitone and letter
steps per degree), tested over every root × type.

**Chord Identification.** Judge answers with `ChordAnalyzer`: compare pitch-class sets, plus the bass note when
an inversion is asked for. Stats are keyed `chords:Am7`; the heatmap becomes roots × chord types.

**Sight-Reading Phrases** is the mode closest to real playing, and the one the earlier steps lead to. First
version: one clef, quarter notes only, no key signatures, no rhythm judged. Phrases are generated from steps
and small leaps within the selected range, biased towards weak notes from Note Identification's stats.

### G1: Generic exercise engine

- **Exercise protocol in Core:** an item ID, how to present it, and how to judge an answer. Answer collectors:
  *single note* (today's behaviour); *chord* (collect until every key is released, with an ~80 ms settle
  window so a rolled chord counts); *sequence* (ordered; a wrong note shows at once and you continue); *set*
  (pitch classes in any order).
- **`QuizSession` becomes generic over the exercise** and keeps its guarantees: it ignores input during the
  reveal and events stamped before the prompt appeared.
- **Stats namespaced by mode:** keys become `"<mode>:<item>"`. `StatsBook` goes to version 2, with a one-time
  migration that prefixes today's keys with `noteID:`. Keep the corrupt-file backup behaviour.
- **`WeightedSelector` and `Mastery` work on any item ID;** each mode owns its heatmap layout.
- **Sections and Settings tabs come from a mode registry,** so adding a mode doesn't touch `ContentView`.

### G2: Multi-note notation

- Several noteheads on one stem; seconds on opposite sides; stem direction from the note furthest from the
  middle line. Accidentals stacked in columns without collisions.
- Notes laid out left to right with a position cursor. Still no rhythm: every note is a quarter note.
- Snapshot cases for each, light and dark (`make snapshot`).

## Future work

Possible additions once the plan above has been used for a while. None are specified or committed to.

- **Interval Reading:** two notes on the staff, play both (cheap once G2 exists).
- **Chord Spelling:** play the tones of a chord symbol one at a time.
- **Scale Practice:** pick a scale and play it over a held tonic drone, every note checked, with evenness
  measured; plus a free mode to improvise in the scale. Needs a drone in `SoundController`.
- **Which Scale?:** a scale is shown or played; answer with its tonic.
- **Key Signatures:** identify keys, and read notes in a key. Needs key signatures in notation.
- **Grand-staff sight-reading:** hands together.
- **Ear training:** play back a heard note, interval, chord or short melody.
- **Time:** a metronome with latency calibration, rhythm reading, and sight-reading and scales at a tempo.
- **Daily practice:** a short mixed session across modes, weighted by weakness.
- **Statistics overview** with trends over time, and **export** as CSV or JSON.

## Not planned

- **Fingering feedback:** a MIDI keyboard can't tell which finger played a note.
- **Score import (MusicXML, MIDI files):** a different product. Reconsider after Sight-Reading Phrases.
- **Accounts and sync:** everything stays local.

## Open questions

1. **Keyboard Geography:** its own section, or a variant within Note Identification?
2. **Chord Identification:** triads only at first, or sevenths from day one?
3. **Sight-Reading Phrases:** treble first (familiar from trumpet) or bass first (the clef being learned)?
4. **Scale Identification:** major only around the circle of fifths, or major and natural minor together?
