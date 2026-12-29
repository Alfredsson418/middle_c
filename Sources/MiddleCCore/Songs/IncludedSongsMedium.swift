/// Tunes with a busier left hand, arranged by us.
extension IncludedSong {
    static let mediumSongs: [IncludedSong] = [
        IncludedSong("sailor", "Drunken Sailor", "Sea shanty", .medium, 2, 4, bpm: 100,
            right: """
                A4' A'' A'' A' A'' A'' | A4' D' F' A' | G4' G'' G'' G' G'' G'' | G4' C' E' G' | A4' A'' A'' A' A'' A'' |
                A4' B' C5' D' | C5' A4' G' E' | D4 D | A4 A'. A'' | A4' D' F' A' | G4 G'. G'' | G4' C' E' G' | A4 A'. A'' |
                A4' B' C5' D' | C5' A4' G' E' | D4 D | A4' A'' A'' A' A'' A'' | A4' D' F' A' | G4' G'' G'' G' G'' G'' | G4' C' E' G' |
                A4' A'' A'' A' A'' A'' | A4' B' C5' D' | C5' A4' G' E' | D4 D | A5 A'. A'' | A5' D' F' A' | G5 G'. G'' |
                G5' C' E' G' | A5 A'. A'' | A5' B' C6' D' | C5' A4' G' E' | D4 D
                """,
            left: """
                D3+A D+A | D3+A D+A | C3+G C+G | C3+G C+G | D3+A D+A | D3+A D+A | C3+G C+G | D3+A D+A | D3+A D+A | D3+A D+A |
                C3+G C+G | C3+G C+G | D3+A D+A | D3+A D+A | C3+G C+G | D3+A D+A | D3' A' D' A' | D3' A' D' A' | C3' G' C' G' |
                C3' G' C' G' | D3' A' D' A' | D3' A' D' A' | C3' G' A2' C3' | D3 A2 | D3' A' D' A' | D3' A' D' A' | C3' G' C' G' |
                C3' G' C' G' | D3' A' D' A' | D3' A' D' A' | C3' G' A2' C3' | D3+A D+A
                """),
        IncludedSong("susanna-2", "Oh! Susanna", "Stephen Foster", .medium, bpm: 144,
            right: """
                C4' D' | E4 G G. A' | G4 E C. D' | E4 E D C | D4-. C' D' | E4 G G. A' | G4 E C. D' | E4 E D D | C4-. r | F4- F- |
                A4 A- A | G4 G E C | D4-. C' D' | E4 G G. A' | G4 E C. D' | E4 E D D | C4-. C' D' | E4 G G. A' | G4 E C. D' |
                E4 E D C | D4-. C' D' | E4 G G. A' | G4 E C. D' | E4 E D D | C4-. r | F4- F- | A4 A- A | G4 G E C | D4-. C' D' |
                E4 G G. A' | G4 E C. D' | E4 E D D | C4-.
                """,
            left: """
                r | C3 E+G C E+G | C3 E+G C E+G | C3 E+G C E+G | G2 B+D3 G2 B+D3 | C3 E+G C E+G | C3 E+G C E+G | C3 E+G G2 B+D3 |
                C3 E+G C E+G | F3 A+C4 F3 A+C4 | F3 A+C4 F3 A+C4 | C3 E+G C E+G | G2 B+D3 G2 B+D3 | C3 E+G C E+G | C3 E+G C E+G |
                C3 E+G G2 B+D3 | C3 E+G C r | C3 G E G | C3 G E G | C3 G E G | G2 D3 B2 D3 | C3 G E G | C3 G E G | C3 G G2 B |
                C3 G E G | F3 C4 A3 C4 | F3 C4 A3 C4 | C3 G E G | G2 D3 B2 D3 | C3 G E G | C3 G E G | C3 G G2 B | C3 G C
                """),
        IncludedSong("silent-2", "Silent Night", "Franz Xaver Gruber", .medium, 6, 8, bpm: 108,
            right: """
                G4'. A'' G' E. | G4'. A'' G' E. | D5 D' B4. | C5 C' G4. | A4 A' C5'. B4'' A' | G4'. A'' G' E. | A4 A' C5'. B4'' A' |
                G4'. A'' G' E. | D5 D' F'. D'' B4' | C5. E. | C5'. G4'' E' G'. F'' D' | C4-. | E4+G'. F+A'' E+G' C+E. |
                E4+G'. F+A'' E+G' C+E. | F4+D5 F4+D5' D4+B. | E4+C5 E4+C5' E4+G. | F4+A F+A' A+C5'. G4+B'' F+A' |
                E4+G'. F+A'' E+G' C+E. | F4+A F+A' A+C5'. G4+B'' F+A' | E4+G'. F+A'' E+G' C+E. | B4+D5 B4+D5' D+F'. B4+D5'' G4+B' |
                G4+C5. C+E. | E4+C5'. E4+G'' C+E' B3+G4'. B3+F4'' B3+D4' | C4-.
                """,
            left: """
                C3' E' G' E' G' E' | C3' E' G' E' G' E' | B2' D3' G' D' G' D' | C3' E' G' E' G' E' | C3' F' A' F' A' F' |
                C3' E' G' E' G' E' | C3' F' A' F' A' F' | C3' E' G' E' G' E' | B2' D3' G' D' G' D' | C3' E' G' E' G' E' |
                C3' E' G' B2' D3' G' | C3-. | C3. G. | C3. G. | G2. D3. | C3. G. | F3. C. | C3. G. | F3. C. | C3. G. | G2. D3. |
                C3. G. | G2. G. | C3-.
                """),
        IncludedSong("auld-2", "Auld Lang Syne", "Scottish traditional", .medium, fifths: -1, bpm: 100,
            right: """
                C4 | F4. F' F A | G4. F' G A | F4. F' A C5 | D5-. D | C5. A4' A F | G4. F' G A | F4. D' D C | F4-. D5 | C5. A4' A F |
                G4. F' G D5 | C5. A4' A C5 | D5-. D | C5. A4' A F | G4. F' G A | F4. D' D C | F4-. C | F4. F' F A | G4. F' G A |
                F4. F' A C5 | D5-. D | C5. A4' A F | G4. F' G A | F4. D' D C | F4-. D5 | C5. A4' A F | G4. F' G D5 | C5. A4' A C5 |
                D5-. D | C5. A4' A F | G4. F' G A | F4. D' D C | F4-.
                """,
            left: """
                r | F3- C4- | C3- G- | F3- C4- | Bb2- F3- | F3- C4- | C3- G- | Bb2- C3- | F3- C- | F3- C4- | C3- G- | F3- C4- |
                Bb2- F3- | F3- C4- | C3- G- | Bb2- C3- | F3-. r | F3 A C4 A3 | C3 E G E | F3 A C4 A3 | Bb2 D3 F D | F3 A C4 A3 |
                C3 E G E | Bb2 D3 C E | F3 A C E | F3 A C4 A3 | C3 E G E | F3 A C4 A3 | Bb2 D3 F D | F3 A C4 A3 | C3 E G E |
                Bb2 D3 C E | F3 C F2
                """),
        IncludedSong("halls-2", "Deck the Halls", "Welsh traditional", .medium, fifths: -1, bpm: 132,
            right: """
                C5. Bb4' A G | F4 G A F | G4' A' Bb' G' A. G' | F4 E F- | C5. Bb4' A G | F4 G A F | G4' A' Bb' G' A. G' | F4 E F- |
                G4. A' Bb G | A4. Bb' C5 G4 | A4' B' C5 D' E' F | E5 D C- | C5. Bb4' A G | F4 G A F | D5' D' D' D' C. Bb4' | A4 G F- |
                C5. Bb4' A G | F4 G A F | G4' A' Bb' G' A. G' | F4 E F- | C5. Bb4' A G | F4 G A F | G4' A' Bb' G' A. G' | F4 E F- |
                G4. A' Bb G | A4. Bb' C5 G4 | A4' B' C5 D' E' F | E5 D C- | C5. Bb4' A G | F4 G A F | D5' D' D' D' C. Bb4' | A4 G F-
                """,
            left: """
                F3- C- | F3- C- | C3- F- | C3- F- | F3- C- | F3- C- | C3- F- | C3- F- | C3- E- | F3- C- | F3- D- | G3- C- | F3- C- |
                F3- C- | Bb2- F3- | C3- F- | F3 A+C4 F3 A+C4 | F3 A+C4 F3 A+C4 | C3 E+Bb F A+C4 | C3 E+Bb F- | F3 A+C4 F3 A+C4 |
                F3 A+C4 F3 A+C4 | C3 E+Bb F A+C4 | C3 E+Bb F- | C3 E+G C E+G | F3 A+C4 F3 A+C4 | F3 A+C4 D3 F+A | G2 D3+F C- |
                F3 A+C4 F3 A+C4 | F3 A+C4 F3 A+C4 | Bb2 D3+F F A+C4 | C3 E+Bb F-
                """),
        IncludedSong("noel", "The First Noel", "English traditional", .medium, fifths: 2, 3, 4, bpm: 100,
            right: """
                F#4' E' | D4. E' F#' G' | A4- B' C#5' | D5 C# B4 | A4- B' C#5' | D5 C# B4 | A4 B C#5 | D5 A4 G | F#4- F#' E' |
                D4. E' F#' G' | A4- B' C#5' | D5 C# B4 | A4- B' C#5' | D5 C# B4 | A4 B C#5 | D5 A4 G | F#4- F#' E' | D4. E' F#' G' |
                A4- D5' C#' | B4- B | A4- A | D5 C# B4 | A4 B C#5 | D5 A4 G | F#4- F#' E' | D4. E' F#' G' | A4- B' C#5' | D5 C# B4 |
                A4- B' C#5' | D5 C# B4 | A4 B C#5 | D5 A4 G | F#4- F#' E' | D4. E' F#' G' | A4- B' C#5' | D5 C# B4 | A4- B' C#5' |
                D5 C# B4 | A4 B C#5 | D5 A4 G | F#4- F#' E' | D4. E' F#' G' | A4- D5' C#' | B4- B | A4- A | D5 C# B4 | A4 B C#5 |
                D5 A4 G | F#4-
                """,
            left: """
                r | D3-. | F#3-. | F#3- G | D3-. | F#3- G | F#3- E | D3- A2 | D3-. | D3-. | F#3-. | F#3- G | D3-. | F#3- G | F#3- E |
                D3- A2 | D3-. | D3-. | F#3-. | G3- E | D3- F# | F#3- G | F#3- E | D3- A2 | D3-. | D3 F#+A F#+A | F#3 A+D4 A3+D4 |
                F#3 A G+B | D3 F#+A F#+A | F#3 A G+B | D3 F#+A E | D3 F#+A A2 | D3 F#+A F#+A | D3 F#+A F#+A | F#3 A+D4 A3+D4 |
                F#3 A G+B | D3 F#+A F#+A | F#3 A G+B | D3 F#+A E | D3 F#+A A2 | D3 F#+A F#+A | D3 F#+A F#+A | F#3 A+D4 A3+D4 |
                G3 B+D4 G3+B | D3 F#+A F#+A | F#3 A G | F#3 D E | D3 F#+A A2 | D3-
                """),
        IncludedSong("lullaby-2", "Lullaby", "Johannes Brahms", .medium, 3, 4, bpm: 80,
            right: """
                E4' E' | G4. E' E | G4- E' G' | C5 B4. A' | A4 G D' E' | F4 D D' E' | F4- D' F' | B4' A' G B | C5- C4' C' |
                C5- A4' F' | G4- E' C' | F4 G A | G4- C' C' | C5- A4' F' | G4- E' C' | F4 E D | C4- E' E' | G4. E' E | G4- E' G' |
                C5 B4. A' | A4 G D' E' | F4 D D' E' | F4- D' F' | B4' A' G B | C5- C4' C' | C5- A4' F' | G4- E' C' | F4 G A |
                G4- C' C' | C5- A4' F' | G4- E' C' | F4 E D | C4-
                """,
            left: """
                r | C3 E+G E+G | C3 E+G E+G | C3 E+G E+G | G2 F3+B F+B | G2 F3+B F+B | G2 F3+B F+B | G2 F3+B F+B | C3 E+G E+G |
                F3 A+C4 A3+C4 | C3 E+G E+G | G2 F3+B F+B | C3 E+G E+G | F3 A+C4 A3+C4 | C3 E+G E+G | D3 G G2 | C3- r |
                C3' G' E' G' E' G' | C3' G' E' G' E' G' | C3' G' E' G' E' G' | G2' D3' F' D' F' D' | G2' D3' F' D' F' D' |
                G2' D3' F' D' F' D' | G2' D3' F' D' F' D' | C3' G' E' G' E' G' | F3' C4' A3' C4' A3' C4' | C3' G' E' G' E' G' |
                G2' D3' F' D' F' D' | C3' G' E' G' E' G' | F3' C4' A3' C4' A3' C4' | C3' G' E' G' E' G' | D3' G' D' G' G2' B' | C3-
                """),
        IncludedSong("scarborough", "Scarborough Fair", "English traditional", .medium, fifths: 1, 3, 4, bpm: 116,
            right: """
                E4- E | B4- B | F#4. G' F# | E4-.~ | E4 B D5 | E5- D | B4 C#5 A4 | B4-.~ | B4- E5 | E5- E | D5- B4 | B4 A G |
                F#4 D-~ | D4-. | E4- B | A4- G | F#4 E D | E4-.~ | E4-. | E4- E | B4- B | F#4. G' F# | E4-.~ | E4 B D5 | E5- D |
                B4 C#5 A4 | B4-.~ | B4- E5 | E5- E | D5- B4 | B4 A G | F#4 D-~ | D4-. | E4- B | A4- G | F#4 E D | E4-.~ | E4-.
                """,
            left: """
                E3-. | E3-. | D3-. | E3-. | E3-. | E3-. | A3-. | E3-. | E3-. | E3-. | G3-. | G3-. | D3-. | D3-. | E3-. | A3-. | D3-. |
                E3-. | E3-. | E3' B' G' B' G' B' | E3' B' G' B' G' B' | D3' A' F#' A' F#' A' | E3' B' G' B' G' B' |
                E3' B' G' B' G' B' | E3' B' G' B' G' B' | A2' E3' A' E' C#' E' | E3' B' G' B' G' B' | E3' B' G' B' G' B' |
                E3' B' G' B' G' B' | G2' D3' B' D' G' D' | G2' D3' B' D' G' D' | D3' A' F#' A' F#' A' | D3' A' F#' A' F#' A' |
                E3' B' G' B' G' B' | A2' E3' A' E' C#' E' | D3' A' F#' A' F#' A' | E3' B' G' B' G' B' | E3-.
                """),
        IncludedSong("greensleeves-2", "Greensleeves", "English traditional", .medium, fifths: 1, 6, 8, bpm: 126,
            right: """
                E4' | G4 A' B'. C5'' B4' | A4 F#' D'. E'' F#' | G4 E' E'. D#'' E' | F#4 D#' B3 E4' | G4 A' B'. C5'' B4' |
                A4 F#' D'. E'' F#' | G4'. F#'' E' D#'. C#'' D#' | E4-. | D5. D'. C#'' B4' | A4 F#' D'. E'' F#' | G4 E' E'. D#'' E' |
                F#4 D#' B3. | D5. D'. C#'' B4' | A4 F#' D'. E'' F#' | G4'. F#'' E' D#'. C#'' D#' | E4.~ E E' | G4 A' B'. C5'' B4' |
                A4 F#' D'. E'' F#' | G4 E' E'. D#'' E' | F#4 D#' B3 E4' | G4 A' B'. C5'' B4' | A4 F#' D'. E'' F#' |
                G4'. F#'' E' D#'. C#'' D#' | E4-. | D5. D'. C#'' B4' | A4 F#' D'. E'' F#' | G4 E' E'. D#'' E' | F#4 D#' B3. |
                D5. D'. C#'' B4' | A4 F#' D'. E'' F#' | G4'. F#'' E' D#'. C#'' D#' | E4.~ E
                """,
            left: """
                r | E3. G. | D3. F#. | E3. C. | B2-. | E3. G. | D3. F#. | E3. B2. | E3-. | G3. D. | D3. F#. | E3. C. | B2-. | G3. D. |
                D3. F#. | E3. B2. | E3-. | E3' G' B' E' G' B' | D3' F#' A' D' F#' A' | E3' G' B' C' E' G' |
                B2' D#3' F#' B2' D#3' F#' | E3' G' B' E' G' B' | D3' F#' A' D' F#' A' | E3' G' B' B2' D#3' F#' | E3' G' B' E. |
                G3' B' D4' G3' B' D4' | D3' F#' A' D' F#' A' | E3' G' B' C' E' G' | B2' D#3' F#' B2' D#3' F#' |
                G3' B' D4' G3' B' D4' | D3' F#' A' D' F#' A' | E3' G' B' B2' D#3' F#' | E3' G' B' E
                """),
        IncludedSong("londonderry", "Londonderry Air", "Irish traditional", .medium, bpm: 72,
            right: """
                B3' C4' D' | E4. D' E' A' G' E' | D4' C' A3 r' C4' E' F' | G4. A' G' E' C' E' | D4- r' B3' C4' D' |
                E4. D' E' A' G' E' | D4' C' A3' G#' A' B' C4' D' | E4. F' E' D' C' D' | C4- r' G' A' B' | C5. B4' B' A' G' A' |
                G4' E' C r' G' A' B' | C5. B4' B' A' G' E' | D4- r' G' G' G' | E5. D' D' C' A4' C5' | G4' E' C r' B3' C4' D' |
                E4' A' G' E' D' C' A3' B' | C4-~ C' B3' C4' D' | E4. D' E' A' G' E' | D4' C' A3 r' C4' E' F' | G4. A' G' E' C' E' |
                D4- r' B3' C4' D' | E4. D' E' A' G' E' | D4' C' A3' G#' A' B' C4' D' | E4. F' E' D' C' D' | C4- r' G' A' B' |
                C5. B4' B' A' G' A' | G4' E' C r' G' A' B' | C5. B4' B' A' G' E' | D4- r' G' G' G' | E5. D' D' C' A4' C5' |
                G4' E' C r' B3' C4' D' | E4' A' G' E' D' C' A3' B' | C4- C'
                """,
            left: """
                r | C3- E- | F3- F- | C3- E- | G2- B- | C3- E- | F3- G2- | C3- G2- | C3- C- | C3- F- | C3- E- | A2- E3- | G2- B- |
                C3- F- | C3- A2- | C3- G2- | C3-. r | C3 G E G | F2 C3 F C | C3 G E G | G2 D3 B2 D3 | C3 G E G | F2 C3 G2 B |
                C3 G G2 B | C3 G E- | C3 G F A | C3 G E G | A2 E3 C E | G2 D3 B2 D3 | C3 G F A | C3 G A2 E3 | C3 G G2 B | C3- C'
                """),
        IncludedSong("korobeiniki", "Korobeiniki", "Russian traditional", .medium, bpm: 132,
            right: """
                E5 B4' C5' D C' B4' | A4 A' C5' E D' C' | B4. C5' D E | C5 A4 A r | D5. F' A G' F' | E5. C' E D' C' | B4 B' C5' D E |
                C5 A4 A r | E5- C- | D5- B4- | C5- A4- | G#4-. r | E5- C- | D5- B4- | C5 E A A | G#5-. r | E5 B4' C5' D C' B4' |
                A4 A' C5' E D' C' | B4. C5' D E | C5 A4 A r | D5. F' A G' F' | E5. C' E D' C' | B4 B' C5' D E | C5 A4 A r | E5- C- |
                D5- B4- | C5- A4- | G#4-. r | E5- C- | D5- B4- | C5 E A A | G#5-. r | E5 B4' C5' D C' B4' | A4 A' C5' E D' C' |
                B4. C5' D E | C5 A4 A r | D5. F' A G' F' | E5. C' E D' C' | B4 B' C5' D E | C5 A4 A r
                """,
            left: """
                E2 G#+B E G#+B | A2 C3+E A2 C3+E | E2 G#+B E G#+B | A2 E3 A2 r | D3 F+A D F+A | C3 E+G C E+G | E2 G#+B E G#+B |
                A2 E3 A2 r | A2- E3- | E2- B- | A2- E3- | E2 B E r | A2- E3- | E2- B- | A2- E3- | E2 B E r |
                E2' B' E' B' E' B' E' B' | A2' E3' A2' E3' A2' E3' A2' E3' | E2' B' E' B' E' B' E' B' | A2 E3 A2 r |
                D3' A' D' A' D' A' D' A' | C3' G' C' G' C' G' C' G' | E2' B' E' B' E' B' E' B' | A2 E3 A2 r | A2 C3+E A2 C3+E |
                E2 G#+B E G#+B | A2 C3+E A2 C3+E | E2 B E r | A2 C3+E A2 C3+E | E2 G#+B E G#+B | A2 C3+E A2 C3+E | E2 B E r |
                E2' B' E' B' E' B' E' B' | A2' E3' A2' E3' A2' E3' A2' E3' | E2' B' E' B' E' B' E' B' | A2 E3 A2 r |
                D3' A' D' A' D' A' D' A' | C3' G' C' G' C' G' C' G' | E2' B' E' B' E' B' E' B' | A2 E3 A2 r
                """),
        IncludedSong("king-2", "In the Hall of the Mountain King", "Edvard Grieg", .medium, bpm: 120,
            right: """
                A4' B' C5' D' E' C' E | D#5' B4' D#5 D' Bb4' D5 | A4' B' C5' D' E' C' E' A' | G5' E' C' E' G- |
                A4' B' C5' D' E' C' E | D#5' B4' D#5 D' Bb4' D5 | A4' B' C5' D' E' C' E' A' | G5' E' C' E' G- |
                E4' F#' G#' A' B' G#' B | C5' G#4' C5 B4' G#' B | E4' F#' G#' A' B' G#' B | C5' G#4' C5 B4- | A4' B' C5' D' E' C' E |
                D#5' B4' D#5 D' Bb4' D5 | A4' B' C5' D' E' C' E' A' | E5' C' E' C' A4- | A5' B' C6' D' E' C' E |
                D#6' B5' D#6 D' Bb5' D6 | A5' B' C6' D' E' C' E' A' | G6' E' C' E' G- | A5' B' C6' D' E' C' E |
                D#6' B5' D#6 D' Bb5' D6 | A5' B' C6' D' E' C' E' A' | G6' E' C' E' G- | E4' F#' G#' A' B' G#' B |
                C5' G#4' C5 B4' G#' B | E4' F#' G#' A' B' G#' B | C5' G#4' C5 B4- | A5' B' C6' D' E' C' E | D#6' B5' D#6 D' Bb5' D6 |
                A5' B' C6' D' E' C' E' A' | E6' C' E' C' A5- | A4+C5+E r A4+C5+E r | A4+C5+E r A4+C5+E r | E4+G#+B r r- | A4+C5+E+A=
                """,
            left: """
                A2 E3 A2 E3 | A2 E3 A2 E3 | A2 E3 A2 E3 | C3 G C G | A2 E3 A2 E3 | A2 E3 A2 E3 | A2 E3 A2 E3 | C3 G C G | E2 B E B |
                E2 B E B | E2 B E B | E2 B E B | A2 E3 A2 E3 | A2 E3 A2 E3 | A2 E3 A2 E3 | A2 E3 A2- | A2 C3+E A2 C3+E |
                A2 C3+E A2 C3+E | A2 C3+E A2 C3+E | C3 E+G C E+G | A2 C3+E A2 C3+E | A2 C3+E A2 C3+E | A2 C3+E A2 C3+E |
                C3 E+G C E+G | E2 G#+B E G#+B | E2 G#+B E G#+B | E2 G#+B E G#+B | E2 G#+B E G#+B | A2 C3+E A2 C3+E | A2 C3+E A2 C3+E |
                A2 C3+E A2 C3+E | A2 C3+E A2- | A2+E3 r A2+E3 r | A2+E3 r A2+E3 r | E2+E3 r r- | A2+E3=
                """),
        IncludedSong("canon-2", "Canon in D (Theme and Variations)", "Johann Pachelbel", .medium, fifths: 2, bpm: 88,
            right: """
                F#5- E- | D5- C#- | B4- A- | B4- C#5- | D5+F#- C#+E- | B4+D5- A4+C#5- | G4+B- F#+A- | G4+B- E+C#5- | D4 F# A G |
                F#4 D F# E | D4 B3 D4 A | G4 B A G | F#5' G' A' F#' E' F#' G' E' | D5' E' F#' D' C#' D' E' C#' |
                B4' C#5' D' B4' A' B' C#5' A4' | G4' A' B' D5' C#' B4' C#5' E' | D5' F#' A' F#' C#' E' A' E' |
                B4' D5' F#' D' A4' C#5' F#' C#' | G4' B' D5' B4' F#' A' D5' A4' | G4' B' D5' B4' A' C#5' E' C#' | F#5- E- | D5- C#- |
                B4- A- | B4- C#5- | F#4+A+D5=
                """,
            left: """
                D3- A2- | B2- F#- | G2- D- | G2- A- | D3- A2- | B2- F#- | G2- D- | G2- A- | D3- A2- | B2- F#- | G2- D- | G2- A- |
                D3- A2- | B2- F#- | G2- D- | G2- A- | D3 A A2 E3 | B2 F#3 F#2 C#3 | G2 D3 D2 A | G2 D3 A2 E3 | D3 A A2 E3 |
                B2 F#3 F#2 C#3 | G2 D3 D2 A | G2 D3 A2 E3 | D2+D3=
                """),
        IncludedSong("swan-2", "Swan Lake (Theme)", "Pyotr Ilyich Tchaikovsky", .medium, bpm: 92,
            right: """
                E5- A4' B' C5' D' | E5. C' E. C' | E5. A4' C5' A4' F' C5' | A4-~ A' D5' C' B4' | E5- A4' B' C5' D' | E5. C' E. C' |
                E5. A4' C5' A4' F' C5' | A4= | B4 C5 D E' F' | G5. F' E F' G' | A5. G' F G' A' | B5. A' E' C' B4' A' | B4 C5 D E' F' |
                G5. F' E F' G' | A5. G' F G' A' | Bb5. F' D F' Bb' | B5. F#' B' A' G#' E' | E5- A4' B' C5' D' | E5. C' E. C' |
                E5. A4' C5' A4' F' C5' | A4-~ A' D5' C' B4' | E5- A4' B' C5' D' | E5. C' E. C' | E5. A4' C5' A4' F' C5' | A4=
                """,
            left: """
                A2' E3' A' E' A2' E3' A' E' | A2' E3' A' E' A2' E3' A' E' | A2' E3' A' E' F2' C3' F' C' |
                A2' E3' A' E' A2' E3' A' E' | A2' E3' A' E' A2' E3' A' E' | A2' E3' A' E' A2' E3' A' E' |
                A2' E3' A' E' F2' C3' F' C' | A2+E3= | G2' D3' F' D' G2' D3' F' D' | C3' E' G' E' C' E' G' E' |
                F2' C3' F' C' F2' C3' F' C' | A2' E3' A' E' A2' E3' A' E' | G2' D3' F' D' G2' D3' F' D' | C3' E' G' E' C' E' G' E' |
                F2' C3' F' C' F2' C3' F' C' | Bb2' D3' F' D' Bb2' D3' F' D' | B2' D#3' F#' D#' E2' B' E3' B2' |
                A2' E3' A' E' A2' E3' A' E' | A2' E3' A' E' A2' E3' A' E' | A2' E3' A' E' F2' C3' F' C' |
                A2' E3' A' E' A2' E3' A' E' | A2' E3' A' E' A2' E3' A' E' | A2' E3' A' E' A2' E3' A' E' |
                A2' E3' A' E' F2' C3' F' C' | A2+E3=
                """),
    ]
}
