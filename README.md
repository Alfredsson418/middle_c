<h1><img src="docs/images/icon.png" alt="Middle C's icon: the piano keys C, D and E, with C lit up in blue" width="72" align="center"> Middle C</h1>

A Mac app for practising piano: reading notes and rhythms, chords, scales and keys, and finding notes by ear. There's
finger drumming too. Play the answers on a MIDI keyboard or pads, on the Mac's own keyboard, or by clicking on screen.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/screenshot-dark.png">
  <img src="docs/images/screenshot-light.png" alt="Note Identification: a note on the grand staff, the sidebar with the instrument menu and the practice modes, and an on-screen piano showing which Mac keys play which notes." width="800">
</picture>

- **Piano and finger drumming**, with thirteen practice modes, each with short lessons, and practice that brings up what you find hard more often
- **Endless practice**: new music to read, rhythms, sounds to find by ear and chords, always a small step harder when it goes well
- **A daily session** of 5 to 15 minutes that picks what to practise, with a calendar and reminders
- **For sheet music, improvising and producing**: lessons start with the basics and go on to what they're good for
- **Private**: no account, no tracking, and it works offline

[Install](#install) · [Getting started](#getting-started) · [Features](#features) · [Your data](#your-data) ·
[Building and contributing](#building-and-contributing)

## Install

You need a Mac with macOS 15 or later. There's no ready-made download yet, so you build the app yourself, with a few
commands in Terminal.

1. Install Apple's Command Line Tools (Swift 6.2 or later), if you don't have them. Xcode isn't needed.

   ```sh
   xcode-select --install
   ```

2. Get the code and install the app in your Applications folder:

   ```sh
   git clone https://github.com/Alfredsson418/middle_c.git
   cd middle_c
   make install
   ```

To update later, run `git pull` and `make install` in the same folder. Your statistics and settings are kept.

## Getting started

1. **Connect a MIDI keyboard**, if you have one. It's found by itself. Without one, use the Mac's keyboard:
   `A S D F G H J K L ;` are the white keys from C, `W E T Y U O P` the black keys, `Z` and `X` change octave, and `⇧` is the sustain pedal.
2. **New to reading music?** Open Learning Path and start with First Steps.
3. **Already know the basics?** Pick a mode and practise, or press Start under Today. Use Choose Modes… to leave out what
   you're not ready for.
4. **Here for the drums?** Choose Finger Drumming in the menu at the top of the sidebar. If your pads play the wrong drums, the
   pad button in the toolbar teaches the app your layout.

**No sound from your MIDI keyboard?** Middle C expects it to make its own sound. If it doesn't, turn on Echo MIDI keyboard
in Settings → Sound. There you can also change the instrument: the built-in piano, any Audio Unit you have installed, or
MIDI output to Logic or a digital piano. The sustain pedal works with all of them.

**Not sure your keyboard works?** Window → Input Monitor (⌥⌘I) shows every note that comes in, and the sustain pedal.

## Features

<table>
  <tr>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/today-dark.png">
        <img src="docs/images/today-light.png" alt="The Today page: a ten-minute session in three parts, a two-minute warm-up, the week so far, and days in a row.">
      </picture>
      <br><b>Today</b>: a session picked for you, and how your week is going
    </td>
    <td width="50%">
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/lesson-dark.png">
        <img src="docs/images/lesson-light.png" alt="A lesson about chord inversions: C/E and C/G on a treble staff, with a Listen button.">
      </picture>
      <br><b>Lessons</b>: a step at a time, with things to hear and play
    </td>
  </tr>
  <tr>
    <td>
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/rhythm-dark.png">
        <img src="docs/images/rhythm-light.png" alt="Rhythm Reading: two bars of 4/4 to play along with a click, on any key.">
      </picture>
      <br><b>Rhythm Reading</b>: play a rhythm with the click
    </td>
    <td>
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/songs-dark.png">
        <img src="docs/images/songs-light.png" alt="Songs: Ode to Joy on the grand staff, with a cursor on the first notes and buttons for the left hand, both hands or the right.">
      </picture>
      <br><b>Songs</b>: 55 well-known pieces, and your own from MusicXML files
    </td>
  </tr>
  <tr>
    <td>
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/grooves-dark.png">
        <img src="docs/images/grooves-light.png" alt="Grooves: a rock beat on a step grid, with the hits on time in green and two late snares in orange, above the drum pads.">
      </picture>
      <br><b>Finger drumming</b>: play a beat, and see which drum is late
    </td>
    <td>
      <picture>
        <source media="(prefers-color-scheme: dark)" srcset="docs/images/statistics-dark.png">
        <img src="docs/images/statistics-light.png" alt="Statistics for Note Identification: each note on the treble and bass staff, coloured by how well it's known.">
      </picture>
      <br><b>Statistics</b>: see which notes you know well
    </td>
  </tr>
</table>

(The practice data in these pictures is made up.)

When you play at your own pace, a missed answer isn't the end of the question: it stays, with a hint about where to look, until you
find it. Only the first try counts in the statistics. What you missed comes back a few questions later, while it's still fresh.

### Reading

- **Note Identification**: play the note on the staff. Practise all notes, lines, spaces or landmarks, or race the clock for 60 seconds.
  New to it? A Few at a Time starts with three notes and adds one when you know them, and names can be shown until you've learnt each note.
- **Interval Reading**: play two notes, together or one after the other, and learn to see the distance between them.
- **Endless**: when you've learnt what the rest has to teach, or whenever you like, practise with what's made up as you go: music to
  read, rhythms with the click, sounds to find by ear, and chords, by themselves and in a row. Each step makes one thing harder: one
  more sharp, a wider jump, triplets, a longer melody. When it goes well you're taken a step on, when it's a struggle a step back, and
  each skill has a step of its own, as each hand does in reading. After everything new, it keeps getting longer and busier. What you do
  counts in the other modes' statistics too.
- **Sight-Reading Phrases**: play short melodies in a key, with or without a written rhythm, at your own pace or with a click. Read one
  clef, or both with your hands taking turns or together. They're made up as you go, around the notes you find hardest.
- **Rhythm Reading**: play a written rhythm with a click, and see which notes were early or late. Straight, or with swing: written the
  same, played long-short. From quarters to sixteenths, then triplets, and 6/8, 9/8 and 12/8.

### Theory

- **Scale Identification**: play a named scale, from major and minor to pentatonic, blues and modes, with a click if you like.
- **Chord Identification**: play a chord from its symbol or from the staff: triads, sevenths and inversions, then suspended,
  sixth and ninth chords and the rest of what stands in chord charts.
- **Key Signatures**: name the key of a signature, and read notes in it.

### Keyboard and ear

- **First Tunes**: play your first melodies with five fingers, from C and then from other places on the keyboard. The next key lights up
  with the finger to use, and the app waits for you. When one hand goes well, add the other: long notes first, then chords. Once you've played a tune through, a band joins in, for some of them with a waltz or a bossa nova. The band gets a little faster when it goes well, and
  slower when it doesn't. Or answer the band, with only three notes to choose from.
- **Chord Backing**: play the chords while the band plays the melody. First at your own speed, in any octave and any way up, then with
  the band, from two chords to a twelve-bar blues, cadences, chords from outside the key and backings that change key, or under a tune you know. The band gets a little faster when it goes well.
- **Keyboard Geography**: a note is named; find its key.
- **Jam**: improvise with a band (pop, blues, swing, lo-fi, waltz or bossa nova), a page of its own next to Play Freely. Choose a scale,
  and the chords follow it, with the notes that fit marked on the keyboard. The band plays a short loop, chords you choose yourself, or a
  longer form (a 12-bar blues, AABA, or verse and chorus) with drum fills between the sections, and other rhythms and instruments each time
  it starts. Or let it play drums and bass alone, and play the chords yourself. With Follow Me nothing is decided beforehand: play any
  chords you like, and the bass goes along. In Call & Response the band plays you a short phrase and you play it back when it's your turn;
  it starts with two notes and grows as you go. Choose which hints
  help you, from the notes that fit to the band's chords, or play by ear without any. Nothing is scored.
- **Scale Practice**: play scales, arpeggios, broken chords, thirds, octaves and repeated notes up and down over a held note, with either hand or both, at your own speed. The
  usual fingers stand over the notes, and you see how even it was, where you hesitated and how well your hands were together.
- **Loud and Soft**: give a short line its shape, soft, strong, louder and louder or with accents, and see how strong each note was.
  Then bring out a melody over the rest: in the right hand, in the left, or on top of each chord.
  This one needs a MIDI keyboard, as the Mac's own keys can't sense how hard you press.
- **Two Against Three**: a different rhythm in each hand, two over three or four over three, with the click; each hand is judged by itself
- **Ornaments**: crushed and leaning notes, mordents, turns and trills in a short tune, judged by whether they're quick enough and the tune goes on in time
- **Legato and Pedal**: join the notes of a line, keep them short, or change the pedal with the chords, and see where there was a gap
  or a blur. The pedal exercises take a sustain pedal, or ⇧ on the Mac's keyboard.
- **Technique**: lessons on what an app can't hear: how to sit, loose hands, choosing fingers, how to practise a piece, phrasing and style, and
  playing from memory and for others. They tell you what to look, feel and listen for yourself.
- **Play It Back**: hear a note, an interval, a chord or a short melody, and find it on the keyboard by ear.

### Finger drumming

Finger drumming is an instrument of its own: choose it in the menu at the top of the sidebar. It has its own daily session and
progress, and the days you practise count together with the piano's. It works with the pads you have, or with the Mac's keyboard:
the rows from `1`, `Q`, `A` and `Z`.

- **Pads**: a drum is named; find its pad on a 4×4 pad controller.
- **Grooves**: play beats and fills from a step grid with a click, and see which drum comes early or late.

### Real pieces

- **Songs**: 55 come with the app, from Twinkle, Twinkle to The Entertainer, all free of copyright. Or import a piece as MusicXML, which
  MuseScore and other notation programs export, and see it on the grand staff. Listen to it, then play it at your own pace, with the app waiting for every note, or in time with a click. Practise one hand
  or both, a few bars at a time or all of it, and beat your best run. With a MIDI keyboard you also see how strong you played: whether
  the melody stood out, and whether the composer's louds and softs could be heard. Show suggested fingers, or the ones in your file. Say how many keys your keyboard has (88, 76, 61, 49 or 37), and
  songs that need more are fitted to it, moved by octaves where they'd run off the end.

### Every day

- **Learning Path**: choose a path, and see how much of it is done and what to learn next. First Steps is for everyone new to
  the piano. Sheet Music goes on to melodies and chords in both clefs, Going Further from there to reading with both hands and the technique, rhythm and
  harmony of longer pieces, with songs from easy to hard to use them in, Improvising to playing by ear and the notes that fit,
  and Producing to scales, chords and rhythm for making music in a DAW. Nothing is locked, and you can skip what you know.
- **Today**: a session that starts with the next step of your learning path, if you're on one, and goes on with what you find
  hard and what you haven't practised lately. On days when that's too much, a two-minute warm-up with things you know well. Below it, a
  look back on your week, with what you learnt and what got faster, and a calendar of the past year.
- **Progress**: your practice time and accuracy over weeks and months, for each kind of practice, with export for spreadsheets. It also
  collects your milestones, such as your first tune with the band or mastering the bass staff: kept once reached, with no points and no days in a row to keep up.
- **Reminders**: at a time and on days you choose, on this Mac or, through Apple's Reminders, on all your devices. Days you've
  already practised are skipped.

### And also

- **Play Freely**: play what you like and see the notes on the staff and the names of your chords, with a metronome.
- **Middle C is Next**: in lessons and on the learning path, play it to go on without leaving the keyboard.
- **Cheat sheets**: a page to look at or print for every lesson.
- **MusicXML export**: open the rhythm or phrase on screen in a notation program.

What's planned is in the [roadmap](docs/ROADMAP.md).

## Your data

Everything stays on your Mac, and Middle C never connects to the internet itself. The one thing that can leave your Mac is
reminders, if you choose to get them on all your devices: those go through Apple's Reminders and iCloud.

Your statistics are in one file, which you can copy as a backup. Settings → General has a button that shows it in Finder:

```
~/Library/Application Support/com.middlec.app/stats.json
```

The songs you import are copied to the `Songs` folder next to it.

## Building and contributing

```sh
make run                # build and launch
make run ARGS=--debug   # with made-up input, for testing without a keyboard
make test               # run the tests
make clean              # remove what was built
```

It's written in Swift and SwiftUI without third-party libraries. [AGENTS.md](AGENTS.md) explains how the code is organised
and the conventions it follows.

Found a bug or have an idea? [Open an issue](https://github.com/Alfredsson418/middle_c/issues).

## License

[GNU General Public License v3.0](LICENSE)
