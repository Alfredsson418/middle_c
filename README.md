# Middle C

A native macOS app for practising piano note reading. A note appears on the staff and you answer by playing it
on a MIDI keyboard, on the Mac keyboard (Logic-style Musical Typing), or by clicking the on-screen piano.

## Requirements

- macOS 15 or later
- Swift 6.2+ (Xcode Command Line Tools are enough; Xcode is not needed)

## Usage

```sh
make run                # build, bundle into build/MiddleC.app, launch
make run ARGS=--debug   # with a fake input source for testing without hardware
make test
make bundle CONFIG=release
make clean
```

Musical Typing: `A S D F G H J K L ;` are white keys from C, `W E T Y U O P` black keys, `Z`/`X` change octave.

Sound (Settings → Sound): Apple's built-in piano, any installed Audio Unit instrument, or MIDI output to Logic
(Middle C appears there as a MIDI input) or to a digital piano.
