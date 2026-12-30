/// Easier pieces for the piano, with the notes as their composers wrote them, repeats written out. Like `hardPieces` they were read from
/// Mutopia’s public-domain editions, not typed in. What’s left out is in `omissions`.
extension IncludedSong {
    static let mediumPieces: [IncludedSong] = [
        IncludedSong("musette", "Musette in D", "Johann Sebastian Bach", .medium, fifths: 2, 2, 4, bpm: 88,
            right: """
                A5 G'' F#'' E'' D'' | A5 G'' F#'' E'' D'' | F#4'' G'' A' G' F#' | E4' A' F#' D' | A5 G'' F#'' E'' D'' |
                A5 G'' F#'' E'' D'' | F#4'' G'' A' G' F#' | E4' A' D | A5 G'' F#'' E'' D'' | A5 G'' F#'' E'' D'' |
                F#4'' G'' A' G' F#' | E4' A' F#' D' | A5 G'' F#'' E'' D'' | A5 G'' F#'' E'' D'' | F#4'' G'' A' G' F#' | E4' A' D |
                C#5'' D'' E' C#'' D'' E' | A5' E' E | A5' E' A' E' | D5'' C#'' B4'' A'' B' E' | E5' D#' E4' D5'~ | D5' C#' A' G#' |
                E5' D#' E4' D5'~ | D5' C#' A' G#' | E5'' D#'' C#'' D#'' E'' D#'' C#'' D#'' | E5' G#4' A' D5' | C#5'' D'' E' A4' D' |
                C#4'' D'' E' A3 | A5 G'' F#'' E'' D'' | A5 G'' F#'' E'' D'' | F#4'' G'' A' G' F#' | E4' A' F#' D' |
                A5 G'' F#'' E'' D'' | A5 G'' F#'' E'' D'' | F#4'' G'' A' G' F#' | E4' A' D
                """,
            left: """
                D2' D3' D2' D3' | D2' D3' D2' D3' | F#3'' G'' A' G' F#' | E3' A' F#' D' | D2' D3' D2' D3' | D2' D3' D2' D3' |
                F#3'' G'' A' G' F#' | E3' A' D | D2' D3' D2' D3' | D2' D3' D2' D3' | F#3'' G'' A' G' F#' | E3' A' F#' D' |
                D2' D3' D2' D3' | D2' D3' D2' D3' | F#3'' G'' A' G' F#' | E3' A' D | A2' A3' A2' A3' | A2' A3' A2' A3' |
                A2' A3' A2' A3' | A2' A3' E2' E3' | E2' E3' E2' E3' | E2' E3' E2' E3' | E2' E3' E2' E3' | E2' E3' E2' E3' |
                E2' E3' E2' E3' | E2' D3' C#' D' | E3 A2' D3' | C#3'' D'' E' A2 | D2' D3' D2' D3' | D2' D3' D2' D3' |
                F#3'' G'' A' G' F#' | E3' A' F#' D' | D2' D3' D2' D3' | D2' D3' D2' D3' | F#3'' G'' A' G' F#' | E3' A' D
                """),
        IncludedSong("french-song", "Old French Song", "Pyotr Ilyich Tchaikovsky", .medium, fifths: -2, 2, 4, bpm: 76,
            right: """
                D4' | G4' A' Bb' C5' | D5. D' | C5' D' Eb' C' | D5. D' | C5' D' Eb' C' | D5' Eb'' D'' C' Bb4' | A4.~ A'' G'' |
                G4. D' | G4' A' Bb' C5' | D5. D' | C5' D' Eb' C' | D5. D' | C5' D' Eb' C' | D5' Eb'' D'' C' Bb4' | A4.~ A'' G'' |
                G4- | G4 G' A' | Bb4. Bb' | C5 C | A4. A' | D5. D' | Eb5' F'' Eb'' D' C' | Bb4 A' G' | F#4+A. D' | G4' A' Bb' C5' |
                D5. D' | C5' D' Eb' C' | D5. D' | C5' D' Eb' C' | D5' Eb'' D'' C' Bb4' | A4.~ A'' G'' | Bb3+G4.
                """,
            rightLower: """
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s |
                s | s | Eb4 D | s
                """,
            left: """
                r | Bb3' C4' D' C' | Bb3- | Eb4 C | Bb3 G | Eb4 C | Bb3 G | C4- | Bb3 r | Bb3' C4' D' C' | Bb3- | Eb4 C | Bb3 G |
                Eb4 C | Bb3 G | C4- | Bb3- | C3' G' C4' Eb' | G2' G3' C4' Eb' | C3' G' C4' Eb' | D3' A' C4' F#' | G3+Bb' D4' G' r' |
                C4+Eb+G- | D4+G r | D4 D3 | Bb3' C4' D' C' | Bb3- | Eb4 C | Bb3 G | Eb4 C | Bb3 G | G3 F# | G2+D3.
                """,
            leftLower: """
                s | G3-~ | G3 G~ | G3-~ | G3 G~ | G3-~ | G3 G | F#3 D | G3 G2 | G3-~ | G3 G~ | G3-~ | G3 G~ | G3-~ | G3 G | F#3 D |
                G3- | s | s | s | s | s | s | s | s | G3-~ | G3 G~ | G3-~ | G3 G~ | G3-~ | G3 G | C3 D | s
                """),
        IncludedSong("minuet-g-minor", "Minuet in G Minor", "Christian Petzold", .medium, fifths: -2, 3, 4, bpm: 108,
            right: """
                Bb5 A G | A5 D D | G5 G4' A' Bb' C5' | D5-. | Eb5 F' Eb' D' C' | D5 Eb' D' C' Bb4' | C5 D' C' Bb4' C5' | A4-. |
                Bb5 A G | A5 D D | G5 G4' A' Bb' C5' | D5-. | F5 G' F' Eb' D' | Eb5 F' Eb' D' C' | D5 G C | Bb4-. |
                D5 Bb4' C5' D' E' | F5 G A | Bb5 G' A' Bb' G' | A5 G' A' F | F4' G' A' Bb' C5' D' | Eb5 D C | F5 Bb4 A | Bb4-. |
                G4 D5' C' D | G4 Eb5' D' Eb | G4' D5' F#4' C5' G4' Bb' | A4- r | D4' E' F#' G' A' Bb' | C5 Bb4 A |
                Bb4' C5'' D'' G4 F# | G4-.
                """,
            rightLower: """
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | D4+F-. | s | s | s | s | s | s | s | s | s | s | s | s |
                s | s | s | Bb3+D4-.
                """,
            left: """
                G3-. | F3-. | Eb3-. | D3 D4' C' Bb3' A' | G3+Bb- A | Bb3- G | A3 F# G | D3 D4' C' Bb3' A' | G3-. | F3-. | Eb3-. |
                D3 D4' C' B3' A' | B3+D4- G3 | C4 A3 F | Bb3 Eb F+A | Bb3 Bb2- | Bb3-. | A3 G F | G3 E C | F3- r | A3 G F | G3 F Eb |
                D3 Eb F | Bb2 D4 C | B3+D4-. | C4-. | Bb3 A G | D4 A3' G' F#' E' | D3- r | Eb3 D C | Bb2 C3 D | G3 G2-
                """,
            omissions: ["Trills and other ornaments are left out."]),
        IncludedSong("minuet-116", "Minuet in G (BWV Anh. 116)", "Anonymous", .medium, fifths: 1, 3, 4, bpm: 112,
            right: """
                G4' B' D5' G' A4' F#5' | G5 G4 G | G4' B' D5' G' A4' F#5' | G5 G4 G | E5 E E' G' | D5 D D' G' | C5 D' C' B4' C5' |
                A4-. | G4' B' D5' G' A4' F#5' | G5 G4 G | G4' B' D5' G' A4' F#5' | G5 G4 G | E5 D' C' B4' A' | D5 C' B4' A' G' |
                A4't B't C5't D4 F# | G4-. | G4' A' B' A' G' F#' | G4 E E | G5' F#' E' G' F#' E' | F#5 B4 B | G5' F#' E' G' F#' E' |
                F#5 B4 E5 | F#5't G't A't B4 D#5 | E5 D#' E' F# | G5 G' F#' E' D' | E5 E' D' C' B4' | C5 C' B4' A' G' | F#4 E' F#' D |
                A4 D D | B4 D D | C5 D' C' B4' C5' | A4-. | G4' B' D5' G' A4' F#5' | G5 G4 G | G4' B' D5' G' A4' F#5' | G5 G4 G |
                E5 D' C' B4' A' | D5 C' B4' A' G' | A4' B' D F# | G4-.
                """,
            left: """
                G3- D | G2' B' D3' G' D' B2' | G2- D3 | G2' B' D3' G' D' B2' | C3 G C | B2 G3 B2 | A2 F#3 G | D3' E' F#' D' E' F#' |
                G3- D | G2' B' D3' G' D' B2' | G2- D3 | G2' B' D3' G' D' B2' | C3 E G | B2 D3 G | C3 C D | G3 D G2 | E3 D# B2 |
                E3 B2 E | E3 G B | B2' D#3' F#' B' F#' D#' | E3 G B | B2 A3 G | A3 B B2 | E3-. | B2 D3 G | C3 D E | A2 B C3 |
                D3 A2 D | F#3' D' F#' D' F#' D' | G3' D' G' D' G' D' | F#3 D G | D3' E' F#' D' E' F#' | G3- D | G2' B' D3' G' D' B2' |
                G2- D3 | G2' B' D3' G' D' B2' | C3 E G | B2 D3 G | C3- D | G3 D G2
                """),
        IncludedSong("candeur", "La Candeur, Op. 100 No. 1", "Friedrich Burgmüller", .medium, bpm: 112,
            right: """
                G5' E' D' C' G' E' D' C' | C6' A5' G' F' C6' A5' G' F' | G5' E' D' C' B4' C5' E' F' | G5' E' D' C' B4' C5' D' E' |
                G5' F' E' D' G' F' E' D' | F5' E' D' C' F' E' D' C' | B4' A' C5' B4' D5' C' B4' A' | G4' B' C5' D' G4 r |
                G5' E' D' C' G' E' D' C' | C6' A5' G' F' C6' A5' G' F' | G5' E' D' C' B4' C5' E' F' | G5' E' D' C' B4' C5' D' E' |
                G5' F' E' D' G' F' E' D' | F5' E' D' C' F' E' D' C' | B4' A' C5' B4' D5' C' B4' A' | G4' B' C5' D' G4 r |
                F5' D' C' B4' F5' D' C' B4' | C5+E= | F5' D' C' B4' F5' D' C' B4' | C5+E= | G5- F#- | A5' G' C' D' F' E' G4' A' |
                C5' B4' G' A' C5' B4' E5' D' | C5-. r | F5' D' C' B4' F5' D' C' B4' | C5+E= | F5' D' C' B4' F5' D' C' B4' | C5+E= |
                G5- F#- | A5' G' C' D' F' E' G4' A' | C5' B4' G' A' C5' B4' E5' D' | C5' B4' C5' D' E' F' G' C' |
                F5' D' C' B4' F5' D' C' B4' | C5' B4' C5' D' E' F' G' C' | F5' D' C' B4' F5' D' C' B4' | C5 r r- | G4+C5+E- r- |
                E4+C5=
                """,
            rightLower: """
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | r' Eb5' D' C' r' Eb' D' C' | s | s |
                s | s | s | s | s | r' Eb5' D' C' r' Eb' D' C' | s | s | s | s | s | s | s | s | s
                """,
            left: """
                C3+E+G= | C3+F+A= | C3+E+G=~ | C3+E+G= | B2+F3+G= | C3+E+G= | D3+F#+C4= | G3+B-. r | C3+E+G= | C3+F+A= | C3+E+G=~ |
                C3+E+G= | B2+F3+G= | C3+E+G= | D3+F#+C4= | G3+B-. r | G3' B' C4' D' G3' B' C4' D' | G3' A' B' C4' D' C' E' C' |
                G3' B' C4' D' G3' B' C4' D' | G3' A' B' C4' D' C' E' C' | A3- A+C4- | G3+C4+E= | G3+F4- G3+F4- | C4' E' F' G' C r |
                G3' B' C4' D' G3' B' C4' D' | G3' A' B' C4' D' C' E' C' | G3' B' C4' D' G3' B' C4' D' | G3' A' B' C4' D' C' E' C' |
                A3- A+C4- | G3+C4+E= | G3+F4- G3+F4- | C4+E- r- | C4+F+Ab- C+F+Ab- | C4+E+G= | C4+F+Ab- C+F+Ab- |
                C4+E+G r C3' E' F' G' | C3- C' E' F' G'~ | C3+G=
                """,
            dynamics: "1p 2>2:2 5<7:3 9p 10>10:2.5 13<15:3 17p 20<21 21>22:3 25p 28<29 29>30:3 36:3p 37>38 38pp"),
        IncludedSong("arabesque", "Arabesque, Op. 100 No. 2", "Friedrich Burgmüller", .medium, 2, 4, bpm: 100,
            right: """
                r | r | A4'' B'' C5'' B4'' A' r' | A4'' B'' C5'' D'' E' r' | D5'' E'' F'' G'' A' r' | A5'' B'' C6'' D'' E' r' |
                r' E5' E' F' | D5' r' D~ | D5' G' D' E' | C5' r' E | A4'' B'' C5'' B4'' A' r' | A4'' B'' C5'' D'' E' r' |
                D5'' E'' F'' G'' A' r' | A5'' B'' C6'' D'' E' r' | r' E5' E' F' | D5' r' D~ | D5' G' D' E' | C5 C6' r' | E5. B4' |
                C5. A4' | E5. B4' | C5. A4' | A5. E' | F5. E' | D5' C' B4' A' | G#4 E5 | A4'' B'' C5'' B4'' A' r' |
                A4'' B'' C5'' D'' E' r' | D5'' E'' F'' G'' A' r' | A5'' B'' C6'' D'' E' r' | r' B4' B' C5' | A4 E5~ | E5' B4' B' C5' |
                A4- | E5. B4' | C5. A4' | E5. B4' | C5. A4' | A5. E' | F5. E' | D5' C' B4' A' | G#4 E5 | A4'' B'' C5'' B4'' A' r' |
                A4'' B'' C5'' D'' E' r' | D5'' E'' F'' G'' A' r' | A5'' B'' C6'' D'' E' r' | r' B4' B' C5' | A4 E5~ | E5' B4' B' C5' |
                A4'' B'' C5'' B4'' A' r' | D5'' E'' F'' G'' A' r' | A5'' B'' C6'' B5'' A' r' | D6'' E'' F'' G'' A' r' |
                E4'' D'' C'' B3'' A' r' | C5+A-
                """,
            left: """
                A3+C4+E A3+C4+E | A3+C4+E A3+C4+E | A3+C4+E A3+C4+E | A3+C4+E A3+C4+E | A3+D4+F A3+D4+F | A3+C4+E A3+C4+E |
                G3+C4+E G3+C4+E | G3+B+F4 G3+B+F4 | G3+B+F4 G3+B+F4 | C4+E' r' E | A3+C4+E A3+C4+E | A3+C4+E A3+C4+E |
                A3+D4+F A3+D4+F | A3+C4+E A3+C4+E | G3+C4+E G3+C4+E | G3+B+F4 G3+B+F4 | G3+B+F4 G3+B+F4 | C4+E. r' |
                G#3'' A'' B'' A'' G#' r' | A3'' B'' C4'' D'' E' r' | G#3'' A'' B'' A'' G#' r' | A3'' B'' C4'' D'' E' r' |
                C#4'' D'' E'' D'' C#' r' | D4'' E'' F'' G'' A' G' | F4' E' D' D#' | E4' D' C' B3' | A3+C4+E A3+C4+E |
                A3+C4+E A3+C4+E | A3+D4+F A3+D4+F | A3+C4+E A3+C4+E | A3+D4+E A3+D4+E | A3+C4+E A3+C4+E | A3+D4+E A3+D4+E |
                A3+C4+E A3+C4+E | G#3'' A'' B'' A'' G#' r' | A3'' B'' C4'' D'' E' r' | G#3'' A'' B'' A'' G#' r' |
                A3'' B'' C4'' D'' E' r' | C#4'' D'' E'' D'' C#' r' | D4'' E'' F'' G'' A' G' | F4' E' D' D#' | E4' D' C' B3' |
                A3+C4+E A3+C4+E | A3+C4+E A3+C4+E | A3+D4+F A3+D4+F | A3+C4+E A3+C4+E | A3+D4+E A3+D4+E | A3+C4+E A3+C4+E |
                A3+D4+E A3+D4+E | A3+C4+E A3+C4+E | A3+D4+F A3+D4+F | A3+C4+E A3+C4+E | A3+D4+F A3+D4+F | E3'' D'' C'' B2'' A' r' |
                A3+E4-
                """,
            dynamics: "1p 5<7 11p 13<15 19f 25>27 27p 29<31 31p 35f 41>43 43p 45<47 47p 51<54 54f"),
        IncludedSong("pastorale", "La Pastorale, Op. 100 No. 3", "Friedrich Burgmüller", .medium, fifths: 1, 6, 8, bpm: 132,
            right: """
                G4' B' C5' D' B4' E5' | D' G' E' D' B4' C5' | D. B4' D5' (F#5)E' | D. G' D' B4' | A. (A4,B4)C5' A4' B' | G. G'
                B' C5' | D. B4' D5' (F#5)E' | D. D' B4' G5' | F#. E' F#' E' | D. D6 r' | A5. C' E' D' | B4. D5' C#' D' | A. C'
                E' D' | B4. D5' E' D' | C#-. | D' Eb' Eb' Eb' D' C' | B4' C5' D' F#' E' C' | B4. A' D5' D' | D. B4' D5' (F#5)E'
                | D. G' D' B4' | A. (A4,B4)C5' A4' B' | G. G' B' C5' | D. B4' D5' E' | D. C' E' G' | G' D' B4' B A' | G. (B4)A'
                E' F#' | G. (B4)A' E' F#' | G' B' D5' G' B' D6' | G r' r r'
                """,
            left: """
                r | r | G3+B+D4' G3+B+D4' G3+B+D4' G3+B+D4. | G3+B+D4' G3+B+D4' G3+B+D4' G3+B+D4. | G3+C4+D' G3+C4+D' G3+C4+D'
                G3+C4+D. | G3+B+D4' G3+B+D4' G3+B+D4' G3+B+D4. | G3+B+D4' G3+B+D4' G3+B+D4' G3+B+D4. | G3+B+D4' G3+B+D4'
                G3+B+D4' G3+B+D4. | A3' A4' A' G' A' G' | F#' A' F#' D r' | r' D' D' D. | r' D' D' D. | r' D' D' D. | r' D' D'
                D. | r' Bb' Bb' Bb' A' G' | F#-. | G. C+E. | r' G' G' F# r' | G3+B+D4' G3+B+D4' G3+B+D4' G3+B+D4. | G3+B+D4'
                G3+B+D4' G3+B+D4' G3+B+D4. | G3+C4+D' G3+C4+D' G3+C4+D' G3+C4+D. | G3+B+D4' G3+B+D4' G3+B+D4' G3+B+D4. |
                F3+G+B+D4' F3+G+B+D4' F3+G+B+D4' F3+G+B+D4. | E3+G+C4' E3+G+C4' E3+G+C4' E3+G+C4. | D3+G+B. D' D4' C' | G3+B'
                G+B+D4' G3+B+D4' G3+C4+D. | G3+B+D4' G3+B+D4' G3+B+D4' G3+C4+D. | G3+B+D4 r' G3+B+D4 r' | G2 r' r r'
                """,
            leftLower: """
                s | s | s | s | s | s | s | s | s | s | F#3+C4-. | G3+B-. | F#+C4-. | G3+B-. | s | s | s | D4.~ D s' | s | s | s
                | s | s | s | s | s | s | s | s
                """,
            dynamics: "1p 3p 9<9:4 11mf 15:2>15:6 16:2>16:6 17>17:3 17:4>17:6 19p 23<23:2 24:4>24:6 25>25:3 26p 29pp",
            omissions: ["Repeated parts are written once."]),
    ]
}
