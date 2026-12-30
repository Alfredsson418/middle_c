/// More pieces with the notes as their composers wrote them, turned from Mutopia’s public-domain editions into text by a script, not typed in.
/// What’s left out is in `omissions`.
extension IncludedSong {
    static let furtherPieces: [IncludedSong] = [
        IncludedSong("prelude-a-major", "Prelude in A, Op. 28 No. 7", "Frédéric Chopin", .hard, fifths: 3, 3, 4, bpm: 80,
            right: """
                E4 | C#5'. D'' D4+G#+B D+G#+B | D+G#+B- D5+F# | B#4+D#5'. C#+E'' C#+A C#+A | C#+A- E4+C#5 | s F#4+D5 F#4+D5 |
                F#4+D5- D4+G# | D+G#'. C#+A'' C#+C#5 C#4+C#5 | C#4+C#5- s | C#'. D'' s- | s- D+F# | s A+C#6 A5+C#6 | A#4+C#5-
                A#4+C#5 | A#4+C#5'. B4+D5'' B4+F#5 A4+F#5 | G#4+F#5- D4+G# | D+B'. C#+A'' C#5+A C#+A | C#+A-
                """,
            rightLower: """
                s | s | s | s | s | C#4+A#'. D+B''~ D-~ | D- s | s | s- E~ | E+G# D+G#+B D+G#+B | D+G#+B- s | B#+D#5'. C#+E''~
                C#+E- | E+A#+C#6- s | s | s | s (A4)A4-~ | A-
                """,
            left: """
                r | E2 E3+E4 E3+E4 | E3+E4- r | A2 A3+E4 A3+E4 | A3+E4- r | E2 E3+B E+B | E+B- r | A1 E3+A+E4 E3+A+E4 | E3+A+E4-
                r | E2 E3+E4 E3+E4 | E3+E4- r | A2 A3+E4+A A3+E4+A | F#3+C#4+E+F#- r | B1 F#3+D4 F#3+B+D4 | E3+B+D4- r | A1
                E3+A+E4 A3+E4 | A3+E4-
                """,
            dynamics: "0p 11<12"),
        IncludedSong("prelude-c-minor", "Prelude in C Minor, Op. 28 No. 20", "Frédéric Chopin", .hard, fifths: -3, bpm: 40,
            right: """
                G3+C4+Eb+G Ab3+C4+Eb+Ab Eb+G'. D+F'' Eb3+G+C4+Eb | Eb3+Ab+C4+Eb F3+Ab+Db4+F C+Eb'. Bb3+Db4'' C3+Eb+Ab+C4 |
                D3+F+B+D4 E3+G+Bb+C4+E G'. F'' G3+C4+Eb | F#3+C4+D G3+B+D4+G B'. A'' B3+D4+G | Eb+G+Eb5 Eb4+Ab+Eb5 D4+D5 D4+G+D5
                | C4+G+C5 C4+D+F#+D5 D4+G+B'. C+A'' B3+D4+G | C+G+C5 Ab3+C4+Ab G3+D4 G3+C4+Eb | Eb3+Ab+C4+Eb F3+Ab+Db4+F Eb'.
                D'' Eb3+G+C4 | Eb+G+Eb5 Eb4+Ab+Eb5 D4+D5 D4+G+D5 | C4+G+C5 C4+D+F#+D5 D4+G+B'. C+A'' B3+D4+G | C+G+C5 Ab3+C4+Ab
                G3+D4 G3+C4+Eb | Eb3+Ab+C4+Eb F3+Ab+Db4+F Eb'. D'' Eb3+G+C4 | C+Eb+G+C5=
                """,
            rightLower: """
                s- G3+B s | s- Db+Eb+G s | s- Ab+C4 s | s- C+D+F# s | s- Ab'. F#'' s | s | s- G'. F'' s | s- F3+G+B s | s- Ab4'.
                F#'' s | s | s- G'. F'' s | s- F3+G+B s | s
                """,
            left: """
                C2+C3 F1+F2 G1+G2 C+G+C3 | Ab1+Ab2 Db1+Db2 Eb1+Eb2 Ab1+Ab2 | G1+G2 C1+C2 F1+F2 C+C3 | D2+A+D3 G1+G2 D1+D2 G1+G2
                | C+C3 C+C4 B2+B3 Bb2+Bb3 | A2+A3 Ab2+Ab3 G2+G3 F2+F3 | Eb2+Eb3 F2+F3 B1+B2 C+C3 | Ab1+Ab2 Db1+Db2 G1+G2 C1+C2 |
                C+C3 C+C4 B2+B3 Bb2+Bb3 | A2+A3 Ab2+Ab3 G2+G3 F2+F3 | Eb2+Eb3 F2+F3 B1+B2 C+C3 | Ab1+Ab2 Db1+Db2 G1+G2 C1+C2 |
                C3+G=
                """,
            dynamics: "1ff 3<4:3 5p 9pp 11:3<12:4"),
        IncludedSong("prelude-b-minor", "Prelude in B Minor, Op. 28 No. 6", "Frédéric Chopin", .hard, fifths: 2, 3, 4, bpm: 60,
            right: """
                B4' B' B' B' B' B' | B' B' B' B' B' B' | B' B' D5' D' D' D' | D' D' D' D' D' D' | D' D' D' D' D' D' | D' D' C#'
                C#' A#4+C#5' B4+D5' | E. F#' E'' D'' (D5)C#'' B4'' | C#+G+A#' D+G#+B' D+B+D5' C#4+A#+C#5' B4 | B' B' B' B' B'
                B' | B' B' B' B' B' B' | B' B' B' B' B' B' | C5' C' C' C' C' C' | C' C' C' C' C' C' | C' C' C' C' B4' B' | A#'
                A#' A#' A#' B' B' | B' B' A#' A#' B' B' | B' B' B' B' A#' A#' | A#' A#' B' B' B' B' | B' B' A#' A#' B' B' | B'
                B' A#' A#' B' B' | B' B' B' B' A#' A#' | B' B' B' B' A' A' | F#' F#' F#' F#' F#' F#' | F#' F#' F#' F#' F#' F#' |
                F#' F#' B F#' F#' | F#' F#' B B
                """,
            rightLower: """
                D4+F# F# F# | D+F# D+F# D+F# | D+F# B B | F#+B F#+B F#+B | G+B B B | G#+B G#+B G | G+A#' G+B' G+A#' F#+C#5'
                F#4+B' F#' | s | D+F# F# F# | D+F# D+F# D+F# | D+G G G | G E+G E+G | E+G G E+G | G G G | C#+G C#+F# D+F# | C#+G
                C#+G D+G | D+G C#+F# C#+E | C#+E B3+D4 D+G | C#+G C#+G D+F# | C#+G C#+G D+G | D+G C#+F# C#+F# | D+F# D+F# D+F# |
                D s- | D D D | D s D | D s-
                """,
            left: """
                B2'' D3'' F#'' B'' D4 C#'. D'' | B3. F#' D' C#' | B2'' F#3'' B'' D4'' F# E'. F#'' | D. B3' F#' D' | G2'' D3''
                B'' D4'' G F# | F# E# E' D' | C#' (E4)D' C#' A#3' B' D' | E' E#' F# D' C#' | B2'' D3'' F#'' B'' D4 C#'. D'' |
                B3. F#' D' B2' | G'' D3'' G'' B'' D4 E' F' | E. C' G3' C' | C2'' G'' E3'' G'' E4 C2'' G'' E3'' G'' | E4- r | E3.
                F#' E'' D'' C#'' B2'' | E3. F#' E'' D'' C#'' B2'' | A'' G'' D'' E'' F#- | G- G3 | E. F#' E'' D'' C#'' B2'' | E3.
                F#' E'' D'' C#'' B2'' | A'' G'' D'' E'' F#- | B1-.~ | B'' B2'' F#3'' B'' D4 C#'. D'' | B3. F#' D' C#' | B2-.~ |
                B r r
                """,
            dynamics: "1p 1<1:2 2>2:3.5 3<3:2 4>4:3.5 5<5:2 6>6:2 8<8:1.5 8:2>8:2.5 9<9:2 10>10:3.5 11<11:3.5 12>12:3.5 13<13:2 13:3<14 15p 22pp 23<23:2 24>24:3.5 25:3ppp"),
        IncludedSong("plainte", "Douce Plainte, Op. 100 No. 16", "Friedrich Burgmüller", .hard, fifths: -2, bpm: 112,
            right: """
                D5-~ D' C' Bb4' A' | G-~ G' D5' G' F' | Eb-~ Eb' Eb' D' C' | D-~ D' r' r | A4'' C5'' A4'' C5'' D'' C'' D'' C''
                A4' r' r | G'' Bb'' G'' Bb'' D5'' Bb4'' D5'' Bb4'' G' r' r | r G5' E' C#' A4' G' E' | D' D5' F#4' D5' A4' D5'
                C#' D' | C+Eb' C+D' C+Eb' C+D' C+Eb' C+D' C+Eb' C+D' | D' G' F' Eb' D' D' Eb' E' | Eb+G' Eb+F' Eb+G' Eb+F' Eb+G'
                Eb+F' Eb+G' Eb+F' | F' Bb' A' G' F' Bb' C6' D' | D. A5' Bb. G' | F#. A' G. D' | F' Eb' D' C' Bb4' G' D5' F#4' |
                G'' Bb'' D5'' Bb4'' G'' r'' r' r- | r | r
                """,
            left: """
                G3'' Bb'' G'' Bb'' D4'' Bb3'' D4'' Bb3'' G' r' r | G'' Bb'' G'' Bb'' D4'' Bb3'' D4'' Bb3'' G' r' r | C4'' Eb''
                C'' Eb'' G'' Eb'' G'' Eb'' C' r' r | G3'' Bb'' G'' Bb'' D4'' Bb3'' D4'' Bb3'' G' D4' Eb' D' | F#3-~ F#' D4' Eb'
                D' | G3-~ G' Bb' D4' G' | Bb' A' r r- | D3 C4 Bb3 A | D r r- | F#4+A' F#+A' F#+A' F#+A' F#+A' F#+A' F#+A' F#+A'
                | G+Bb-~ G+Bb' r' r | A+C5' A4+C5' A4+C5' A4+C5' A4+C5' A4+C5' A4+C5' A4+C5' | Bb4+D5-~ Bb4+D5' r' r | F#3'' A''
                F#'' A'' F#' r' G'' Bb'' G'' Bb'' G' r' | A'' C4'' A3'' C4'' A3' r' Bb'' D4'' Bb3'' D4'' B3'' D4'' B3'' D4'' | C
                D' Eb' D' r' D3+C4 | G3+Bb r'' C#4'' D'' Bb3'' G' r' r | G+Bb r'' C#4'' D'' Bb3'' G' r' r
                """,
            dynamics: "1p 7:2>7:4.5 9p 10>10:3 12>12:3 12:3.5<12:4.5 13f 14:3<14:4.5 15>15:2.5 15:3p",
            omissions: ["Repeated parts are written once."]),
        IncludedSong("adieu", "L’Adieu, Op. 100 No. 12", "Friedrich Burgmüller", .hard, bpm: 100,
            right: """
                E5' F' E' | E D r' D' (F5)E' D' | D C r' E' D#' E' | D6. C' B5' A' G#' F' | E' D' C' B4' A#' B' E5' D' | C't
                A4't C5't D't E't D't C't D't C't B4't C5't D't | E't C't A4't D5't E't D't C't D't C't B4't C5't D't | E't C't
                A4't F5't D't A4't E5't C't A4't D#5't C't A4't | E5't A4't B't C5't B4't A't E5't B4't C5't D't C't B4't | C5't
                A4't C5't D't E't D't C't D't C't B4't C5't D't | E't D't A4't D5't E't D't C't D't C't B4't C5't D't | E't C't
                A4't G5't E't A4't F5't D't A4't A5't F#'t C't | A't E't C't E't D#'t E't A't G#'t A't C6't B5't C6't | E' r' E4
                C5 B4 | A' r' F5't E't D't D't C't B4't B't A't G#'t | A' r' F5't E't D't D't C't B4't B't A't G#'t | A't C5't
                B4't A't C5't E't A r | G E C6 A5 | G E6 C G5 | G F F E | D G F D | G E C6 A5 | G G6 E C | B5 Ab F D | C E E D |
                C't A4't C5't D't E't D't C't D't C't B4't C5't D't | E't C't A4't D5't E't D't C't D't C't B4't C5't D't | E't
                C't A4't F5't D't A4't E5't C't A4't D#5't C't A4't | E5't A4't B't C5't B4't A't E5't B4't C5't D't C't B4't |
                C5't A4't C5't D't E't D't C't D't C't B4't C5't D't | E't C't A4't D5't E't D't C't D't C't B4't C5't D't | E't
                C't A4't G5't E't A4't F5't D't A4't A5't F#'t C't | A't E't C't E't D#'t E't A't G#'t A't C6't B5't C6't | E'
                r' E4 C5 B4 | A' r' F5't E't D't D't C't B4't B't A't G#'t | A' r' F5't E't D't D't C't B4't B't A't G#'t | A't
                C5't B4't A't C5't E't A r | A't C6't B5't A't C6't E't A r | A4't C5't B4't A't C5't E't A r | A't C6't B5't
                A't C6't E't A r | A4 r C5+A r | C4+A- r'
                """,
            left: """
                r. | r' F4+A' F+A' F+A' F+A' r' r | r' E+A' E+A' E+A' E+A' r' r | E3+G#+B+D4-. r | r | A3 F4 E D | C F E D | C D
                E F | E r E3+G#+D4- | A3+C4' r' F E D | C F E D | C C# D D# | E- r- | E3't A't C4't E3't A't C4't E3't G#'t D4't
                E3't G#'t D4't | A3+C4' r' A3+D4+F- A3+D4+F | A3+C4+E' r' A3+D4+F- A3+D4+F | A3+C4+E r A2 r | C4't E't G't C't
                E't G't C't F't A't C't F't A't | C't E't G't C't E't G't C't E't G't C't E't G't | B3't D4't G't B3't D4't G't
                C't E't G't C't E't G't | G3't B't D4't G3't B't D4't G3't B't D4't G3't B't D4't | C't E't G't C't E't G't C't
                F't A't C't F't A't | C't E't G't C't E't G't C't E't G't C't E't G't | C't F't Ab't C't F't Ab't C't F't Ab't
                C't F't Ab't | C't E't G't C't E't G't B3't E4't G#'t B3't E4't G#'t | A3 F4 E D | C F E D | C D E F | E r
                E3+G#+D4- | A3+C4' r' F E D | C F E D | C C# D D# | E- r- | E3't A't C4't E3't A't C4't E3't G#'t D4't E3't G#'t
                D4't | A3+C4' r' A3+D4+F- A3+D4+F | A3+C4+E' r' A3+D4+F- A3+D4+F | A3+C4+E r r D+F | C+E-. B3+D4 | A3+C4-. D+F |
                C+E-. B3+D4 | A3+C4 r A3+E4 r | A2+E3- r'
                """,
            dynamics: "0p 2:3.5<3 3>3:2.5 5p 13f 13:2<13:3 13:3>13:4 17p 18<18:2 18:2>19 19>19:3 19:3>19:4 22<22:2 22:2>23:2 23:2>23:3 25p 33f 33:2<33:3 33:3>33:4 37p 40:3f"),
        IncludedSong("inquietude", "Inquiétude, Op. 100 No. 18", "Friedrich Burgmüller", .hard, fifths: 1, 2, 4, bpm: 104,
            right: """
                r'' G5'' F#'' E'' r'' E'' D'' C'' | r'' B4'' A#'' B'' r'' B'' C5'' B4'' | r'' G5'' F#'' E'' r'' E'' D'' C'' |
                r'' B4'' A#'' B'' r'' B'' C5'' B4'' | r'' B'' G5'' F#'' r'' B4'' G5'' F#'' | r'' B4'' F#5'' E'' r'' B4'' F#5''
                E'' | r'' D'' E'' D'' r'' C#'' D'' C#'' | r'' B4'' A#'' B'' B5' r' | r'' B'' A'' G'' r'' G'' F#'' E'' | r'' D''
                C#'' D'' r'' D'' E'' D'' | r'' B'' A'' G'' r'' G'' F#'' E'' | r'' D'' C#'' D'' r'' D'' E'' D'' | r'' C'' B'' A''
                r'' C'' B'' A'' | r'' B4'' A5'' G'' r'' B4'' A5'' G'' | r'' B4'' G5'' F#'' r'' B4'' G5'' F#'' | r'' B4'' F#5''
                E'' r'' B4'' F#5'' E'' | r'' G'' F#'' E'' r'' E'' D'' C'' | r'' B4'' A#'' B'' r'' B'' C5'' B4'' | r'' G5'' F#''
                E'' r'' E'' D'' C'' | r'' B4'' A#'' B'' r'' B'' C5'' B4'' | r'' B'' G5'' F#'' r'' B4'' G5'' F#'' | r'' B4''
                F#5'' E'' r'' B4'' F#5'' E'' | r'' B4'' C5'' B4'' r'' F#'' G'' F#'' | r'' E'' F#'' E'' r'' C'' D'' C'' | r''
                A3'' B'' A'' r'' B'' C4'' B3'' | r'' E4'' F#'' E'' r'' C'' D'' C'' | r'' A3'' B'' A'' r'' B'' C4'' B3'' | E4 r''
                B'' C5'' B4'' | E5' r' r'' B'' C6'' B5'' | E6' r' r | r
                """,
            left: """
                E3+G+B' r' E+A+C4' r' | E3+G+B' r' E+G+B' r' | E+G+B' r' E+A+C4' r' | E3+G+B' r' E+G+B' r' | D#+A+B' r' D#+A+B'
                r' | E+G+B' r' E+G+B' r' | F#+B' r' F#+A#+E4 | B3+D4' r' B2' r' | G3+B+D4' r' G3+A#+C#4' r' | G3+B+D4' r'
                G3+B+D4' r' | G3+B+D4' r' G3+A#+C#4' r' | G3+B+D4' r' G3+B+D4' r' | F#3+C4+D' r' F#3+C4+D' r' | G3+B+D4' r'
                G3+B+D4' r' | B3+D#4+A' r' B3+D#4+A' r' | E+G' r' E+G' r' | E3+G+B' r' E+A+C4' r' | E3+G+B' r' E+G+B' r' |
                E+G+B' r' E+A+C4' r' | E3+G+B' r' E+G+B' r' | D#+A+B' r' D#+A+B' r' | E+G+B' r' E+G+B' r' | B2+D#3+A' r'
                B2+D#3+A' r' | E+G' r' E2' r' | E3+G' r' C | A2 B | E3 C | A2 B | E3 r | E+G+B' r' r | E2' r' r
                """,
            dynamics: "1p 9mf 17p 25:2f 29:2.25p",
            omissions: ["Repeated parts are written once."]),
        IncludedSong("sonata-g", "Sonata in G, Op. 49 No. 2, First Movement", "Ludwig van Beethoven", .hard, fifths: 1, 2, 2, bpm: 72,
            right: """
                B3+D4+G- D't G't B't D5't C't A4't | G G F# G | A. A' B. B' | D5 C:tr (B4,C5)B4 r | B+D5+G- D't G't B't D6't C't
                A5't | G G F# G | A. A' B. B' | D6 C:tr (B5,C6)B5' C6' C#' D' | D#' E' r' E' D' C' B5' A' | C#6' D' r' D' C' B5'
                A' G' | F#' E' D' C' B4' A' G' F#' | G. A' B' C5' C#' D' | D#' E' r' E' D' C' B4' A' | D#5' E' r' E' E' C#' A4'
                G' | F# A5't F#'t D't C A't F#'t C't | B4 G5't D't B4't G D5't B4't G't | F# A5't F#'t D't C A't F#'t C't | B4
                G5't D't B4't G D5't B4't G't | D D5't B4't G't D D5't B4't G't | D r r' A' A' A' | D5 C# D E | G' F#' E r' A4'
                A' A' | E5 D C#+E D+F# | E+A' G' D+F# r' A' G' F#' | F#' E' E' E' D' A' G' F#' | F#' E' E' E' D' A' G' F#' | F#'
                E' r' E' E' D' r' D' | D' C#' B4' A' G#' A' B' C#5' | D C# D E | D+G' F#' C#+E r' A4' A' A' | E5 D C#+E D+F# |
                E+A' G' D+F# r' A' G' F#' | F#' E' E' E' D' A' G' F#' | F#' E' E' E' D' A' G' F#' | F#' E' G' E' E' D' D' C#' |
                {D5}A't G't F#'t E't D't C#'t B4't A't G't F#'t E't D't | C# C# C# C# | D't E't F#'t G't A't B't C#5't D't E't
                F#'t G't A't | G G G G | {F#5}A't G't F#'t E't D't C#'t B4't A't G't F#'t E't D't | C C C C | B3't E4't G't B't
                G't E't D {F#4}E | D't E't F#'t G't A't B't C#5't D't E't F#'t G't A't | G+B= | F#+A E+G D+F# C#+E | A't G't
                F#'t E't D't C#'t B4't A't G't F#'t E't D't | G+B= | F#+A E+G D+F# C#+E | D A5't F#'t D't C# G't E't C#'t | D
                A4't F#'t D't C# G't E't C#'t | D G't E't C#'t D G't E't C#'t | D F#3+A+D4 F#3+A+D4 r | F+A+D5-~ D't F't E't D't
                C't B4't | A G# A B | C5 D E D | (C5,E5)A-~ A't C6't B5't A't G't F#'t | E D# E F# | G. F#'' G'' A' G' F#' E' |
                D# r' G+B' F#+A r' D#+F#' | E+G r' E+G' D#+F# E+G | D#+F# r' G+B' F#+A r' D#+F#' | E+G r' E+G' D#+F# E+G | D#+F#
                r r- | E+G r r- | C6' B5' C6' B5' C6' B5' A' G' | F#' E' D' C' B4' A' G' F#' | B3+D4+G- D't G't B't D5't C't
                A4't | G G F# G | A. A' B. B' | D5 C:tr (B4,C5)B4 r | B+D5+G- D't G't B't D6't C't A5't | G G F# G | A r' A' B
                r' B' | C6' G5' A' F' E' G' F' D' | {C5}G't F't E't D't C't B4't A't G't F't E't D't C't | B3 B B B | C4't D't
                E't F't G't A't B't C5't D't E't F't G't | F F F F | E't D't C't B4't A't G't F't E't D't C't B3't A't | G# G#
                G# G# | A A4- G | F# A5't F#'t D't C A't F#'t C't | B4 G5't D't B4't G D5't B4't G't | F# A5't F#'t D't C A't
                F#'t C't | B4 G5't D't B4't G D5't B4't G't | D D5't B4't G't D D5't B4't G't | D r r' D' D' D' | G F# G A | C5'
                B4' A r' D' D' D' | A G F#+A G+B | A+D5' C' G4+B r' D5' C' B4' | B' A' A' A' G' D5' C' B4' | B' A' A' A' G' D5'
                C' B4' | B' A' r' A' A' G' r' G' | F#' G' A' B' C5' D' E' F#' | G F# G A | C6' B5' A r' D' D' D' | A G F#+A G+B
                | A+D6' C' G5+B r' D6' C' B5' | B' A' A' A' G' D6' C' B5' | B' A' A' A' G' D6' C' B5' | B' A' C6' A5' A' G' G'
                F#' | {G5}D6't C't B5't A't G't F#'t E't D't C't B4't A't G't | F# F# F# F# | G't A't B't C5't D't E't F#'t G't
                A't B't C6't D't | C C C C | {B5}D't C't B5't A't G't F#'t E't D't C't B4't A't G't | F F F F | E't A't C5't E't
                C't A4't G A:tr | G't A't B't C5't D't E't F#'t G't A't B't C6't D't | C+E= | B5+D6 A5+C6 G5+B F#+A | D6't C't
                B5't A't G't F#'t E't D't C't B4't A't G't | C5+E= | B4+D5 A4+C5 G4+B F#+A | G D6't B5't G't F# C6't A5't F#'t |
                G D't B4't G't F# C5't A4't F#'t | G D6't B5't G't F# C6't A5't F#'t | G D't B4't G't F# C5't A4't F#'t | G C5't
                A4't F#'t G C5't A4't F#'t | G r A+C5+D+F# r | B4+D5+G r r-
                """,
            left: """
                G2+G3- r- | r B A G | F# D G F | E F# G' G' B' D4' | G3+G4- r- | r B' D5' A4' D5' G4' D5' | F#4' D5' D4' D5' G4'
                D5' F4' D5' | E4' G' F#' A' G r | r C+E+A r- | r B3+D4+G r- | C r D r | G3 r r- | r C+E+A r- | r C#+E+A r- | D't
                F#'t A't D't F#'t A't D't F#'t A't D't F#'t A't | D't G't B't D't G't B't D't G't B't D't G't B't | D't F#'t A't
                D't F#'t A't D't F#'t A't D't F#'t A't | D't G't B't D't G't B't D't G't B't D't G't B't | D't F#'t A't D't G't
                B't D't F#'t A't D't G't B't | D+F# r r- | F#4' A' G' A' F#' A' C#' A' | D' A' C#' A' A3 r | G4' A' F#' A' E' A'
                D' A' | C#' A' D' A' D r | G+B- F#+A r | G+B- F#+A r | r G r G# | A A3 r- | F#4' A' G' A' F#' A' C#' A' | D' A'
                A3' A4' A3 r | G4' A' F#' A' E' A' D' A' | C#' A' D' A' D r | G+B- F#+A r | G+B- F#+A r | r G3 A A2 | D3 r r- |
                E't G't A't E't G't A't E't G't A't E't G't A't | D+F# r r- | C#'t E't A't C#'t E't A't C#'t E't A't C#'t E't
                A't | D r r- | D't F#'t A't D't F#'t A't D't F#'t A't D't F#'t A't | r G F# G | F# r r- | r't G't A't B't C#4't
                D't E't F#'t G't A't B't C#5't | D G4 A A3 | r | r't G2't A't B't C#3't D't E't F#'t G't A't B't C#4't | D G3 A
                A2 | D3't F#'t A't D't F#'t A't D't G't A't D't G't A't | D't F#'t A't D't F#'t A't D't G't A't D't G't A't |
                D't F#'t A't D't G't A't D't F#'t A't D't G't A't | D+F# D2+D3 D2+D3 r | D+D4- r- | r' E' D' E' C' E' G#3' E4' |
                A3' E4' B3' E4' C' E' B3' E4' | A3't C4't E't A't E't C't A3 r | r' B4' A' B' G' B' D#' B' | E' B' E' B' C' A#'
                C' A#' | B3' B4' B' B' B' B' B' B' | B' B' B' B' B' B' B' B' | B3' B4' B' B' B' B' B' B' | B' B' B' B' B' B' B'
                B' | B' A#' B' A#' B' A' G' F#' | E' D#' E' D#' E' D' C' B3' | A' G#' A' G#' A' G' F#' E' | r- C4- | G2+G3- r- |
                r B A G | F# D G F | E F# G' G' B' D4' | G3+G4- r- | r' D5' B4' D5' A4' D5' G4' D5' | F#4' D5' D4' D5' G4' D5'
                F4' D5' | E4 F G G3 | C4 r r- | D3't F't G't D't F't G't D't F't G't D't F't G't | C r r- | B2't D3't G't B2't
                D3't G't B2't D3't G't B2't D3't G't | C r r- | B2't D3't E't B2't D3't E't B2't D3't E't B2't D3't E't | C't
                E't A't C't E't A't C#'t E't A't C#'t E't A't | D't F#'t A't D't F#'t A't D't F#'t A't D't F#'t A't | D't G't
                B't D't G't B't D't G't B't D't G't B't | D't F#'t A't D't F#'t A't D't F#'t A't D't F#'t A't | D't G't B't D't
                G't B't D't G't B't D't G't B't | D't F#'t A't D't G't B't D't F#'t A't D't G't B't | D r r- | B' D4' C' D' B3'
                D4' F#3' D4' | G3' D4' F#3' D4' D3 r | C4' D' B3' D4' A3' D4' G3' D4' | F#3' D4' G3' D4' G3 r | C4+E- B3+D4 r |
                C+E- B3+D4 r | r C+E r C#+E | D r r- | B' D5' C' D' B4' D5' F#4' D5' | G4' D5' F#4' D5' D4 r | C5' D' B4' D5'
                A4' D5' G4' D5' | F#4' D5' G4' D5' G4' r' r | E5 F# D r | E F# D r | r C D D4 | G r r- | A3't C4't D't A3't C4't
                D't A3't C4't D't A3't C4't D't | G3+B r r- | F#'t A't D4't F#3't A't D4't F#3't A't D4't F#3't A't D4't | G3+B
                r r- | B2't D3't G't B2't D3't G't B2't D3't G#'t B2't D3't G#'t | C't E't A't C't E't A't D't G't B't D't F#'t
                C4't | G3 r r- | r't C4't D't E't F#'t G't A't B't C5't D't E't F#'t | G C D D4 | r | r't C3't D't E't F#'t G't
                A't B't C4't D't E't F#'t | G C D D3 | G2't B't D3't G2't B't D3't G2't C3't D't G2't C3't D't | G2't B't D3't
                G2't B't D3't G2't C3't D't G2't C3't D't | G2't B't D3't G2't B't D3't G2't C3't D't G2't C3't D't | G2't B't
                D3't G2't B't D3't G2't C3't D't G2't C3't D't | G2't B't D3't G2't C3't D't G2't B't D3't G2't C3't D't | G2 r
                D+D3 r | G1+G2 r r-
                """,
            leftLower: """
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s |
                s | s | s | s | s | s | s | s | s | s | s | s | s | G2- A A | D3 s-. | s | s | s | s | s | s | s | s | s | s | s
                | s | s | s | s | s | s | s | s | s | s | s | D= | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s
                | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | C5- B4 s | C5- B4 s | s | s | s | s | s |
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s
                """,
            dynamics: "6:1.5p 15f 53f 114:1.17f",
            omissions: ["Repeated parts are written once."]),
        IncludedSong("sonata-g-minuet", "Sonata in G, Op. 49 No. 2, Second Movement", "Ludwig van Beethoven", .hard, fifths: 1, 3, 4, bpm: 104,
            right: """
                G4'. F#'' | F#- F#'. G'' | G- G'. B'' | D5~ D' E' D' C' | B4 G' r' G'. F#'' | F#- F#'. G'' | G- G'. B'' | D5.
                C#' C' A4' | G r B'. B'' | B C5' r' C'. C'' | C B4' r' B'. B'' | B' A' G#' A' D#5' E' | G4 F#' r' G5'. F#'' |
                F#- F#'. G'' | G- G'. B'' | D6~ D' E' D' C' | B5 G' r' G'. F#'' | F#- F#'. G'' | G- G'. B'' | D6 D'' C#'' D''
                C#'' D'' C'' B5'' A'' | G r B4+D5 | E+G r D+F# | C+E r B4+D5 | C+D C+D C+D | B4+D5 r r | r'' D'' E'' F#'' G''
                A'' B'' C#6'' D' D' | r'' D5'' E'' F#'' G'' A'' B'' C#6'' D' D' | B5' A' G' F#' E' D' | {C#5}A. B'' A'' G' A''
                G'' | F#' G'' F#'' E' F#'' E'' D' E'' D'' | C# r' C#' D'' C#'' B4'' C#5'' | D r' D' E'' D'' C#'' D'' | A. B''
                A'' G' A'' G'' | F#' G'' F#'' E' F#'' E'' D' E'' D'' | C# r' C#' E'' D'' C#'' D'' | E'. G'' D C# | D' E'' F#''
                G'' A'' B'' C#6'' D' D' | D' A5' A' F#' F#' D' | D- E'. C#'' | D' E'' F#'' G'' A'' B'' C#6'' D' D' | D't A5't
                A't A't F#'t F#'t F#'t D't D't | D- E'. C#'' | D'. D'' C#'. D'' C'. D'' | B4'. D5'' B4'. D5'' C#'. E'' | D'. D''
                C#'. D'' C'. D'' | B4'. D5'' B4'. D5'' C#'. E'' | D'. D'' C#'. D'' C'. D'' | B4'. D5'' A4'. D5'' G4'. F#'' | F#-
                F#'. G'' | G- G'. B'' | D5~ D' E' D' C' | B4 G' r' G'. F#'' | F#- F#'. G'' | G- G'. B'' | D5. C#' C' A4' | G r
                B'. B'' | B C5' r' C'. C'' | C B4' r' B'. B'' | B' A' G#' A' D#5' E' | G4 F#' r' G5'. F#'' | F#- F#'. G'' | G-
                G'. B'' | D6~ D' E' D' C' | B5 G' r' G'. F#'' | F#- F#'. G'' | G- G'. B'' | D6 D'' C#'' D'' C#'' D'' C'' B5''
                A'' | G r C'. E'' | E+G. G4+E5' A4+F5' F4+D5' | E4+C5 E4+C5' G4' C5' E' | E+G. G4+E5' A4+F5' F4+D5' | E4+C5 r'
                C' B4' C5' | D' B4' G' D5' C' D' | E' C' G4' E5' D' E' | F' G' A' E' F' D' | C B4' G' C5' E' | E+G. G4+E5'
                A4+F5' F4+D5' | E4+C5 E4+C5' G4' C5' E' | E+G. G4+E5' A4+F5' F4+D5' | E4+C5 r' C' B4' C5' | D' B4' G' D5' C' D'
                | E' C' G4' E5' D' E' | F#' C' A4' F#5' E' F#' | G' D' B4' G5' A' B' | C6' B5' A' G' F#' E' | D' C' B4' A' G'
                F#' | E' D' r r | r r G'. F#'' | F#- F#'. G'' | G- G'. B'' | D5~ D' E' D' C' | B4 G' r' G'. F#'' | F#- F#'. G''
                | G- G'. B'' | D5. C#' C' A4' | G r B'. B'' | B C5' r' C'. C'' | C B4' r' B'. B'' | B' A' G#' A' D#5' E' | G4
                F#' r' G5'. F#'' | F#- F#'. G'' | G- G'. B'' | D6~ D' E' D' C' | B5 G' r' G'. F#'' | F#- F#'. G'' | G- G'. B'' |
                D6 D'' C#'' D'' C#'' D'' C'' B5'' A'' | G r G'. F'' | F r F'. E'' | E r E'. D'' | D r D'. C'' | C r C'. A4'' |
                G' F#' D5. G4' | G' F#' D5. B4' | r' A'' C5'' r' G4'' B'' r' F#'' A'' | r'' G'' A'' B'' C5'' D'' E'' F#'' G''
                A'' B'' G'' | F#' D6 D' C'' B5'' A'' G'' | F#'' D6'' C#'' D'' C#'' D'' C#'' D'' C'' B5'' A'' G'' | D#6'' E''
                D#'' E'' G5 B'' A'' G'' A'' | G r C4+F# | B3+G4 r
                """,
            left: """
                G3+B' D4' | A3+C4' D' D3' D4' A3+C4' D' | G3+B' D4' D3' D4' G3+B' D4' | F#3+A' D4' D3' D4' F#3+A' D4' | G3+B'
                D4' D3' D4' G3+B' D4' | A3+C4' D' D3' D4' A3+C4' D' | G3+B' D4' D3' D4' G3+B' D4' | r D3+C4 D3+C4 | G3+B G2 r |
                D#4+F# E+G' r' r | E+G D+F#' r' r | r C C | B3 A' r' r | A+C4' D' D3' D4' A3+C4' D' | G3+B' D4' D3' D4' G3+B'
                D4' | F#3+A' D4' D3' D4' F#3+A' D4' | G3+B' D4' D3' D4' G3+B' D4' | A3+C4' D' D3' D4' A3+C4' D' | G3+B' D4' D3'
                D4' G3+B' D4' | r D3+C4 D3+C4 | G3+B G2 r | r'' G3'' A'' B'' C4'' D'' E'' F#'' G' G' | r'' G3'' A'' B'' C4'' D''
                E'' F#'' G' G' | F#' E' F#' D' E' F#' | G' D' E' F#' G' A' | G+B r F#+A | E+G r D+F# | r G3 G# | A'' C#4'' E''
                C#'' A3'' C#4'' E'' C#'' A3'' C#4'' E'' C#'' | A3'' D4'' F#'' D'' A3'' D4'' F#'' D'' A3'' D4'' F#'' D'' | A3''
                E4'' G'' E'' A3'' E4'' G'' E'' A3'' E4'' G'' E'' | A3'' D4'' F#'' D'' A3'' D4'' F#'' D'' A3'' D4'' F#'' D'' |
                A3'' C#4'' E'' C#'' A3'' C#4'' E'' C#'' A3'' C#4'' E'' C#'' | A3'' D4'' F#'' D'' A3'' D4'' F#'' D'' A3'' D4''
                F#'' D'' | A3'' E4'' G'' E'' A#3'' E4'' G'' E'' B3'' D4'' F#'' D'' | G3' G4' A3+F#4 A3+E4 | D+F# r r | r | r
                A3+F#4 A3+G4 | D+F# r r | r | r A3+F#4 A3+G4 | D+F# r D+F# | D+G r D+E | D+F# r D+F# | D+G r D+E | D+F# r r | r
                r G3+B' D4' | A3+C4' D' D3' D4' A3+C4' D' | G3+B' D4' D3' D4' G3+B' D4' | F#3+A' D4' D3' D4' F#3+A' D4' | G3+B'
                D4' D3' D4' G3+B' D4' | A3+C4' D' D3' D4' A3+C4' D' | G3+B' D4' D3' D4' G3+B' D4' | r D3+C4 D3+C4 | G3+B G2 r |
                D#4+F# E+G' r' r | E+G D+F#' r' r | r C C | B3 A' r' r | A+C4' D' D3' D4' A3+C4' D' | G3+B' D4' D3' D4' G3+B'
                D4' | F#3+A' D4' D3' D4' F#3+A' D4' | G3+B' D4' D3' D4' G3+B' D4' | A3+C4' D' D3' D4' A3+C4' D' | G3+B' D4' D3'
                D4' G3+B' D4' | r D3+C4 D3+C4 | G3+B G2 r | C3' C4' C3' C4' C3' C4' | C3' C4' C3' C4' C3' C4' | C3' C4' C3' C4'
                C3' C4' | C3' C4' C3' r' r | r G+B+D4 r | r C+E r | r r' C#' D' F' | E D' r' r | C3' C4' C3' C4' C3' C4' | C3'
                C4' C3' C4' C3' C4' | C3' C4' C3' C4' C3' C4' | C3' C4' C3' r' r | r G+B+D4 r | r C+E r | r C+D r | r B3+D4 r |
                r F#3+D4 r | r | r C#' D' C#' D' | C' D' C' D' G3+B' D4' | A3+C4' D' D3' D4' A3+C4' D' | G3+B' D4' D3' D4' G3+B'
                D4' | F#3+A' D4' D3' D4' F#3+A' D4' | G3+B' D4' D3' D4' G3+B' D4' | A3+C4' D' D3' D4' A3+C4' D' | G3+B' D4' D3'
                D4' G3+B' D4' | r D3+C4 D3+C4 | G3+B G2 r | D#4+F# E+G' r' r | E+G D+F#' r' r | r C C | B3 A' r' G+B' D4' |
                A3+C4' D' D3' D4' A3+C4' D' | G3+B' D4' D3' D4' G3+B' D4' | F#3+A' D4' D3' D4' F#3+A' D4' | G3+B' D4' D3' D4'
                G3+B' D4' | A3+C4' D' D3' D4' A3+C4' D' | G3+B' D4' D3' D4' G3+B' D4' | r D3+C4 D3+C4 | G3+B G2 r | B3' G4' D'
                G' B3' G4' | C' E' C' E' C' E' | G#3' E4' B3' E4' G#3' E4' | A3' E4' C' E' C' E' | A3+C4' D' F#3+A' D4' G3+B'
                D4' | A3+C4' D' F#3+A' D4' G3+B' D4' | C3 D D | G r r' G4+B' | A+C5' D' F#4+A' D5' G4+B' D5' | A4+C5' D' F#4+A'
                D5' G4+B' D5' | C4 D+B D+C5 | G4+B r D3+A | G2+G3 r
                """,
            leftLower: """
                s | s | s | s | s | s | s | s | s | s | s | s | D3. s. | s | s | s | s | s | s | s | s | s | s | s | s | s | s |
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s |
                s | s | s | s | D. s. | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | G. s. | s | s | s | s | s |
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | D. s. | s | s | s | s | s | s | s | s |
                s | s | s | s | s | s | s | s | s | s | s | s | s
                """,
            dynamics: "28f 46:2pp 86:2pp 107:3p 112<112:1.5 112:2>112:3.5 113<113:1.5 113:2>113:3.5"),
    ]
}
