# Middle C

A native macOS app for piano practice.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshot-dark.png">
  <img src="docs/images/screenshot-light.png" alt="Middle C practising Note Identification: a note on the bass staff, the sidebar with the practice modes, a switch between lessons, practice and statistics, and an on-screen piano with Musical Typing key caps." width="800">
</picture>

- **Lessons**: short interactive lessons in every practice mode, a step at a time, with try-it steps
  answered on the staff or the keyboard: the staff, both clefs, ledger lines, landmarks and accidentals;
  finding keys and octave numbers; hearing high and low, and steps up from C.
- **Note Identification**: a note appears on the staff and you answer by playing it on a MIDI keyboard, on the
  Mac keyboard (Logic-style Musical Typing), or by clicking the on-screen piano. Adapts to your weak notes;
  statistics show a mastery heatmap per clef. Practise all notes, landmark notes, lines or spaces only, or
  your own pick of notes chosen in the heatmap. A 60-second timed sprint (⌘T) keeps your best score per setup.
- **Keyboard Geography**: a note name such as "F♯" is shown and you find the key, anywhere or in a given
  octave ("F♯3"). No staff, no note names on the keys: it trains finding keys without looking. Its own
  statistics.
- **Play It Back**: a C plays, then a note; find the note on the keyboard by ear. Replay with Space. White
  keys in one octave to start; black keys, more octaves and exact-octave answers in Settings.
- **Interval Reading**: two notes on the staff, stacked (play them together) or one after the other (play
  them in order); the interval is named after you answer. 2nds to 5ths, naturals, treble clef to start;
  6ths to octaves, sharps and flats, bass or grand staff in Settings. Statistics per interval and direction.
- **Scale Identification**: a scale is named ("E♭ major", "A minor pentatonic", "D dorian"); play it up an
  octave from the tonic (any octave), or each note once in any order. Notes appear on the staff, spelled, as you
  find them. Major to start; natural and harmonic minor, major and minor pentatonic, blues, and the Dorian,
  Phrygian, Lydian and Mixolydian modes in the Scales menu. Keys are added around the circle of fifths.
  Statistics per scale and per degree.
- **Chord Identification**: a chord symbol ("Am", "C/E") or a chord on the staff; play it. Symbols take any
  voicing; written chords and slash chords need the right bass note. Judged when you let go, so chords can be
  rolled. A wrong answer names what you played. Major and minor triads to start; diminished, augmented,
  sevenths (dominant, major, minor, half-diminished, diminished), inversions and black-key roots in the Chords menu. Statistics per chord, for symbols and the staff.
- **Key Signatures**: name the major or minor key of a signature, or read a note in a key. Up to two sharps or flats
  to start, up to seven in the Keys menu. Statistics per signature and exercise.
- **Sight-Reading Phrases**: a short melody in a key, played in order at your own pace. A cursor marks the next note
  and waits if you miss it. Melodies are made up as you go, around the notes you find hardest in Note
  Identification. Bass or treble clef, 4 to 8 notes. Statistics per key and clef.
- **Rhythm Reading**: a written rhythm, a count-in, and a click to play it against, on any key. Each note is marked on
  time, early or late. From quarters and halves up to sixteenths, in 2/4, 3/4 or 4/4, at 40 to 208 BPM. The note
  values you find hardest come up more. If headphones delay the sound, calibrate by tapping along to the click.
  Statistics per note value.
- Lessons are written for pianists who read music, improvise or produce in a DAW: fundamentals first, then where
  it applies, what the skill means for improvising (by ear, which notes fit) and production (piano rolls,
  MIDI). Lessons with such material are labelled Sheet Music, Improvising or Production.
- **MusicXML export**: save the rhythm or phrase on screen (File → Export as MusicXML…, ⇧⌘E) to open it in a notation
  program.
- **Today**: a daily session of 5, 10 or 15 minutes, put together from what you find hard and what you haven't practised
  lately, among the modes you include. Below it, how long you've practised today, how many days in a row, and a calendar
  of the last year with a square per day, darker the longer you practised.
- **Reminders** (Settings → Daily): at a time and on days you choose, as notifications on this Mac or through Apple's
  Reminders on all your devices. Days you've already practised are skipped.
- **Piano**: play freely; see each note on the grand staff, and the name of what you play: note, interval or
  chord (with inversion, slash bass and alternative readings). With a metronome (⌘K): 40 to 208 BPM, an accent
  every 2 to 6 beats or none.
- **Input Monitor** (Window menu, ⌥⌘I): every note that comes in, to check that a keyboard works. Practice is paused while
  its window is in front.

Planned practice modes: see [docs/ROADMAP.md](docs/ROADMAP.md).

## Requirements

- macOS 15 or later
- Swift 6.2+ (Xcode Command Line Tools are enough; Xcode is not needed)

## Usage

```sh
make run                # build, bundle into build/MiddleC.app, launch
make run ARGS=--debug   # with a fake input source for testing without hardware
make test
make bundle CONFIG=release
make install            # release build into /Applications/Middle C.app (rerun to update)
make clean
```

Musical Typing: `A S D F G H J K L ;` are white keys from C, `W E T Y U O P` black keys, `Z`/`X` change octave.

Sound (Settings → Sound): Apple's built-in piano, any installed Audio Unit instrument, or MIDI output to Logic
(Middle C appears there as a MIDI input) or to a digital piano.
