/// The songs in the app. The tunes are traditional, or by composers who died long enough ago. The left hands are our own, except in
/// the harder pieces, which have the composer's notes (in Für Elise the right hand takes over a few of the left's). The Mountain
/// King is shortened and in A minor, and other tunes are in easier keys than they were written in.
extension IncludedSong {
    public static let all: [IncludedSong] = [
        IncludedSong("row", "Row, Row, Row Your Boat", "Traditional", .easy, 6, 8, bpm: 150,
            right: """
                C4. C. | C D' E. | E D' E F' | G-. |
                C5' C' C' G4' G' G' | E' E' E' C' C' C' | G F' E D' | C-.
                """,
            left: """
                C3-. | C-. | C-. | C. E. |
                C-. | C-. | G2-. | C3-.
                """),
        IncludedSong("frere", "Frère Jacques", "Traditional", .easy, bpm: 100,
            right: """
                C4 D E C | C D E C | E F G- | E F G- |
                G' A' G' F' E C | G' A' G' F' E C | C G3 C4- | C G3 C4-
                """,
            left: """
                C3= | C= | C- E- | C- E- |
                C= | C= | C G2 C3- | C G2 C3-
                """),
        IncludedSong("twinkle", "Twinkle, Twinkle, Little Star", "Traditional", .easy, bpm: 100,
            right: """
                C4 C G G | A A G- | F F E E | D D C- |
                G G F F | E E D- | G G F F | E E D- |
                C C G G | A A G- | F F E E | D D C-
                """,
            left: """
                C3= | F- C- | F- C- | G2- C3- |
                C- F- | C- G2- | C3- F- | C- G2- |
                C3= | F- C- | F- C- | G2- C3-
                """),
        IncludedSong("joy", "Ode to Joy", "Ludwig van Beethoven", .easy, bpm: 112,
            right: """
                E4 E F G | G F E D | C C D E | E. D' D- |
                E4 E F G | G F E D | C C D E | D. C' C- |
                D D E C | D E' F' E C | D E' F' E D | C D G3- |
                E4 E F G | G F E D | C C D E | D. C' C-
                """,
            left: """
                C3= | G2= | C3= | C- G2- |
                C3= | G2= | C3= | G2- C3- |
                G2- C3- | G2- C3- | G2- B- | A- G- |
                C3= | G2= | C3= | G2- C3-
                """),
        IncludedSong("birthday", "Happy Birthday to You", "Patty and Mildred J. Hill", .easy, 3, 4, bpm: 96,
            right: """
                G4'. G'' | A G C5 | B4- G'. G'' | A G D5 |
                C- G4'. G'' | G5 E C | B4 A F5'. F'' | E C D |
                C-
                """,
            left: """
                r | C3-. | G2-. | G-. |
                C3-. | C-. | F-. | C- G2 |
                C3-
                """),
        IncludedSong("clementine", "Oh My Darling, Clementine", "American traditional", .easy, fifths: -1, 3, 4, bpm: 108,
            right: """
                F4'. F'' | F C A'. A'' | A F F'. A'' | C5 C Bb4'. A'' |
                G- G'. A'' | Bb Bb A'. G'' | A F F'. A'' | G C E'. G'' |
                F-
                """,
            left: """
                r | F3-. | F-. | F-. |
                C-. | C-. | F-. | C-. |
                F-
                """),
        IncludedSong("jingle", "Jingle Bells", "James Pierpont", .easy, bpm: 160,
            right: """
                E4 E E- | E E E- | E G C. D' | E= |
                F F F. F' | F E E E' E' | E D D E | D- G- |
                E4 E E- | E E E- | E G C. D' | E= |
                F F F. F' | F E E E' E' | G G F D | C=
                """,
            left: """
                C3- G- | C- G- | C- G- | C- G- |
                F- A- | C- G- | D- A- | G- G2- |
                C3- G- | C- G- | C- G- | C- G- |
                F- A- | C- G- | G2- B- | C3=
                """),
        IncludedSong("grace", "Amazing Grace", "American traditional", .easy, fifths: 1, 3, 4, bpm: 88,
            right: """
                D4 | G- B' G' | B- A | G- E |
                D- D | G- B' G' | B- A | D5-.~ |
                D- B4 | D5. B4' D5' B4' | G- D | E. G' G' E' |
                D- D | G- B' G' | B- A | G-.~ |
                G-
                """,
            left: """
                r | G2+D3-. | G2+D3-. | C+G-. |
                G2+D3-. | G2+D3-. | G2+D3-. | D3+A-. |
                D+A-. | G2+D3-. | G2+D3-. | C+G-. |
                G2+D3-. | G2+D3-. | D3+A-. | G2+D3-.~ |
                G2+D3-
                """),
        IncludedSong("susanna", "Oh! Susanna", "Stephen Foster", .medium, bpm: 144,
            right: """
                C4' D' | E G G. A' | G E C. D' | E E D C |
                D-. C' D' | E G G. A' | G E C. D' | E E D D |
                C-. r | F- F- | A A- A | G G E C |
                D-. C' D' | E G G. A' | G E C. D' | E E D D |
                C-.
                """,
            left: """
                r | C3 E+G C E+G | C E+G C E+G | C E+G C E+G |
                G2 B+D3 G2 B+D3 | C3 E+G C E+G | C E+G C E+G | C E+G G2 B+D3 |
                C3 E+G C E+G | F A+C4 F3 A+C4 | F3 A+C4 F3 A+C4 | C3 E+G C E+G |
                G2 B+D3 G2 B+D3 | C3 E+G C E+G | C E+G C E+G | C E+G G2 B+D3 |
                C3 E+G C
                """),
        IncludedSong("silent", "Silent Night", "Franz Xaver Gruber", .medium, 6, 8, bpm: 108,
            right: """
                G4'. A'' G' E. | G'. A'' G' E. | D5 D' B4. | C5 C' G4. |
                A A' C5'. B4'' A' | G'. A'' G' E. | A A' C5'. B4'' A' | G'. A'' G' E. |
                D5 D' F'. D'' B4' | C5. E. | C'. G4'' E' G'. F'' D' | C-.
                """,
            left: """
                C3' E' G' E' G' E' | C3' E' G' E' G' E' | B2' D3' G' D' G' D' | C3' E' G' E' G' E' |
                C3' F' A' F' A' F' | C3' E' G' E' G' E' | C3' F' A' F' A' F' | C3' E' G' E' G' E' |
                B2' D3' G' D' G' D' | C3' E' G' E' G' E' | C3' E' G' B2' D3' G' | C3-.
                """),
        IncludedSong("auld", "Auld Lang Syne", "Scottish traditional", .medium, fifths: -1, bpm: 100,
            right: """
                C4 | F. F' F A | G. F' G A | F. F' A C5 |
                D-. D | C. A4' A F | G. F' G A | F. D' D C |
                F-. D5 | C. A4' A F | G. F' G D5 | C. A4' A C5 |
                D-. D | C. A4' A F | G. F' G A | F. D' D C |
                F-.
                """,
            left: """
                r | F3- C4- | C3- G- | F3- C4- |
                Bb2- F3- | F3- C4- | C3- G- | Bb2- C3- |
                F- C- | F3- C4- | C3- G- | F3- C4- |
                Bb2- F3- | F3- C4- | C3- G- | Bb2- C3- |
                F-.
                """),
        IncludedSong("halls", "Deck the Halls", "Welsh traditional", .medium, fifths: -1, bpm: 132,
            right: """
                C5. Bb4' A G | F G A F | G' A' Bb' G' A. G' | F E F- |
                C5. Bb4' A G | F G A F | G' A' Bb' G' A. G' | F E F- |
                G. A' Bb G | A. Bb' C5 G4 | A' B' C5 D' E' F | E D C- |
                C. Bb4' A G | F G A F | D5' D' D' D' C. Bb4' | A G F-
                """,
            left: """
                F3- C- | F- C- | C- F- | C- F- |
                F3- C- | F- C- | C- F- | C- F- |
                C- E- | F- C- | F- D- | G- C- |
                F- C- | F- C- | Bb2- F3- | C- F-
                """),
        IncludedSong("lullaby", "Lullaby", "Johannes Brahms", .medium, 3, 4, bpm: 80,
            right: """
                E4' E' | G. E' E | G- E' G' | C5 B4. A' |
                A G D' E' | F D D' E' | F- D' F' | B' A' G B |
                C5- C4' C' | C5- A4' F' | G- E' C' | F G A |
                G- C' C' | C5- A4' F' | G- E' C' | F E D |
                C-
                """,
            left: """
                r | C3 E+G E+G | C3 E+G E+G | C3 E+G E+G |
                G2 F3+B F+B | G2 F3+B F+B | G2 F3+B F+B | G2 F3+B F+B |
                C3 E+G E+G | F3 A+C4 A3+C4 | C3 E+G E+G | G2 F3+B F+B |
                C3 E+G E+G | F3 A+C4 A3+C4 | C3 E+G E+G | D3 G G2 |
                C3-
                """),
        IncludedSong("greensleeves", "Greensleeves", "English traditional", .medium, fifths: 1, 6, 8, bpm: 126,
            right: """
                E4' | G A' B'. C5'' B4' | A F#' D'. E'' F#' | G E' E'. D#'' E' |
                F# D#' B3 E4' | G A' B'. C5'' B4' | A F#' D'. E'' F#' | G'. F#'' E' D#'. C#'' D#' |
                E-. | D5. D'. C#'' B4' | A F#' D'. E'' F#' | G E' E'. D#'' E' |
                F# D#' B3. | D5. D'. C#'' B4' | A F#' D'. E'' F#' | G4'. F#'' E' D#'. C#'' D#' |
                E.~ E
                """,
            left: """
                r | E3. G. | D. F#. | E. C. |
                B2-. | E3. G. | D. F#. | E. B2. |
                E3-. | G. D. | D. F#. | E. C. |
                B2-. | G3. D. | D. F#. | E. B2. |
                E3.~ E
                """),
        IncludedSong("king", "In the Hall of the Mountain King", "Edvard Grieg", .medium, bpm: 120,
            right: """
                A4' B' C5' D' E' C' E | D#' B4' D#5 D' Bb4' D5 | A4' B' C5' D' E' C' E' A' | G' E' C' E' G- |
                A4' B' C5' D' E' C' E | D#' B4' D#5 D' Bb4' D5 | A4' B' C5' D' E' C' E' A' | G' E' C' E' G- |
                E4' F#' G#' A' B' G#' B | C5' G#4' C5 B4' G#' B | E' F#' G#' A' B' G#' B | C5' G#4' C5 B4- |
                A4' B' C5' D' E' C' E | D#' B4' D#5 D' Bb4' D5 | A4' B' C5' D' E' C' E' A' | E' C' E' C' A4-
                """,
            left: """
                A2 E3 A2 E3 | A2 E3 A2 E3 | A2 E3 A2 E3 | C3 G C G |
                A2 E3 A2 E3 | A2 E3 A2 E3 | A2 E3 A2 E3 | C3 G C G |
                E2 B E B | E2 B E B | E2 B E B | E2 B E B |
                A2 E3 A2 E3 | A2 E3 A2 E3 | A2 E3 A2 E3 | A2 E3 A2-
                """),
        IncludedSong("canon", "Canon in D (Theme)", "Johann Pachelbel", .medium, fifths: 2, bpm: 88,
            right: """
                F#5- E- | D- C#- | B4- A- | B- C#5- |
                D+F#- C#+E- | B4+D5- A4+C#5- | G4+B- F#+A- | G+B- E+C#5- |
                D4 F# A G | F# D F# E | D B3 D4 A | G B A G |
                F#+A+D5=
                """,
            left: """
                D3- A2- | B- F#- | G- D- | G- A- |
                D3- A2- | B- F#- | G- D- | G- A- |
                D3- A2- | B- F#- | G- D- | G- A- |
                D2+D3=
                """),
        IncludedSong("swan", "Swan Lake (Theme)", "Pyotr Ilyich Tchaikovsky", .medium, bpm: 92,
            right: """
                E5- A4' B' C5' D' | E. C' E. C' | E. A4' C5' A4' F' C5' | A4-~ A' D5' C' B4' |
                E5- A4' B' C5' D' | E. C' E. C' | E. A4' C5' A4' F' C5' | A4=
                """,
            left: """
                A2' E3' A' E' A2' E3' A' E' | A2' E3' A' E' A2' E3' A' E' | A2' E3' A' E' F2' C3' F' C' | A2' E3' A' E' A2' E3' A' E' |
                A2' E3' A' E' A2' E3' A' E' | A2' E3' A' E' A2' E3' A' E' | A2' E3' A' E' F2' C3' F' C' | A2+E3=
                """),
        IncludedSong("minuet", "Minuet in G", "Christian Petzold", .hard, fifths: 1, 3, 4, bpm: 112,
            right: """
                D5 G4' A' B' C5' | D G4 G | E5 C' D' E' F#' | G G4 G |
                C5 D' C' B4' A' | B C5' B4' A' G' | F# G' A' B' G' | A-. |
                D5 G4' A' B' C5' | D G4 G | E5 C' D' E' F#' | G G4 G |
                C5 D' C' B4' A' | B C5' B4' A' G' | A B' A' G' F#' | G-. |
                B5 G' A' B' G' | A D' E' F#' D' | G E' F#' G' D' | C# B4' C#5' A4 |
                A' B' C#5' D' E' F#' | G F# E | F# A4 C#5 | D-. |
                D G4' F#' G | E5 G4' F#' G | D5 C B4 | A' G' F#' G' A |
                D' E' F#' G' A' B' | C5 B4 A | B' D5' G4 F# | G-.
                """,
            left: """
                G3+B+D4- A3 | B-. | C4-. | B3-. |
                A-. | G-. | D4 B3 G | D4 D3' C4' B3' A' |
                B- A | G B G | C4-. | B3 C4' B3' A' G' |
                A- F# | G- B | C4 D D3 | G- G2 |
                G3-. | F#-. | E G E | A- A2 |
                A3-. | B D4 C# | D F#3 A | D4 D3 C4 |
                B3- B | C4- C | B3 A G | D4-. |
                D3- F# | E G F# | G B2 D3 | G D G2
                """),
        IncludedSong("elise", "Für Elise (Opening)", "Ludwig van Beethoven", .hard, 3, 8, bpm: 120,
            right: """
                E5'' D#'' | E5'' D#'' E'' B4'' D5'' C'' | A4' r'' C'' E'' A'' | B' r'' E'' G#'' B'' |
                C5' r'' E4'' E5'' D#'' | E5'' D#'' E'' B4'' D5'' C'' | A4' r'' C'' E'' A'' | B' r'' E'' C5'' B4'' |
                A' r'' B'' C5'' D'' | E'. G4'' F5'' E'' | D'. F4'' E5'' D'' | C'. E4'' D5'' C'' |
                B4' E'' E'' E5'' E4'' | E5'' E'' E6'' D#5'' E'' D#'' | E'' D#'' E'' D#'' E'' D#'' | E5'' D#'' E'' B4'' D5'' C'' |
                A4' r'' C'' E'' A'' | B' r'' E'' G#'' B'' | C5' r'' E4'' E5'' D#'' | E5'' D#'' E'' B4'' D5'' C'' |
                A4' r'' C'' E'' A'' | B' r'' E'' C5'' B4'' | A
                """,
            left: """
                r | r | A2'' E3'' A'' r'' r' | E2'' E3'' G#'' r'' r' |
                A2'' E3'' A'' r'' r' | r | A2'' E3'' A'' r'' r' | E2'' E3'' G#'' r'' r' |
                A2'' E3'' A'' r'' r' | C3'' G'' C4'' r'' r' | G2'' G3'' B'' r'' r' | A2'' E3'' A'' r'' r' |
                E2'' E3'' r' r' | r | r | r |
                A2'' E3'' A'' r'' r' | E2'' E3'' G#'' r'' r' | A2'' E3'' A'' r'' r' | r |
                A2'' E3'' A'' r'' r' | E2'' E3'' G#'' r'' r' | A2'' E3'' A'' r''
                """),
        IncludedSong("prelude", "Prelude in C", "Johann Sebastian Bach", .hard, bpm: 66,
            right: """
                r' G4'' C5'' E5'' G4'' C5'' E5'' r' G4'' C5'' E5'' G4'' C5'' E5'' | r' A4'' D5'' F5'' A4'' D5'' F5'' r' A4'' D5'' F5'' A4'' D5'' F5'' |
                r' G4'' D5'' F5'' G4'' D5'' F5'' r' G4'' D5'' F5'' G4'' D5'' F5'' | r' G4'' C5'' E5'' G4'' C5'' E5'' r' G4'' C5'' E5'' G4'' C5'' E5'' |
                r' A4'' E5'' A5'' A4'' E5'' A5'' r' A4'' E5'' A5'' A4'' E5'' A5'' | r' F#4'' A4'' D5'' F#4'' A4'' D5'' r' F#4'' A4'' D5'' F#4'' A4'' D5'' |
                r' G4'' D5'' G5'' G4'' D5'' G5'' r' G4'' D5'' G5'' G4'' D5'' G5'' | r' E4'' G4'' C5'' E4'' G4'' C5'' r' E4'' G4'' C5'' E4'' G4'' C5'' |
                r' E4'' G4'' C5'' E4'' G4'' C5'' r' E4'' G4'' C5'' E4'' G4'' C5'' | r' D4'' F#4'' C5'' D4'' F#4'' C5'' r' D4'' F#4'' C5'' D4'' F#4'' C5'' |
                r' D4'' G4'' B4'' D4'' G4'' B4'' r' D4'' G4'' B4'' D4'' G4'' B4'' | r' E4'' G4'' C#5'' E4'' G4'' C#5'' r' E4'' G4'' C#5'' E4'' G4'' C#5'' |
                r' D4'' A4'' D5'' D4'' A4'' D5'' r' D4'' A4'' D5'' D4'' A4'' D5'' | r' D4'' F4'' B4'' D4'' F4'' B4'' r' D4'' F4'' B4'' D4'' F4'' B4'' |
                r' C4'' G4'' C5'' C4'' G4'' C5'' r' C4'' G4'' C5'' C4'' G4'' C5'' | r' A3'' C4'' F4'' A3'' C4'' F4'' r' A3'' C4'' F4'' A3'' C4'' F4'' |
                r' A3'' C4'' F4'' A3'' C4'' F4'' r' A3'' C4'' F4'' A3'' C4'' F4'' | r' G3'' B3'' F4'' G3'' B3'' F4'' r' G3'' B3'' F4'' G3'' B3'' F4'' |
                r' G3'' C4'' E4'' G3'' C4'' E4'' r' G3'' C4'' E4'' G3'' C4'' E4'' | r' Bb3'' C4'' E4'' Bb3'' C4'' E4'' r' Bb3'' C4'' E4'' Bb3'' C4'' E4'' |
                r' A3'' C4'' E4'' A3'' C4'' E4'' r' A3'' C4'' E4'' A3'' C4'' E4'' | r' A3'' C4'' Eb4'' A3'' C4'' Eb4'' r' A3'' C4'' Eb4'' A3'' C4'' Eb4'' |
                r' B3'' C4'' D4'' B3'' C4'' D4'' r' B3'' C4'' D4'' B3'' C4'' D4'' | r' G3'' B3'' D4'' G3'' B3'' D4'' r' G3'' B3'' D4'' G3'' B3'' D4'' |
                r' G3'' C4'' E4'' G3'' C4'' E4'' r' G3'' C4'' E4'' G3'' C4'' E4'' | r' G3'' C4'' F4'' G3'' C4'' F4'' r' G3'' C4'' F4'' G3'' C4'' F4'' |
                r' G3'' B3'' F4'' G3'' B3'' F4'' r' G3'' B3'' F4'' G3'' B3'' F4'' | r' A3'' C4'' F#4'' A3'' C4'' F#4'' r' A3'' C4'' F#4'' A3'' C4'' F#4'' |
                r' G3'' C4'' G4'' G3'' C4'' G4'' r' G3'' C4'' G4'' G3'' C4'' G4'' | r' G3'' C4'' F4'' G3'' C4'' F4'' r' G3'' C4'' F4'' G3'' C4'' F4'' |
                r' G3'' B3'' F4'' G3'' B3'' F4'' r' G3'' B3'' F4'' G3'' B3'' F4'' | r' G3'' Bb3'' E4'' G3'' Bb3'' E4'' r' G3'' Bb3'' E4'' G3'' Bb3'' E4'' |
                r' F3'' A3'' C4'' F4'' C4'' A3'' C4'' A3'' F3'' A3'' F3'' D3'' F3'' D3'' | r' G4'' B4'' D5'' F5'' D5'' B4'' D5'' B4'' G4'' B4'' D4'' F4'' E4'' D4'' |
                E4+G4+C5=
                """,
            left: """
                r'' E4'.~ E4 r'' E4'.~ E4 | r'' D4'.~ D4 r'' D4'.~ D4 |
                r'' D4'.~ D4 r'' D4'.~ D4 | r'' E4'.~ E4 r'' E4'.~ E4 |
                r'' E4'.~ E4 r'' E4'.~ E4 | r'' D4'.~ D4 r'' D4'.~ D4 |
                r'' D4'.~ D4 r'' D4'.~ D4 | r'' C4'.~ C4 r'' C4'.~ C4 |
                r'' C4'.~ C4 r'' C4'.~ C4 | r'' A3'.~ A3 r'' A3'.~ A3 |
                r'' B3'.~ B3 r'' B3'.~ B3 | r'' Bb3'.~ Bb3 r'' Bb3'.~ Bb3 |
                r'' A3'.~ A3 r'' A3'.~ A3 | r'' Ab3'.~ Ab3 r'' Ab3'.~ Ab3 |
                r'' G3'.~ G3 r'' G3'.~ G3 | r'' F3'.~ F3 r'' F3'.~ F3 |
                r'' F3'.~ F3 r'' F3'.~ F3 | r'' D3'.~ D3 r'' D3'.~ D3 |
                r'' E3'.~ E3 r'' E3'.~ E3 | r'' G3'.~ G3 r'' G3'.~ G3 |
                r'' F3'.~ F3 r'' F3'.~ F3 | r'' C3'.~ C3 r'' C3'.~ C3 |
                r'' F3'.~ F3 r'' F3'.~ F3 | r'' F3'.~ F3 r'' F3'.~ F3 |
                r'' E3'.~ E3 r'' E3'.~ E3 | r'' D3'.~ D3 r'' D3'.~ D3 |
                r'' D3'.~ D3 r'' D3'.~ D3 | r'' Eb3'.~ Eb3 r'' Eb3'.~ Eb3 |
                r'' E3'.~ E3 r'' E3'.~ E3 | r'' D3'.~ D3 r'' D3'.~ D3 |
                r'' D3'.~ D3 r'' D3'.~ D3 | r'' C3'.~ C3 r'' C3'.~ C3 |
                r'' C3'.~ C3-. | r'' B2'.~ B2-. |
                C3=
                """,
            leftLower: """
                C4- C4- | C4- C4- |
                B3- B3- | C4- C4- |
                C4- C4- | C4- C4- |
                B3- B3- | B3- B3- |
                A3- A3- | D3- D3- |
                G3- G3- | G3- G3- |
                F3- F3- | F3- F3- |
                E3- E3- | E3- E3- |
                D3- D3- | G2- G2- |
                C3- C3- | C3- C3- |
                F2- F2- | F#2- F#2- |
                Ab2- Ab2- | G2- G2- |
                G2- G2- | G2- G2- |
                G2- G2- | G2- G2- |
                G2- G2- | G2- G2- |
                G2- G2- | C2- C2- |
                C2= | C2= |
                C2=
                """),
    ]
}
