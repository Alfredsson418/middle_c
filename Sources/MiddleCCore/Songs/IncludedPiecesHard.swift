/// Pieces with the notes as their composers wrote them, checked against a second edition where there was one. Changes are few: the
/// left hand’s chords in Gymnopédie are on its own staff, a few of its notes in Für Elise in the right hand, and there’s what’s in
/// `omissions`. They need 88 keys as written; `Score.fitted` makes them fit fewer.
extension IncludedSong {
    static let hardPieces: [IncludedSong] = [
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
        IncludedSong("sonatina", "Sonatina in C, First Movement", "Muzio Clementi", .hard, bpm: 132,
            right: """
                C5 E' C' G4 G | C5 E' C' G4 G5 | F5' E' D' C' B4' C5' B4' C5' | D5' C' B4' A' G r | C5 E' C' G4 G | E5 G' E' C E' C' |
                D5' B4' C5' A4' B' G' A' F#' | G4' A' B' C5' D' E' F#' G' | A4 A5 A A | B4' C5' D' E' F#' G' A' B' | C5 C6 C C |
                D5' G' B' D6' C' B5' A' G' | F#5' E' G' F#' A' G' F#' E' | E5' D' C' B4' D5' C' B4' A' | G4- r- | C5 E' C' G4 G |
                C5 E' C' G4 G5 | F5' E' D' C' B4' C5' B4' C5' | D5' C' B4' A' G r | C5 E' C' G4 G | E5 G' E' C E' C' |
                D5' B4' C5' A4' B' G' A' F#' | G4' A' B' C5' D' E' F#' G' | A4 A5 A A | B4' C5' D' E' F#' G' A' B' | C5 C6 C C |
                D5' G' B' D6' C' B5' A' G' | F#5' E' G' F#' A' G' F#' E' | E5' D' C' B4' D5' C' B4' A' | G4- r- | B4 D5' B4' G G |
                C5 Eb' C' G4 G5 | F5 D Eb C | B4' C5' D' B4' G G | G5' G4' G5' G4' G5' G4' G5' G4' | G5' G4' G5' G4' G5' G4' G5' G4' |
                D5' Eb' F' D' F' Eb' D' C' | B4+G5 r r- | C4 E' C' G3 G | C4 E' C' G3 G4 | F4' E' D' C' B3' C4' B3' C4' |
                D4' C' B3' A' G r | C4 G3' C4' E E | E4 C' E' G C5 | E4+G D+F C+E B3+D4 | C4' D' E' F' G' A' B' C5' | D4 D5 D D |
                E4' F' G' A' B' C5' D' E' | F4 F5 F F | G4' C5' E' G' F' E' D' C' | A5' G' F' E' D' C' B4' A' |
                G4' A' F' G' E' F' D' E' | C4 r r
                """,
            left: """
                C3 r r- | C3 r r- | C3 r C r | G2 r G3' F' E' D' | C3 r r- | C4 r r F#3 | G3 C D D2 | G2 r r- |
                F#3' D4' A3' D4' F#3' D4' A3' D4' | G3 r r- | A3' D4' C' D' A3' D4' C' D' | B3 r r- | C4 r C3 r | D3 r D2 r |
                G2' B' D3' G' G2 r | C3 r r- | C3 r r- | C3 r C r | G2 r G3' F' E' D' | C3 r r- | C4 r r F#3 | G3 C D D2 | G2 r r- |
                F#3' D4' A3' D4' F#3' D4' A3' D4' | G3 r r- | A3' D4' C' D' A3' D4' C' D' | B3 r r- | C4 r C3 r | D3 r D2 r |
                G2' B' D3' G' G2 r | F4= | Eb4= | B3- C4- | G3- r- | F4 G3 D4 G3 | Eb4 G3 C4 G3 | B3 r C4 r | G3 G2 G3' F' E' D' |
                C3 r r- | C3 r r- | C3 r C r | G2 r G' F' E' D' | C2 r r- | C3 r r- | G3 r G2 r | C3 r r- |
                B2' G3' D' G' B2' G3' D' G' | C3 r r- | D3' G' F' G' D' G' F' G' | E3 r r- | F3 r F r | G3 r G2 r | C2' E' G' C3' C2
                """),
        IncludedSong("sonatina-3", "Sonatina in C, Third Movement", "Muzio Clementi", .hard, 3, 8, bpm: 160,
            right: """
                E5'' D'' C' C' | G5 F'' E'' | D5' F' B4' | C5' G4' G' | E5'' D'' C' C' | G5 F'' E'' | D5'' E'' F'' E'' F'' D'' |
                C5' r' r' | E5'' D'' C' C' | G5 F'' E'' | D5' F' B4' | C5' G4' G' | E5'' D'' C' C' | G5 F'' E'' |
                D5'' E'' F'' E'' F'' D'' | C5' r' r' | G4'' F'' E' E' | A4'' G'' F' F' | D4'' F'' B'' F'' B'' F'' | E4' G' C5' |
                G4'' F'' E' E' | E5'' D'' C' C' | F#4'' G'' A'' B'' C5'' A4'' | G4' r' B5'' C6'' | D6'' C'' B5'' A'' G'' F#'' |
                E5'' D'' C'' B4'' A'' G'' | F#4'' G'' A'' B'' C5'' A4'' | G4' r' B5'' C6'' | D6'' C'' B5'' A'' G'' F#'' |
                F5' F' D6'' B5'' | F5' F' D6'' B5'' | F5' r' r' | D5' r' r' | B4'' G'' A'' B'' C5'' D'' | E5'' D'' C' C' |
                G5 F'' E'' | D5' F' B4' | C5' G4' G' | E5'' D'' C' C' | G5 F'' E'' | D5'' E'' F'' E'' F'' D'' | C5' r' r' |
                E5'' D'' C' C' | G5 F'' E'' | D5' F' B4' | C5' G4' G' | E5'' D'' C' C' | G5 F'' E'' | D5'' E'' F'' E'' F'' D'' |
                C5' r' r' | G4'' F'' E' E' | A4'' G'' F' F' | D4'' F'' B'' F'' B'' F'' | E4' r' E5'' F'' | G5'' F'' E'' D'' C'' B4'' |
                A4'' G'' F'' E'' D'' C'' | B3'' C4'' D'' E'' F'' D'' | C4 r' | G4'' F'' E' E' | A4'' G'' F' F' |
                D4'' F'' B'' F'' B'' F'' | E4' r' E5'' F'' | G5'' F'' E'' D'' C'' B4'' | A4'' G'' F'' E'' D'' C'' |
                B3'' C4'' D'' E'' F'' D'' | C4' r' r' | E4+G' r' r' | E4+G+C5' r' r' | E5+G' r' r' | E5+G+C6
                """,
            left: """
                C3' E' G' | C3' E' G' | C3' D' F' | C3' E' G' | C3' E' G' | C3' E' G' | G2' D3' G' | C3' E' G' | C3' E' G' |
                C3' E' G' | C3' D' F' | C3' E' G' | C3' E' G' | C3' E' G' | G2' D3' G' | C3' E' G' | C4 r' | C4 r' | C4' C' C' |
                C4' C' C' | C4 r' | A3+C4 r' | D3+A' D+A' D+A' | G3+B' G+B' G+B' | G3+B' G+B' G+B' | G3+C4' G3+C4' G3+C4' |
                G3+C4' G3+C4' G3+C4' | G3+B' G+B' G+B' | G3+B' G+B' G+B' | G3+B' r' r' | G3+B' r' r' | G3' B' D4' | G3' B' D4' |
                G3 r' | C3' E' G' | C3' E' G' | C3' D' F' | C3' E' G' | C3' E' G' | C3' E' G' | G2' D3' G' | C3' E' G' | C3' E' G' |
                C3' E' G' | C3' D' F' | C3' E' G' | C3' E' G' | C3' E' G' | G2' D3' G' | C3' E' G' | C4 r' | C4 r' | C4' C' C' |
                C4' G3' E' | C3' D' E' | F3 r' | G2 r' | C3' E' G' | C4 r' | C4 r' | C4' C' C' | C4' G3' E' | C3' D' E' | F3' F' F' |
                G2' G' G' | C3' E' G' | C3' E' G' | C3' E' G' | C3' E' G' | C3
                """),
        IncludedSong("gymnopedie", "Gymnopédie No. 1", "Erik Satie", .hard, fifths: 2, 3, 4, bpm: 72,
            right: """
                r | r | r | r | r F#5 A | G5 F# C# | B4 C#5 D | A4-. | F#4-.~ | F#4-.~ | F#4-.~ | F#4-. | r F#5 A | G5 F# C# |
                B4 C#5 D | A4-. | C#5-. | F#5-. | E4-.~ | E4-.~ | E4-. | A4 B C5 | E5 D B4 | D5 C B4 | D5-.~ | D5- D | E5 F G |
                A5 C D | E5 D B4 | D5-.~ | D5- D | G5-. | F#5-. | B4 A B | C#5 D E | C#5 D E | F#4-. | C4+E+A+C5-. | D4+F#+A+D5-. |
                r | r | r | r | r F#5 A | G5 F# C# | B4 C#5 D | A4-. | F#4-.~ | F#4-.~ | F#4-.~ | F#4-. | r F#5 A | G5 F# C# |
                B4 C#5 D | A4-. | C#5-. | F#5-. | E4-.~ | E4-.~ | E4-. | A4 B C5 | E5 D B4 | D5 C B4 | D5-.~ | D5- D | E5 F G |
                A5 C D | E5 D B4 | D5-.~ | D5- D | G5-. | F5-. | B4 C5 F | E5 D C | E5 D C | F4-. | C4+E+A+C5-. | D4+F+A+D5-.
                """,
            rightLower: """
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s |
                s | s | s | s | s | s | s | r A3+D4 B3+D4+G | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s |
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | r A3+D4 B3+D4+G | s | s
                """,
            left: """
                r B3+D4+F#- | r A3+C#4+F#- | r B3+D4+F#- | r A3+C#4+F#- | r B3+D4+F#- | r A3+C#4+F#- | r B3+D4+F#- | r A3+C#4+F#- |
                r B3+D4+F#- | r A3+C#4+F#- | r B3+D4+F#- | r A3+C#4+F#- | r B3+D4+F#- | r A3+C#4+F#- | r B3+D4+F#- | r A3+C#4+F#- |
                r A3+C#4+F#- | r B3+D4+F#- | r G3+B- | r B3+D4+G- | r F3+A+D4- | r A3+C4+E- | r G3+B+E4- | r D3+G+B+E4- |
                r C3+E+A+D4- | r C3+F#+A+D4- | r A3+C4+F- | r A3+C4+E- | r D3+G+B+E4- | r C3+E+A+D4- | r C3+F#+A+D4- | r B3+E4+G- |
                r A3+C#4+F#- | r B3+D4+F#- | r C#4+E+A- | r A3+C#4+F#+A- | r B2 E3 | A2+G3-. | D2+A+D3-. | r B3+D4+F#- |
                r A3+C#4+F#- | r B3+D4+F#- | r A3+C#4+F#- | r B3+D4+F#- | r A3+C#4+F#- | r B3+D4+F#- | r A3+C#4+F#- | r B3+D4+F#- |
                r A3+C#4+F#- | r B3+D4+F#- | r A3+C#4+F#- | r B3+D4+F#- | r A3+C#4+F#- | r B3+D4+F#- | r A3+C#4+F#- | r A3+C#4+F#- |
                r B3+D4+F#- | r G3+B- | r B3+D4+G- | r F3+A+D4- | r A3+C4+E- | r G3+B+E4- | r D3+G+B+E4- | r C3+E+A+D4- |
                r C3+F#+A+D4- | r A3+C4+F- | r A3+C4+E- | r D3+G+B+E4- | r C3+E+A+D4- | r C3+F#+A+D4- | r B3+E4+G- | r A3+D4+F+A- |
                r A3+C4+F- | r C4+E+A- | r A3+C4+F+A- | r B2 E3 | A2+G3-. | D2+A+D3-.
                """,
            leftLower: """
                G2-. | D2-. | G2-. | D2-. | G2-. | D2-. | G2-. | D2-. | G2-. | D2-. | G2-. | D2-. | G2-. | D2-. | G2-. | D2-. |
                F#2-. | B1-. | E2-. | E2-. | D2-. | A1-. | D2-. | D2-. | D2-. | D2-. | D2-. | D2-. | D2-. | D2-. | D2-. | E2-. |
                F#2-. | B1-. | E2-. | E2-. | E2-. | s | s | G2-. | D2-. | G2-. | D2-. | G2-. | D2-. | G2-. | D2-. | G2-. | D2-. |
                G2-. | D2-. | G2-. | D2-. | G2-. | D2-. | F#2-. | B1-. | E2-. | E2-. | D2-. | A1-. | D2-. | D2-. | D2-. | D2-. |
                D2-. | D2-. | D2-. | D2-. | D2-. | E2-. | E2-. | E2-. | E2-. | E2-. | E2-. | s | s
                """,
            dynamics: "5:2pp 5:2<7:2 7:3>9 9:2f 13:2pp 13:2<15:3 16>19 22:2p 22:2<24:3 25>26 26:3<28:3 29>30 32<33 36:2>38 44:2pp 44:2<46:2 46:3>48 48:2f 52:2pp 52:2<54:3 55>58 61:2p 61:2<63:3 64>65 65:3<67:3 68>69 71<72 75:3>78"),
        IncludedSong("prelude-e-minor", "Prelude in E Minor, Op. 28 No. 4", "Frédéric Chopin", .hard, fifths: 1, bpm: 66,
            right: """
                B3'. B4'' | B4-. C5 | B4-. C5 | B4-. C5 | B4-. Bb | A4-. B | A4-. B | A4-. B'. A'' | A4-. G#~ |
                G#4 A' B' D5' C' E4' A' | F#4-. A | F#4-. A | G4' F#' C' B3' D#4' F#' D5't C't B4't | B4-. C5 | B4-. C5 | B4-. C5 |
                B4'. A#'' A# G5 F#'. E'' | E5' D#' C6' D#5' D#' E' G' B4' | D5' C' E't E4't A't F#. A' | F#4-. A | F#4-.~ F#'. E'' |
                E4-. F# | E4-. F# | E4- r- | E4- D#- | E4-.
                """,
            left: """
                r | G3+B+E4' G3+B+E4' G3+B+E4' G3+B+E4' G3+B+E4' G3+B+E4' G3+B+E4' G3+B+E4' |
                F#3+A+E4' F#3+A+E4' F#3+A+E4' F#3+A+E4' F#3+A+D#4' F#3+A+D#4' F#3+A+D#4' F#3+A+D#4' |
                F3+A+D#4' F3+A+D#4' F3+A+D#4' F3+A+D#4' F3+A+D4' F3+A+D4' F3+G#+D4' F3+G#+D4' |
                E3+G#+D4' E3+G#+D4' E3+G#+D4' E3+G#+D4' E3+G+D4' E3+G+D4' E3+G+C#4' E3+G+C#4' |
                E3+G+C4' E3+G+C4' E3+G+C4' E3+G+C4' E3+F#+C4' E3+F#+C4' E3+F#+C4' E3+F#+C4' |
                E3+F#+C4' E3+F#+C4' E3+F#+C4' E3+F#+C4' D#3+F#+C4' D#3+F#+C4' D#3+F#+C4' D#3+F#+C4' |
                D3+F#+C4' D3+F#+C4' D3+F#+C4' D3+F#+C4' D3+F#+C4' D3+F#+C4' D3+F#+C4' D3+F#+C4' |
                D3+F+C4' D3+F+C4' D3+F+C4' D3+F+C4' D3+F+B' D+F+B' D+F+B' D+F+B' |
                C3+E+B' C+E+B' C+E+A' C+E+A' C+E+A' C+E+A' C+E+A' C+E+A' |
                B2+E3+A' B2+E3+A' B2+D#3+A' B2+D#3+A' C+E+A' C+E+A' C+E+A' C+E+A' |
                B2+D#3+A' B2+D#3+A' B2+D#3+A' B2+D#3+A' C+E+A' C+E+A' C+E+A' C+E+A' | B2+D#3+A r r- |
                G3+B+E4' G3+B+E4' G3+B+E4' G3+B+E4' G3+B+E4' G3+B+E4' G3+B+E4' G3+B+E4' |
                F#3+A+E4' F#3+A+E4' F#3+A+E4' F#3+A+E4' F3+A+D#4' F3+A+D#4' F3+A+D#4' F3+A+D#4' |
                F3+G#+D#4' F3+G#+D#4' F3+G#+D4' F3+G#+D4' E3+G#+D4' E3+G#+D4' E3+G#+D4' E3+G#+D4' |
                E3+G+D4' E3+G+D4' E3+G+C#4' E3+G+C#4' C#3+E+A#' C#+E+A#' C+E+A' C+E+A' |
                B1+B2' A3+C4+F#+A' A3+C4+F#+A' A3+C4+F#+A' G3+B+D#4+F#' G3+B+E4' G3+B+E4' G3+B+E4' |
                A3+C4+E' A3+C4+E' A2' E3+F#+C4' B2+E3+B' B2+E3+B' C+E+A' C+E+A' |
                B2+E3+B' B2+E3+B' B2+E3+B' B2+E3+B' C+E+A' C+E+A' C+E+A' C+E+A' |
                B2+E3+B' B2+E3+B' B2+E3+B' B2+E3+B' B2+D#3+B' B2+D#3+B' B2+D#3+A' B2+D#3+A' |
                C3+G' C+G' C+G' C+G' C+Bb' C+Bb' C+E+A' C+E+A' |
                B2+E3+A' B2+E3+A' B2+E3+G#' B2+E3+G#' B2+E3+G' B2+E3+G' B2+E3+G' B2+E3+G' | Bb2+C3+G- r- | E3+F#+B- D#+F#+B- |
                E3+G+B-.
                """,
            leftLower: """
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | B1+B2- B1+F#2+B- |
                E1+E2-.
                """,
            dynamics: "0p 9:2<9:3 9:3>10 12:2<12:4 12:4>13 13p 16:3>17 17f 17:3>18:3 19p 20:4<21 21>22 24pp",
            omissions: ["A turn and the grace notes are left out."]),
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
        IncludedSong("elise-2", "Für Elise", "Ludwig van Beethoven", .hard, 3, 8, bpm: 120,
            right: """
                E5'' D#'' | E5'' D#'' E'' B4'' D5'' C'' | A4' r'' C'' E'' A'' | B4' r'' E'' G#'' B'' | C5' r'' E4'' E5'' D#'' |
                E5'' D#'' E'' B4'' D5'' C'' | A4' r'' C'' E'' A'' | B4' r'' E'' C5'' B4'' | A4 E5'' D#'' |
                E5'' D#'' E'' B4'' D5'' C'' | A4' r'' C'' E'' A'' | B4' r'' E'' G#'' B'' | C5' r'' E4'' E5'' D#'' |
                E5'' D#'' E'' B4'' D5'' C'' | A4' r'' C'' E'' A'' | B4' r'' E'' C5'' B4'' | A4' r'' B'' C5'' D'' |
                E5'. G4'' F5'' E'' | D5'. F4'' E5'' D'' | C5'. E4'' D5'' C'' | B4' E'' E'' E5'' E4'' | E5'' E'' E6'' D#5'' E'' D#'' |
                E5'' D#'' E'' D#'' E'' D#'' | E5'' D#'' E'' B4'' D5'' C'' | A4' r'' C'' E'' A'' | B4' r'' E'' G#'' B'' |
                C5' r'' E4'' E5'' D#'' | E5'' D#'' E'' B4'' D5'' C'' | A4' r'' C'' E'' A'' | B4' r'' E'' C5'' B4'' | A4' r' r' |
                E4+G+Bb+C#5. | F4+A+D5 C#+E'' D+F'' | G#4+D5+F G#4+D5+F' | A4+C5+E. | F4+D5 E4+C5'' D4+B'' | C4+F#+A C+A' |
                C4+A' E+C5' D4+B' | C4+A. | E4+G+Bb+C#5. | F4+A+D5 C#+E'' D+F'' | D5+F D+F' | D5+F. | G4+Eb5 F4+D5'' Eb4+C5'' |
                D4+F+Bb D+F+A' | D4+F+G# D+F+G#' | C4+E+A r' | E4+B' r' r' | A3''t C4''t E''t A''t C5''t E''t D''t C''t B4''t |
                A4''t C5''t E''t A''t C6''t E''t D''t C''t B5''t | A5''t C6''t E''t A''t C7''t E''t D''t C''t B6''t |
                Bb6''t A''t G#''t G''t F#''t F''t E''t D#''t D''t | C#6''t C''t B5''t Bb''t A''t G#''t G''t F#''t F''t |
                E5'' D#'' E'' B4'' D5'' C'' | A4' r'' C'' E'' A'' | B4' r'' E'' G#'' B'' | C5' r'' E4'' E5'' D#'' |
                E5'' D#'' E'' B4'' D5'' C'' | A4' r'' C'' E'' A'' | B4' r'' E'' C5'' B4'' | A4' r'' B'' C5'' D'' |
                E5'. G4'' F5'' E'' | D5'. F4'' E5'' D'' | C5'. E4'' D5'' C'' | B4' E'' E'' E5'' E4'' | E5'' E'' E6'' D#5'' E'' D#'' |
                E5'' D#'' E'' D#'' E'' D#'' | E5'' D#'' E'' B4'' D5'' C'' | A4' r'' C'' E'' A'' | B4' r'' E'' G#'' B'' |
                C5' r'' E4'' E5'' D#'' | E5'' D#'' E'' B4'' D5'' C'' | A4' r'' C'' E'' A'' | B4' r'' E'' C5'' B4'' | A4' r'
                """,
            left: """
                r | r | A2'' E3'' A'' r'' r' | E2'' E3'' G#'' r'' r' | A2'' E3'' A'' r'' r' | r | A2'' E3'' A'' r'' r' |
                E2'' E3'' G#'' r'' r' | A2'' E3'' A'' r'' r' | r | A2'' E3'' A'' r'' r' | E2'' E3'' G#'' r'' r' |
                A2'' E3'' A'' r'' r' | r | A2'' E3'' A'' r'' r' | E2'' E3'' G#'' r'' r' | A2'' E3'' A'' r'' r' |
                C3'' G'' C4'' r'' r' | G2'' G3'' B'' r'' r' | A2'' E3'' A'' r'' r' | E2'' E3'' r' r' | r | r | r |
                A2'' E3'' A'' r'' r' | E2'' E3'' G#'' r'' r' | A2'' E3'' A'' r'' r' | r | A2'' E3'' A'' r'' r' |
                E2'' E3'' G#'' r'' r' | A2'' A'' A'' A'' A'' A'' | A2'' A'' A'' A'' A'' A'' | A2'' A'' A'' A'' A'' A'' |
                A2'' A'' A'' A'' A'' A'' | A2'' A'' A'' A'' A'' A'' | D2+A'' D+A'' D+A'' D+A'' D+A'' D+A'' |
                D#2+A'' D#+A'' D#+A'' D#+A'' D#+A'' D#+A'' | E2+A'' E+A'' E+A'' E+A'' E+G#'' E+G#'' | A1+A2'' A'' A'' A'' A'' A'' |
                A2'' A'' A'' A'' A'' A'' | A2'' A'' A'' A'' A'' A'' | A2'' A'' A'' A'' A'' A'' | Bb2'' Bb'' Bb'' Bb'' Bb'' Bb'' |
                Bb2'' Bb'' Bb'' Bb'' Bb'' Bb'' | Bb2'' Bb'' Bb'' Bb'' Bb'' Bb'' | B2'' B'' B'' B'' B'' B'' | C3 r' | E3+G#' r' r' |
                A1' r' A3+C4+E' | A3+C4+E' r' A3+C4+E' | A3+C4+E' r' A3+C4+E' | A3+C4+E' r' r' | r | r | A2'' E3'' A'' r'' r' |
                E2'' E3'' G#'' r'' r' | A2'' E3'' A'' r'' r' | r | A2'' E3'' A'' r'' r' | E2'' E3'' G#'' r'' r' |
                A2'' E3'' A'' r'' r' | C3'' G'' C4'' r'' r' | G2'' G3'' B'' r'' r' | A2'' E3'' A'' r'' r' | E2'' E3'' r' r' | r | r |
                r | A2'' E3'' A'' r'' r' | E2'' E3'' G#'' r'' r' | A2'' E3'' A'' r'' r' | r | A2'' E3'' A'' r'' r' |
                E2'' E3'' G#'' r'' r' | A1+A2' r'
                """,
            omissions: ["The episode in F major is left out, as it has notes shorter than sixteenths."]),
        IncludedSong("invention-13", "Invention No. 13 in A Minor", "Johann Sebastian Bach", .hard, bpm: 76,
            right: """
                r'' E4'' A'' C5'' B4'' E'' B'' D5'' C' E' G#4' E5' | A4'' E'' A'' C5'' B4'' E'' B'' D5'' C' A4' r |
                r'' E5'' C'' E'' A4'' C5'' E4'' G'' F' A' D5' F'~ | F5'' D'' B4'' D5'' G4'' B'' D'' F'' E' G' C5' E'~ |
                E5'' C'' A4'' C5'' F4' D5'~ D'' B4'' G'' B'' E' C5'~ | C5'' A4'' F'' A'' D' B' C5' r' r |
                r'' G4'' C5'' E'' D'' G4'' D5'' F'' E' G' B4' G5' | C5'' G4'' C5'' E'' D'' G4'' D5'' F'' E' C' G' E' |
                C6'' A5'' E'' A'' C'' E'' A4'' C5'' D' F#' A' C6' | B5'' G'' D'' G'' B4'' D5'' G4'' B'' C5' E' G' B' |
                A5'' F#'' D#'' F#'' B4'' D#5'' F#4'' A'' G' G5'~ G'' E'' C'' E'' |
                A4' F#5'~ F#'' D'' B4'' D5'' G4' E5'~ E'' C'' A4'' C5'' | F#4'' G5'' F#'' E'' D#'' F#'' B4'' D#5'' E' r' r |
                r'' G5'' Bb'' G'' E'' G'' C#'' E'' G'' E'' C#'' E'' A4'' r'' r' |
                r'' F5'' A'' F'' D'' F'' B4'' D5'' F'' D'' B4'' D5'' G4'' r'' r' |
                r'' E5'' G'' E'' C'' E'' A4'' C5'' D#'' C'' A4'' C5'' F#4'' r'' r' |
                r'' D5'' F'' D'' B4'' D5'' G#4'' B'' D5'' B4'' G#'' B'' E'' r'' r' |
                r'' E4'' A'' C5'' B4'' E'' B'' D5'' C' A4' G#' E' |
                A4'' C5'' E'' C'' A4'' C5'' F#4'' A'' C5'' A4'' F#'' A'' D#'' C5'' B4'' A'' |
                G#4'' B'' D5'' B4'' G#'' B'' D'' F'' G#'' F'' D'' F'' B3'' F4'' E'' D'' |
                C4'' E'' A'' E'' C'' E'' A3'' C4'' D#'' C'' A3'' C4'' F#3'' C4'' B3'' A'' |
                G#3' B4' G#' E' r'' E'' A'' C5'' B4'' E'' B'' D5'' |
                C5'' A4'' C5'' E'' D'' B4'' D5'' F'' E'' C'' E'' G'' F'' E'' D'' C'' |
                B4'' C5'' D'' E'' F'' D'' G#'' D'' B'' D'' C'' A'' F'' D'' B4'' D5'' |
                G#4'' B'' C5'' A4'' E'' A'' B'' G#'' A'' E'' C'' E'' A3
                """,
            left: """
                A2' A3 G#' A'' E'' A'' C4'' B3'' E'' B'' D4'' | C4' A3' G#' E' A'' E'' A'' C4'' B3'' E'' B'' D4'' |
                C4' A3' C4' A3' D4'' A3'' F'' A'' D'' F'' A2'' C3'' | B2' D3' G' B'~ B'' G'' E'' G'' C'' E'' G2'' B'' |
                A2' C3' D'' F'' B2'' D3'' G2' B' C3'' E'' A2'' C3'' | F2' D' G'' G3'' F'' G'' C'' G'' C4'' E'' D'' G3'' D4'' F'' |
                E4' C' B3' G' C4'' G3'' C4'' E'' D'' G3'' D4'' F'' | E4' C' r r'' G'' E'' G'' C'' E'' G3'' B'' |
                A3' C4' E' G' F#'' A'' D'' F#'' A3'' D4'' F#3'' A'' | G3' B' D4' F#' E'' G'' C'' E'' G3'' C4'' E3'' G'' |
                F#3' A' B' D#4' r'' E'' C'' E'' A3'' C4'' E'' G'' |
                F#4'' D'' B3'' D4'' G3'' B'' D4'' F#'' E'' C'' A3'' C4'' F#3'' A'' C4'~ |
                C4'' B3'' C4'' A3'' B' B2' E3'' E4'' B3'' G'' E'' B2'' G'' B'' | E2' E3' G' Bb' C#' r' r'' G4'' F'' E'' |
                D4' D3' F' Ab' B2' r' r'' F4'' E'' D'' | C4' C3' E' F#' A2' r' r'' E4'' D#'' C#'' |
                B3' B2' D3' F' G#2' r' r'' D4'' C'' B3'' | C4' A3' G#' E' A'' E'' A'' C4'' B3'' E'' B'' D4'' |
                C4'' E'' A'' E'' C'' E'' A3'' C4'' F#3'' A'' C4'' A3'' F#'' A'' D#'' F#'' | E3' G#' B' G#' E' B2' G#' E' |
                A2' C3' E' C' A2' C3' D#2' r' | r'' B3'' G#'' E'' D'' B'' G#'' D'' C' E' G#2' E3' | A2' F#3' B2' G#3' C' A' D' Bb' |
                G#3' F' D' B2' G#' A' D' E' | F2' D#' E' E3' A2-
                """),
        IncludedSong("invention-8", "Invention No. 8 in F", "Johann Sebastian Bach", .hard, fifths: -1, 3, 4, bpm: 100,
            right: """
                r' F4' A' F' C5' F4' | F5' E'' D'' C'' D'' C'' Bb4'' A'' Bb'' A'' G'' | F4' A' C5' A4' F5' C' |
                A5'' C6'' Bb5'' C6'' A5'' C6'' Bb5'' C6'' A5'' C6'' Bb5'' C6'' | F5'' A'' G'' A'' F'' A'' G'' A'' F'' A'' G'' A'' |
                D5'' F'' E'' F'' D'' F'' E'' F'' D'' F'' E'' F'' | B4' G' D5' B4' F5' D' |
                G5'' A'' G'' F'' E'' F'' E'' D'' C'' D'' C'' Bb4'' | A4' D5'' C'' B4'' C5'' B4'' A'' G'' A'' G'' F'' |
                E4'' F'' E'' D'' C' C5'' B4'' C5' E4' | F4' C5' E4' C5' D4' B' | C5 r r | r' C5' E' C' G' C' |
                C6' B5'' A'' G'' A'' G'' F'' E'' F'' E'' D'' | C5'' Bb4'' C5'' A'' C'' A'' Bb4'' A5'' C'' A'' A4'' A5'' |
                Bb4' G' Bb' G' D5' G4' | G5' F'' Eb'' D'' Eb'' D'' C'' Bb4'' C5'' Bb4'' A'' | G4' Bb' D5' Bb4' G5' D' |
                Bb5' C#' Bb' C#' Bb' C#' | D5' A4' F5' D' A' F' | G5'' F'' G'' Bb'' C'' Bb'' D'' Bb'' E'' Bb'' C'' Bb'' |
                F5'' E'' F'' A'' B4'' A5'' C#'' A'' D'' A'' B4'' A5'' | E5'' D'' E'' G'' A4'' G5'' B4'' G5'' C#'' G'' A4'' G5'' |
                F5' D' Bb4' D5' G4' F5' | E5' C' A4' C5' F4' Eb5' | D5'' F'' Eb'' F'' D'' F'' Eb'' F'' D'' F'' Eb'' F'' |
                Bb4'' D5'' C'' D'' Bb4'' D5'' C'' D'' Bb4'' D5'' C'' D'' | G4'' Bb'' A'' Bb'' G'' Bb'' A'' Bb'' G'' Bb'' A'' Bb'' |
                E4' C' G' E' Bb' G' | C5'' D'' C'' Bb4'' A'' Bb'' A'' G'' F'' G'' F'' Eb'' |
                D4' G'' F'' E'' F'' E'' D'' C'' D'' C'' Bb3'' | A3'' Bb'' A'' G'' F' F4'' E'' F' A3' | Bb3' F4' A3' F4' G3' E4' |
                A3+C4+F
                """,
            left: """
                r | r' F3' A' F' C4' F3' | F4' E'' D'' C'' D'' C'' Bb3'' A'' Bb'' A'' G'' | F3' A' C4' A3' F4' C' |
                A4'' C5'' Bb4'' C5'' A4'' C5'' Bb4'' C5'' A4'' C5'' Bb4'' C5'' | F4'' A'' G'' A'' F'' A'' G'' A'' F'' A'' G'' A'' |
                D4'' F'' E'' F'' D'' F'' E'' F'' D'' F'' E'' F'' | B3' G' C4' G3' E4' C' |
                F4'' G'' F'' E'' D'' E'' D'' C'' B3'' C4'' B3'' A'' | G3' C4'' B3'' A'' B'' A'' G'' F'' G'' F'' E'' |
                D3'' E'' D'' C'' G'' F'' E'' F'' G' G2' | r' C3' E' C' G' C' | C4' B3'' A'' G'' A'' G'' F'' E'' F'' E'' D'' |
                C3' E' G' E' C4' G3' | Eb4' F#3' Eb4' F#3' Eb4' F#3' | G3' F'' Eb'' D'' Eb'' D'' C'' Bb2'' C3'' Bb2'' A'' |
                G2' G3' Bb' G' D4' G3' | G4' F'' Eb'' D'' Eb'' D'' C'' Bb3'' C4'' Bb3'' A'' |
                G3'' F'' G'' E4'' G3'' E4'' F3'' E4'' G3'' E4'' E3'' E4'' |
                F3'' E'' F'' D4'' F3'' D4'' E3'' D4'' F3'' D4'' D3'' D4'' | Bb3' G' E' G' C' E' | A3' F' D' F' B2' D3' |
                G3' E' C#' E' A2' C#3' | D2'' D3'' C'' D'' G2'' D3'' A2'' D3'' Bb2'' D3'' G2'' D3'' |
                C2'' C3'' Bb2'' C3'' F2'' C3'' G2'' C3'' A2'' C3'' F2'' C3'' | Bb2' D3' F' D' Bb' F' |
                D4'' F'' Eb'' F'' D'' F'' Eb'' F'' D'' F'' Eb'' F'' | Bb3'' D4'' C'' D'' Bb3'' D4'' C'' D'' Bb3'' D4'' C'' D'' |
                G3'' Bb'' A'' Bb'' G'' Bb'' A'' Bb'' G'' Bb'' A'' Bb'' | E3' C' F' C' A' F' |
                Bb3'' C4'' Bb3'' A'' G'' A'' G'' F'' E'' F'' E'' D'' | C3' F'' E'' D'' E'' D'' C'' Bb2'' C3'' Bb2'' A'' |
                G2'' A'' G'' F'' C3'' Bb2'' A'' Bb'' C3' C2' | F2
                """),
        IncludedSong("invention-4", "Invention No. 4 in D Minor", "Johann Sebastian Bach", .hard, fifths: -1, 3, 8, bpm: 138,
            right: """
                D4'' E'' F'' G'' A'' Bb'' | C#4'' Bb'' A'' G'' F'' E'' | F4' A' D5' | G4' C#5' E' | D5'' E'' F'' G'' A'' Bb'' |
                C#5'' Bb'' A'' G'' F'' E'' | F5'' D'' E'' F'' G'' A'' | Bb4'' A5'' G'' F'' E'' D'' | E5'' C'' D'' E'' F'' G'' |
                A4'' G5'' F'' E'' D'' C'' | D5'' E'' F'' D'' E'' F'' | G4' r' r' | C5'' D'' E'' C'' D'' E'' | F4' r' Bb'~ |
                Bb4' A' G' | C5'' Bb4'' A'' G'' F'' E'' | F4'' G'' G'. F'' | F4' C5' C' | C5.~ | C5.~ | C5.~ |
                C5'' Bb4'' A'' G'' F'' E'' | C5'' D4'' E'' F#'' G'' A'' | Bb4'' A'' G'' F'' E'' D'' | Bb4'' C'' D'' E'' F'' G'' |
                A4'' B'' C5'' D'' E'' F'' | G#4'' F5'' E'' D'' C'' B4'' | C5'' B4'' D5'' C'' B4'' A'' | G#4'' A'' G#'' F#'' E'' D'' |
                C4'' D'' E'' F#'' G#'' A'' | D4'' C5'' B4'' A'' G#'' F#'' | E4'' F#'' G#'' A'' B'' C5'' |
                F#4'' E5'' D'' C'' B4'' A'' | G#4'' A'' B'' C5'' D'' E'' | A4'' F5'' E'' D'' C'' B4'' | A5'' G#'' F#'' E'' A'~ |
                A5'' D'' B4'. A'' | A4'. A'' Bb'' C5'' | D4' F#' A' | Bb4'' G'' A'' Bb'' C5'' D'' | E4'' D5'' C'' Bb4'' A'' G'' |
                A4' F5'' E'' F' | G4' E5' r' | D5'' E'' F'' G'' A'' Bb'' | C#5'' Bb'' A'' G'' F'' E'' | F5' D' G4'~ |
                G4'' D5'' C#'' E'' A4'' C#5'' | D5'' B4'' C#5'. D'' | D5'' C'' Bb4'' A'' G'' F'' | Bb4'' C#'' D'' E'' F'' G'' |
                A4'' D5'' F4' E'' D'' | D4.
                """,
            left: """
                r | r | D3'' E'' F'' G'' A'' Bb'' | C#3'' Bb'' A'' G'' F'' E'' | F3' A' D4' | E3' G' C#4' | D3' D4' F3' | G3' A' Bb' |
                C3' C4' E3' | F3' G' A' | Bb3'' G'' A'' Bb'' C4'' D'' | E3'' D4'' C'' Bb3'' A'' G'' | A3'' F'' G'' A'' Bb'' C4'' |
                D3'' C4'' Bb3'' A'' G'' F'' | E3'' C'' D'' E'' F'' G'' | A2'' G3'' F'' E'' D'' C'' | D3'' Bb2'' C3' C2' |
                F2'' G'' A'' Bb'' C3'' D'' | E2'' D3'' C'' Bb2'' A'' G'' | A2'' Bb'' C3'' D'' E'' F'' | G2'' F3'' E'' D'' C'' Bb2'' |
                A2'' Bb'' C3'' A2'' Bb'' C3'' | F#2' r' r' | G2'' A'' Bb'' G'' A'' Bb'' | E2' r' r' | F2' F3' D' | B2' G#' E' |
                A2'' G#'' A'' B'' C3'' D'' | E3.~ | E3.~ | E3.~ | E3.~ | E3.~ | E3' E4' D' | C4' B3' A' | D4' E' F' | D4' E' E3' |
                A3'' A2'' Bb'' C3'' D'' Eb'' | F#2'' Eb3'' D'' C'' Bb2'' A'' | G2'. G'' A'' Bb'' | C2' G' C3' |
                F3'' G'' A'' B'' C#4'' D'' | E3'' D4'' C#'' B3'' A'' G'' | F3' A' D4' | E3' G' C#4' | D3'' E'' F'' G'' A'' Bb'' |
                C#3'' Bb'' A'' G'' F'' E'' | F3'' G'' A' A2' | Bb2'. C3'' Bb2'' A'' | G2'' Bb3'' A'' G'' F'' E'' | F3'' G'' A' A2' |
                D2.
                """,
            omissions: ["Trills and other ornaments are left out."]),
        IncludedSong("ballade", "Ballade, Op. 100 No. 15", "Friedrich Burgmüller", .hard, fifths: -3, 3, 8, bpm: 200,
            right: """
                C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+G' C+Eb+G' C+Eb+G' |
                C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+F#' C+Eb+F#' C+Eb+F#' |
                C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+F#' C+Eb+F#' C+Eb+F#' | C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+G' C+Eb+G' C+Eb+G' |
                C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+F#' C+Eb+F#' C+Eb+F#' |
                C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+F#' C+Eb+F#' C+Eb+F#' | C4+Eb+G' C+Eb+G' r' | G4+C5' G4+C5' r' | G4+B' G+B' r' |
                G4+F5' G4+F5' r' | G4+Eb5' G4+Eb5' r' | G5' Eb' C' | G4' Eb' C' | r | r | Eb4+G r' | G3 r' | D4+G r' | G4. | C5. |
                B4. | G5. | G4. | C5. | B4. | A5 G' | G5. | F5 E' | G5 F' | E5 D' | C5. | E5 D' | C5' C' B4' | Bb4' A' Ab' | Ab4 G' |
                Ab4 G' | G4' C5' B4' | Bb4' A' Ab' | Ab4 G' | Ab4 G' | Ab4. | F4. | D4. | G4. | C4+Eb+G' C+Eb+G' C+Eb+G' |
                C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+G' C+Eb+G' C+Eb+G' |
                C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+F#' C+Eb+F#' C+Eb+F#' | C4+Eb+G' C+Eb+G' C+Eb+G' |
                C4+Eb+F#' C+Eb+F#' C+Eb+F#' | C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+G' C+Eb+G' C+Eb+G' |
                C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+G' C+Eb+G' C+Eb+G' | C4+Eb+F#' C+Eb+F#' C+Eb+F#' | C4+Eb+G' C+Eb+G' C+Eb+G' |
                C4+Eb+F#' C+Eb+F#' C+Eb+F#' | C4+Eb+G' C+Eb+G' r' | G4+C5' G4+C5' r' | G4+B' G+B' r' | G4+F5' G4+F5' r' |
                G4+Eb5' G4+Eb5' r' | G5' Eb' C' | G4' Eb' C' | r | r | Eb4+G r' | G3 r' | D4+G r' | C4'' B3'' C4'' G3'' A'' B'' |
                C4'' B3'' C4'' G3'' A'' B'' | C4'' B3'' C4'' G3'' A'' B'' | C4'' B3'' C4'' G3'' A'' B'' | C4 r' | G4+C5' G4+C5' r' |
                C5+Eb+G+C6' C5+Eb+G+C6' r' | C6+Eb+G+C7' C6+Eb+G+C7' r' | C4+Eb.~ | C4+Eb
                """,
            left: """
                r | r | C3'' B2'' C3'' G2'' A'' B'' | C3'' B2'' C3'' G2'' A'' B'' | C3' r' Eb' | G3' r' C' | A3.~ | A3 C' | A3.~ |
                A3 r' | C3'' B2'' C3'' G2'' A'' B'' | C3'' B2'' C3'' G2'' A'' B'' | C3' r' Eb' | G3' r' C' | A3.~ | A3 C' | A3.~ |
                A3 r' | G3' G' r' | Eb3+G' Eb+G' r' | D3+G' D+G' r' | B2+G3' B2+G3' r' | C3+G' C+G' r' | r | r | G3' Eb' C' | G2 r' |
                G3+C4 r' | G2 r' | G3+B r' | r' E3+G+C4' E3+G+C4' | r' E3+G+C4' E3+G+C4' | r' F3+G+D4' F3+G+D4' |
                r' F3+G+D4' F3+G+D4' | r' E3+G+C4' E3+G+C4' | r' E3+G+C4' E3+G+C4' | r' F3+G+D4' F3+G+D4' | r' F3+G+D4' F3+G+D4' |
                r' E3+G+C4' E3+G+C4' | r' A3+C#4' A3+C#4' | r' D3+F+A' D+F+A' | r' F3+A+D4' F3+A+D4' | r' G3+C4+E' G3+C4+E' |
                r' G3+B+F4' G3+B+F4' | C4+E' r' r' | r | r' G3+B+D4' G3+B+D4' | r' G3+B+D4' G3+B+D4' | C4+E' r' r' | r |
                r' G3+B+D4' G3+B+D4' | r' G3+B+D4' G3+B+D4' | Ab3. | F3. | D3. | G3. | C3 r' | r | C3'' B2'' C3'' G2'' A'' B'' |
                C3'' B2'' C3'' G2'' A'' B'' | C3' r' Eb' | G3' r' C' | A3.~ | A3 C' | A3.~ | A3 r' | C3'' B2'' C3'' G2'' A'' B'' |
                C3'' B2'' C3'' G2'' A'' B'' | C3' r' Eb' | G3' r' C' | A3.~ | A3 C' | A3.~ | A3 r' | G3' G' r' | Eb3+G' Eb+G' r' |
                D3+G' D+G' r' | B2+G3' B2+G3' r' | C3+G' C+G' r' | r | r | G3' Eb' C' | G2 r' | G3+C4 r' | G2 r' | G3+B r' |
                C3'' B2'' C3'' G2'' A'' B'' | C3'' B2'' C3'' G2'' A'' B'' | C3'' B2'' C3'' G2'' A'' B'' |
                C3'' B2'' C3'' G2'' A'' B'' | C3 r' | C4+Eb' C+Eb' r' | r | r | C3+G.~ | C3+G
                """,
            dynamics: "1p 3mp 11mp 24f 36<37 41>43 45>46:3 57pp 59mp 67mp 80f 87f 89>91 92p"),
        IncludedSong("turkish-march", "Rondo alla Turca", "Wolfgang Amadeus Mozart", .hard, 2, 4, bpm: 112,
            right: """
                B4'' A'' G#'' A'' | C5' r' D'' C'' B4'' C5'' | E5' r' F'' E'' D#'' E'' | B5'' A'' G#'' A'' B'' A'' G#'' A'' |
                C6 A5' C6' | B5' F#+A' E+G' F#+A' | B5' F#+A' E+G' F#+A' | B5' F#+A' E+G' D#+F#' | E5 C+E' D+F' |
                E5+G' E+G' A'' G'' F'' E'' | D5 C+E' D+F' | E5+G' E+G' A'' G'' F'' E'' | B4+D5 A4+C5' B4+D5' |
                C5+E' C+E' F'' E'' D'' C'' | B4 A+C5' B4+D5' | C5+E' C+E' F'' E'' D'' C'' | G#4+B B'' A'' G#'' A'' |
                C5' r' D'' C'' B4'' C5'' | E5' r' F'' E'' D#'' E'' | B5'' A'' G#'' A'' B'' A'' G#'' A'' | C6 A5' B' | C6' B5' A' G#' |
                A5' E' F' D' | C5 B4'. A'' | A4 A+A5' B4+B5' | C#5+C#6 A4+A5' B4+B5' | C#5+C#6' B4+B5' A4+A5' G#4+G#5' |
                F#4+F#5' G#4+G#5' A4+A5' B4+B5' | G#4+G#5' E4+E5' A4+A5' B4+B5' | C#5+C#6 A4+A5' B4+B5' |
                C#5+C#6' B4+B5' A4+A5' G#4+G#5' | F#4+F#5' B4+B5' G#4+G#5' E4+E5' | A4+A5 C#6'' D'' C#'' B5'' |
                A5'' B'' A'' G#'' F#'' A'' G#'' F#'' | E#5'' F#'' G#'' E#'' C#'' D#'' E#'' C#'' |
                F#5'' E#'' F#'' G#'' A'' G#'' A'' B'' | C#6'' B#5'' C#6'' B#5'' C#6'' D'' C#'' B5'' |
                A5'' B'' A'' G#'' F#'' A'' G#'' F#'' | E5'' F#'' G#'' E'' C#'' D#'' E'' C#'' |
                D#5'' E'' F#'' D#'' B#4'' C#5'' D#'' B#4'' | C#5 E'' D'' C#'' B4'' | A4'' B'' C#5'' D'' E'' F#'' G#'' A'' |
                A5'' G#'' F#'' E'' E'' D'' C#'' B4'' | A4'' B'' C#5'' D'' E'' F#'' G#'' A'' | A#5' B' E'' D'' C#'' B4'' |
                A4'' B'' C#5'' D'' E'' F#'' G#'' A'' | A5'' G#'' F#'' E'' E'' D'' C#'' B4'' |
                C#5'' E'' A4'' C#5'' B4'' D5'' G#4'' B'' | A4 C#6'' D'' C#'' B5'' | A5'' B'' A'' G#'' F#'' A'' G#'' F#'' |
                E#5'' F#'' G#'' E#'' C#'' D#'' E#'' C#'' | F#5'' E#'' F#'' G#'' A'' G#'' A'' B'' |
                C#6'' B#5'' C#6'' B#5'' C#6'' B#5'' C#6'' A#5'' | D6'' C#'' D'' C#'' D'' C#'' D'' C#'' |
                D6'' C#'' B5'' A'' G#'' A'' B'' G#'' | A5'' B'' C#6'' F#5'' E#'' F#'' G#'' E#'' | F#5 A4+A5' B4+B5' |
                C#5+C#6 A4+A5' B4+B5' | C#5+C#6' B4+B5' A4+A5' G#4+G#5' | F#4+F#5' G#4+G#5' A4+A5' B4+B5' |
                G#4+G#5' E4+E5' A4+A5' B4+B5' | C#5+C#6 A4+A5' B4+B5' | C#5+C#6' B4+B5' A4+A5' G#4+G#5' |
                F#4+F#5' B4+B5' G#4+G#5' E4+E5' | A4+A5 B4'' A'' G#'' A'' | C5' r' D'' C'' B4'' C5'' | E5' r' F'' E'' D#'' E'' |
                B5'' A'' G#'' A'' B'' A'' G#'' A'' | C6 A5' C6' | B5' F#+A' E+G' F#+A' | B5' F#+A' E+G' F#+A' |
                B5' F#+A' E+G' D#+F#' | E5 C+E' D+F' | E5+G' E+G' A'' G'' F'' E'' | D5 C+E' D+F' | E5+G' E+G' A'' G'' F'' E'' |
                B4+D5 A4+C5' B4+D5' | C5+E' C+E' F'' E'' D'' C'' | B4 A+C5' B4+D5' | C5+E' C+E' F'' E'' D'' C'' |
                G#4+B B'' A'' G#'' A'' | C5' r' D'' C'' B4'' C5'' | E5' r' F'' E'' D#'' E'' | B5'' A'' G#'' A'' B'' A'' G#'' A'' |
                C6 A5' B' | C6' B5' A' G#' | A5' E' F' D' | C5 B4'. A'' | A4 A'' A5'' B4'' B5'' | C#5'' C#6'' r' A4'' A5'' B4'' B5'' |
                C#5'' C#6'' B4'' B5'' A4'' A5'' G#4'' G#5'' | F#4'' F#5'' G#4'' G#5'' A4'' A5'' B4'' B5'' |
                G#4'' G#5'' E4'' E5'' A4'' A5'' B4'' B5'' | C#5'' C#6'' r' A4'' A5'' B4'' B5'' |
                C#5'' C#6'' B4'' B5'' A4'' A5'' G#4'' G#5'' | F#4'' F#5'' B4'' B5'' G#4'' G#5'' E4'' E5'' | A4+A5 C#6'. C#'' | C#6- |
                C#6- | D6'' C#'' B5'' C#6'' D'' C#'' B5'' C#6'' | F#5+A+D6- | E5+A+C#6' E5+A+C#6' E5+A+C#6' E5+A+C#6' | B5. E6' |
                C#6- | C#6- | D6'' C#'' B5'' C#6'' D'' C#'' B5'' C#6'' | F#5+A+D6- | E5+A+C#6- | E5+G#+B' E+G#+B' E+G#+B' E+G#+B' |
                A5 C#6'. C#'' | C#6- | C#6- | D6'' C#'' B5'' C#6'' D'' C#'' B5'' C#6'' | D6- | C#6' C#' C#' C#' | B5. E6' | C#6- |
                C#6- | D6'' C#'' B5'' C#6'' D'' C#'' B5'' C#6'' | F#5+A+D6- | E5+A+C#6- | E5+G#+B' E+G#+B' E+G#+B' E+G#+B' |
                A4+C#5+E+A. C#+C#6' | A4+A5. E+E6' | A4+A5. C#+C#6' | A4+A5' C#+C#6' A4+A5' E+E6' | A4+A5 A4+C#5+E+A | A4+C#5+E+A
                """,
            rightLower: """
                s | s | s | s | s | s | s | s | s | s | B4' G' s | s | s | s | G#4' E' s | s | s | s | s | s | s | s | s | s | s | s |
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s |
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | B4' G' s | s | s | s | G#4' E' s | s | s |
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s C#5 | C#5+E+A s | C#5+E+A s | s | s | s | E5+G#- |
                C#5+E+A s | C#5+E+A s | s | s | s | s | s | s | s | s | s | s | E5+G#- | C#5+E+A s | C#5+E+A s | s | s | s | s | s |
                s | s | s | s | s
                """,
            left: """
                r | A3' C4+E' C+E' C+E' | A3' C4+E' C+E' C+E' | A3' C4+E' A3' C4+E' | A3' C4+E' C+E' C+E' | E3' B+E4' B3+E4' B3+E4' |
                E3' B+E4' B3+E4' B3+E4' | E3' B+E4' B2' B3' | E3 r | C3' C4' E3' E4' | G3 r | C3' C4' E3' E4' | G3 r |
                A2' A3' C' C4' | E3 r | A2' A3' C' C4' | E3 r | A3' C4+E' C+E' C+E' | A3' C4+E' C+E' C+E' | A3' C4+E' A3' C4+E' |
                F3' A+D#4' A3+D#4' A3+D#4' | E3' A+E4' D3' F+B' | C3' E+A' D' F+B' | E3+A' E+A' E+G#' E+G#' | A2+A3 r | A3' A' A' A' |
                A3' A' A' A' | D3' D' D#' D#' | E3' E' E' E' | A3' A' A' A' | A3' A' A' A' | D3' D' E' E' | A2 r |
                F#3' A+C#4' A3+C#4' A3+C#4' | G#3' B+C#4' B3+C#4' B3+C#4' | F#3' A+C#4' A3+C#4' A3+C#4' |
                E#3' G#+C#4' G#3+C#4' G#3+C#4' | F#3' A+C#4' A3+C#4' A3+C#4' | G#3' C#4+E' C#+E' C#+E' | G#3' D#4+F#' D#+F#' D#+F#' |
                C#4+E r | A3' C#4+E' C#+E' C#+E' | B3' D4+E' G#3' D4+E' | A3' C#4+E' C#+E' C#+E' | E3' G#+D4' G#3+D4' G#3+D4' |
                A3' C#4+E' C#+E' C#+E' | B3' D4+E' G#3' D4+E' | A3' F#' D' E' | A2' A3' r | F#3' A+C#4' A3+C#4' A3+C#4' |
                G#3' B+C#4' B3+C#4' B3+C#4' | F#3' A+C#4' A3+C#4' A3+C#4' | C#3' G#+C#4' G3+C#4' F#3+C#4' | B2' F#3+B' F#+B' F#+B' |
                B2' G#3+B' G#+B' G#+B' | C#3' F#+A' C#' G#+B' | F#3+A r | A3' A' A' A' | A3' A' A' A' | D3' D' D#' D#' |
                E3' E' E' E' | A3' A' A' A' | A3' A' A' A' | D3' D' E' E' | A2 r | A3' C4+E' C+E' C+E' | A3' C4+E' C+E' C+E' |
                A3' C4+E' A3' C4+E' | A3' C4+E' C+E' C+E' | E3' B+E4' B3+E4' B3+E4' | E3' B+E4' B3+E4' B3+E4' | E3' B+E4' B2' B3' |
                E3 r | C3' C4' E3' E4' | G3 r | C3' C4' E3' E4' | G3 r | A2' A3' C' C4' | E3 r | A2' A3' C' C4' | E3 r |
                A3' C4+E' C+E' C+E' | A3' C4+E' C+E' C+E' | A3' C4+E' A3' C4+E' | F3' A+D#4' A3+D#4' A3+D#4' | E3' A+E4' D3' F+B' |
                C3' E+A' D' F+B' | E3+A' E+A' E+G#' E+G#' | A2+A3 r | A3' A' A' A' | A3' A' A' A' | D3' D' D#' D#' | E3' E' E' E' |
                A3' A' A' A' | A3' A' A' A' | D3' D' E' E' | A3' A' A' A' | A3' A' A' A' | A3' A' A' A' | A3' A' A' A' |
                D3' D' D' D' | A3' A' A' A' | E3' E' E' E' | A3' A' A' A' | A3' A' A' A' | A3' A' A' A' | D3' D' D' D' |
                A3' A' A' A' | E3' E' E' E' | A3'' E4'' C#'' E'' A3'' E4'' C#'' E'' | A3'' E4'' C#'' E'' A3'' E4'' C#'' E'' |
                A3'' E4'' C#'' E'' A3'' E4'' C#'' E'' | A3'' E4'' C#'' E'' A3'' E4'' C#'' E'' |
                A3'' F#4'' D'' F#'' A3'' F#4'' D'' F#'' | A3'' E4'' C#'' E'' A3'' E4'' C#'' E'' |
                E3'' E4'' B3'' E4'' E3'' E4'' B3'' E4'' | A3' A' A' A' | A3' A' A' A' | A3' A' A' A' | D3' D' D' D' | A3' A' A' A' |
                E3' E' E' E' | A3' A' A' A' | A3' A' A' A' | A3' A' A' A' | A3' A' A' A' | A2 A+C#3+E+A | A2+C#3+E+A
                """,
            omissions: ["Trills and grace notes are left out."]),
        IncludedSong("entertainer", "The Entertainer", "Scott Joplin", .hard, 2, 4, bpm: 72,
            right: """
                D5+D6'' E5+E6'' C5+C6'' A4+A5''~ A4+A5'' B4+B5'' G4+G5' | D5'' E'' C'' A4''~ A'' B'' G' |
                D4'' E'' C'' A3''~ A'' B'' A'' Ab'' | G3' r' G4+B+D5+G' D4'' D#'' | E4'' C5' E4'' C5' E4'' C5''~ |
                C5~ C'' C+E+C6'' D5+F+D6'' D#5+F#+D#6'' | E5+G+E6'' C5+E+C6'' D5+F+D6'' E5+G+E6''~ E5+G+E6'' B4+D5+B'' D+F+D6' |
                C5+E+C6~ C5+E+C6' D4'' D#'' | E4'' C5' E4'' C5' E4'' C5''~ | C5~ C' A4+C5+A'' G4+C5+G'' |
                F#4+C5+F#'' A4+A5'' C+C6'' E5+E6''~ E5+E6'' D5+D6'' C5+C6'' A4+A5'' | D5+F+D6~ D5+F+D6' D4'' D#'' |
                E4'' C5' E4'' C5' E4'' C5''~ | C5~ C'' C+E+C6'' D5+F+D6'' D#5+F#+D#6'' |
                E5+G+E6'' C5+E+C6'' D5+F+D6'' E5+G+E6''~ E5+G+E6'' B4+D5+B'' D+F+D6' | C5+E+C6~ C5+E+C6' C5+C6'' D5+D6'' |
                E5+E6'' C5+C6'' D5+D6'' E5+E6''~ E5+E6'' C5+C6'' D5+D6'' C5+C6'' |
                E5+E6'' C5+C6'' D5+D6'' E5+E6''~ E5+E6'' C5+C6'' D5+D6'' C5+C6'' |
                E5+G+E6'' C5+E+C6'' D5+F+D6'' E5+G+E6''~ E5+G+E6'' B4+D5+B'' D+F+D6' |
                C5+E+C6~ C5+E+C6'' E4+C5+E'' F4+D5+F'' F#4+D#5+F#'' |
                G4+E5+G' A4+E5+A'' G4+E5+G''~ G4+E5+G'' E4+C5+E'' F4+D5+F'' F#4+D#5+F#'' |
                G4+E5+G' A4+E5+A'' G4+E5+G''~ G4+E5+G'' E'' C'' G4'' | A4'' B'' C5'' D'' E'' D'' C'' D'' |
                G4'' E5'' F'' G'' A'' G'' E'' F'' | G4+E5+G' A4+E5+A'' G4+E5+G''~ G4+E5+G'' E4+C5+E'' F4+D5+F'' F#4+D#5+F#'' |
                G4+E5+G' A4+E5+A'' G4+E5+G''~ G4+E5+G'' G'' A'' A#'' | D5+G+B'' D+G+B' C+F#+B''~ C+F#+B'' A'' C+F#'' D'' |
                B4+G5~ B4+G5'' E4+C5+E'' F4+D5+F'' F#4+D#5+F#'' |
                G4+E5+G' A4+E5+A'' G4+E5+G''~ G4+E5+G'' E4+C5+E'' F4+D5+F'' F#4+D#5+F#'' |
                G4+E5+G' A4+E5+A'' G4+E5+G''~ G4+E5+G'' E'' C'' G4'' | A4'' B'' C5'' D'' E'' D'' C'' D'' | C5~ C'' G4'' F#'' G'' |
                C5' A4'' C5''~ C'' A4'' C5'' A4'' | G4'' C5'' E'' G''~ G'' E'' C'' G4'' | F#4+A' F#+C5' F4+E5'' F4+D5' E4+C5''~ |
                E4+C5~ E4+C5' D4'' D#'' | E4'' C5' E4'' C5' E4'' C5''~ | C5~ C'' C+E+C6'' D5+F+D6'' D#5+F#+D#6'' |
                E5+G+E6'' C5+E+C6'' D5+F+D6'' E5+G+E6''~ E5+G+E6'' B4+D5+B'' D+F+D6' | C5+E+C6~ C5+E+C6' D4'' D#'' |
                E4'' C5' E4'' C5' E4'' C5''~ | C5~ C' A4+C5+A'' G4+C5+G'' |
                F#4+C5+F#'' A4+A5'' C+C6'' E5+E6''~ E5+E6'' D5+D6'' C5+C6'' A4+A5'' | D5+F+D6~ D5+F+D6' D4'' D#'' |
                E4'' C5' E4'' C5' E4'' C5''~ | C5~ C'' C+E+C6'' D5+F+D6'' D#5+F#+D#6'' |
                E5+G+E6'' C5+E+C6'' D5+F+D6'' E5+G+E6''~ E5+G+E6'' B4+D5+B'' D+F+D6' | C5+E+C6~ C5+E+C6' C5+C6'' D5+D6'' |
                E5+E6'' C5+C6'' D5+D6'' E5+E6''~ E5+E6'' C5+C6'' D5+D6'' C5+C6'' |
                E5+E6'' C5+C6'' D5+D6'' E5+E6''~ E5+E6'' C5+C6'' D5+D6'' C5+C6'' |
                E5+G+E6'' C5+E+C6'' D5+F+D6'' E5+G+E6''~ E5+G+E6'' B4+D5+B'' D+F+D6' | C5+E+C6 C5+E+C6' r' |
                F5+A'' G#'' F+A'~ F+A' F+A+C6' | F5+Bb+D6- | D5+F'' E'' D+F'~ D+F' D+F+A' | D5+G+Bb~ D+G+Bb'. G'' |
                D5' G'' D''~ D'' G'' D' | C5 F | E5'' G#'' B'' E6''~ E'' D'' B5'' C6'' | A5 Bb | F5+A'' G#'' F+A'~ F+A' F+A+C6' |
                F5+Bb+D6- | D5+F'' E'' D+F'~ D+F' D+F+A' | D5+G+Bb~ D+G+Bb'. G'' | D5' G'' D''~ D'' G'' D' | C5 G#4+B+F5'. F'' |
                A4+C5+A'' C+C6' Bb4+G5''~ G'' C'' D'' E'' | A4+F5' r' F+A+C6+F' r' | C5' A4'' C5''~ C'' A4'' C5'' A4'' |
                G4'' C5'' E'' G''~ G'' E'' C'' G4'' | F#4+A' F#+C5' F4+E5'' F4+D5' E4+C5''~ | E4+C5 C+E+G+C6' r' |
                D4+F' C#+E'' D+F''~ D+F'' C#+E'' D+F' | r'' A4'' F+D5'' A4'' C5'' D'' C'' A4'' |
                E4+G' D#+F#'' E+G''~ E+G'' D#+F#'' E+G' | r'' C5'' G4+E5'' C'' D'' E'' D'' C'' |
                B4+D5' A#4+C#5'' B4+D5''~ B4+D5'' A#4+C#5'' B4+D5' | r'' F5'' B4+A5'' F'' G'' A'' G'' F'' |
                C5+C6'' C5+C6'' C5+C6 C5+A' | C5+G' E4+G'' E+G'' E+G' E+G' | D4+F' C#+E'' D+F''~ D+F'' C#+E'' D+F' |
                r'' A4'' F+D5'' A4'' C5'' D'' C'' A4'' | E4+G' D#+F#'' E+G''~ E+G'' D#+F#'' E+G' |
                r'' C5'' G4+E5'' C'' D'' E'' D'' C'' | A4'' G#'' A'' A+G5''~ A4+G5'' A4+F5' A4+C5'' |
                G4+E5'' D#'' E'' A''~ A'' C6'' G5'' E'' | F#4+C5' F#4+C5' F4+B+E5'' F4+B+D5' E4+G+C5''~ |
                E4+G+C5' E4+G'' E+G'' E+G' E+G' | E4+G+C5 C+E+G+C6'
                """,
            rightLower: """
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s |
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s |
                r' Bb4'' A'' Bb'' C5'' D' | s | r' G4'' F#'' G'' A'' Bb' | s | s | s | s | s | r' Bb4'' A'' Bb'' C5'' D' | s |
                r' G4'' F#'' G'' A'' Bb' | s | s | s'. Bb4''~ Bb' Bb' | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s |
                s | s | s | s | s | s | s
                """,
            left: """
                r | D4'' E'' C'' A3''~ A'' B'' G' | D3'' E'' C'' A2''~ A'' B'' A'' Ab'' | G2' r' G1+G2' G3+B' |
                C3' E+G+C4' G2+G3' G+Bb+C4' | F2+F3' A+C4' E2+E3' G+C4' | G2' E3+G+C4' G2' F3+G+B' | C3' E+G+C4' E3+G+C4' G3+B' |
                C3' E+G+C4' G2+G3' G+Bb+C4' | F2+F3' A+C4' E2+E3' Eb2+Eb3' | D2+D3' D+F#+A+C4' D3' F#+A+C4' |
                G3+B' G2+G3' A2+A3' B2+B3' | C3' E+G+C4' G2+G3' G+Bb+C4' | F2+F3' A+C4' E2+E3' G+C4' | G2' E3+G+C4' G2' F3+G+B' |
                C3' E+G+C4' G3+C4+E' r' | C3+C4' G3+C4+E' Bb2+Bb3' G+C4+E' | A2+A3' A+C4+F' Ab2+Ab3' Ab+C4+F' |
                G2+G3' G+C4+E' G2' G3+B' | C3+G+C4' G2+G3' C2+C3' r' | C2+C3' G+C4+E' G2' G3+C4+E' | C3' G+C4+E' G2' G3+C4+E' |
                F2' A3+C4+F' F3' Ab+C4+F' | E3' G+C4+E' G2' G3+C4+E' | C3' G+C4+E' G2' G3+C4+E' | C3' G+C4+E' E3' Eb' |
                D3' G+B+D4' D3' A+C4+D' | G3+B+D4' F2+F3' E2+E3' D2+D3' | C2+C3' G+C4+E' G2' G3+C4+E' | C3' G+C4+E' G2' G3+C4+E' |
                F2' A3+C4+F' F3' Ab+C4+F' | E3' G+C4+E' C3' Bb+C4+E' | F3+A+C4+F' F3+A+C4+F' F#3+A+C4+D#' F#3+A+C4+D#' |
                G3+C4+E' G3+C4+E' G3+C4+E' G3+C4+E' | D3+C4' D3+A' G+B' G+B' | C3+C4' G2+G3' C2+C3' r' | C3' E+G+C4' G2+G3' G+Bb+C4' |
                F2+F3' A+C4' E2+E3' G+C4' | G2' E3+G+C4' G2' F3+G+B' | C3' E+G+C4' E3+G+C4' G3+B' | C3' E+G+C4' G2+G3' G+Bb+C4' |
                F2+F3' A+C4' E2+E3' Eb2+Eb3' | D2+D3' D+F#+A+C4' D3' F#+A+C4' | G3+B' G2+G3' A2+A3' B2+B3' |
                C3' E+G+C4' G2+G3' G+Bb+C4' | F2+F3' A+C4' E2+E3' G+C4' | G2' E3+G+C4' G2' F3+G+B' | C3' E+G+C4' G3+C4+E' r' |
                C3+C4' G3+C4+E' Bb2+Bb3' G+C4+E' | A2+A3' A+C4+F' Ab2+Ab3' Ab+C4+F' | G2+G3' G+C4+E' G2' G3+B' |
                C3+G+C4' G2+G3' C2+C3' r' | F2' A3+C4+F' C3' A+C4+F' | Bb2' Bb3+D4+F' F3' Bb+D4+F' | D2' A3+D4+F' A2' A3+D4+F' |
                G2' Bb3+D4' D3' Bb+D4' | Bb2+Bb3' Bb+D4' G2+G3' G#2+G#3' | A2+A3' A+C4+F' D3' A+D4+F' | E3' B+D4+E' G#3' B+D4+E' |
                A3+C4+E G3+C4+E | F2' A3+C4+F' C3' A+C4+F' | Bb2' Bb3+D4+F' F3' Bb+D4+F' | D2' A3+D4+F' A2' A3+D4+F' |
                G2' Bb3+D4' D3' Bb+D4' | Bb2+Bb3' Bb+D4' G2+G3' G#2+G#3' | A2+A3'' F2+F3'' E2+E3'' D2+D3'' Db2+Db3 |
                C2+C3' A+C4+F' C3+C4' C2+C3' | F2+F3' r' F1+F2' r' | F3+A+C4+F' F3+A+C4+F' F#3+A+C4+D#' F#3+A+C4+D#' |
                G3+C4+E' G3+C4+E' G3+C4+E' G3+C4+E' | D3+C4' D3+A' G+B' G+B' | C3+C4 C2+C3' r' | F2' F3+A' A2' F3+A' |
                F2' F3+A' A2' F3+A' | C3' E+G+C4' G2' E3+G+C4' | C3' E+G+C4' G2' E3+G+C4' | G2' F3+G+B' B2' F3+G+B' |
                G2' F3+G+B' D' F+G+B' | D#3+F#+C4' D#3+F#+C4 D#3+F#+C4' | E3+G+C4' r' r | F2' F3+A' A2' F3+A' | F2' F3+A' A2' F3+A' |
                C3' E+G+C4' G2' E3+G+C4' | C3' E+G+C4' G2' E3+G+C4' | F2+F3' D2+D3' E2+E3' F2+F3' |
                G2+G3' G+C4+E' F#3+C4+D#' G3+C4+E' | A2+A3' D2+D3' G2+G3' B2+B3' | C3+C4' r' r | C3+C4' G2+G3' C2+C3'
                """,
            leftLower: """
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s |
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s |
                s | s G3' C' | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s |
                s | s | s
                """),
        IncludedSong("maple-leaf", "Maple Leaf Rag", "Scott Joplin", .hard, fifths: -4, 2, 4, bpm: 80,
            right: """
                r' | r'' Ab4'' Eb+Eb5'' Ab4'' C5'' Eb4+Eb5' G4'' | Eb4+Eb5'' G4'' Bb'' Eb+Eb5''~ Eb4+Eb5 |
                r'' Ab4'' Eb+Eb5'' Ab4'' C5'' Eb4+Eb5' G4'' | Eb4+Eb5'' G4'' Bb'' Eb+Eb5''~ Eb4+Eb5' r'' Eb4+Eb5'' |
                r'' Ab4'' Cb5'' Fb4+Fb5'' r'' Eb4+Eb5'' r'' Eb4+Eb5'' | r'' Ab4'' Cb5'' Fb4+Fb5'' r'' Eb4+Eb5'' r' | r |
                r'' Ab4'' Cb5'' Ab'' r'' Ab'' Cb6'' Ab'' | Ab5+Ab6' Ab5+Ab6' Ab5+Ab6' Ab5+Ab6'' Ab5+Ab6''~ |
                Ab5+Ab6'' Eb'' F'' C'' Eb'' Ab5+F6' Fb5+Ab''~ | Fb5+Ab'' Bb'' Fb+Cb6'' Ab5'' Bb'' Eb+C6' Ab5'' |
                Eb5+C6'' Ab5'' Eb+Bb' Eb+Ab' r'' Ab4+Ab5''~ | Ab4+Ab5' Ab4+Ab5' Ab4+Ab5' Ab4+Ab5'' Ab4+Ab5''~ |
                Ab4+Ab5'' Eb'' Ab4+F5'' C'' Eb'' Ab4+F5' Fb4+Ab''~ | Fb4+Ab'' Bb'' Fb+Cb5'' Ab4'' Bb'' Eb+C5' Ab4'' |
                Eb4+C5'' Ab4'' Eb+Bb' Eb+Ab' r' | r'' G5'' Eb+Eb6'' G5'' Bb'' D+D6' G5'' |
                Db5+Db6'' G5'' Bb'' C+C6''~ C5+C6'' Eb5'' Bb4+Bb5'' Eb'' | r'' C5'' Ab4+Ab5'' C'' Eb'' F4+F5' C'' |
                Ab4+Ab5'' C'' Eb'' F4+F5''~ F4+F5'' C'' F4+F5' | r'' Eb5'' G4+G5'' Bb4'' Db5'' F4+F5' Eb'' |
                G4+G5'' Bb4'' Db5'' F4+F5''~ F4+F5'' Db'' F4+F5' | r'' C5'' Ab4+Ab5'' C'' Eb'' F4+F5' C'' |
                Ab4+Ab5'' C'' Eb'' F4+F5''~ F4+F5'' C'' F4+F5' | r'' G5'' Eb+Eb6'' G5'' Bb'' D+D6' G5'' |
                Db5+Db6'' G5'' Bb'' C+C6''~ C5+C6'' Eb5'' Bb4+Bb5'' Eb'' | r'' C5'' Ab4+Ab5'' C'' Eb'' F4+F5' C'' |
                Ab4+Ab5' Ab4+Ab5' G4+G5' Gb4+Gb5' | r'' F4'' A'' C5'' F'' C'' A4'' F'' | r'' F4'' Bb'' Db5'' F4+F5' F4+Bb+Db5' |
                D4+F+Ab+C5' r'' D4+F+Ab+C5'' r'' Db4+Bb' Eb'' | r'' Ab4'' C5'' Eb'' Ab4+Ab5' r' |
                r'' Ab4'' Eb+Eb5'' Ab4'' C5'' Eb4+Eb5' G4'' | Eb4+Eb5'' G4'' Bb'' Eb+Eb5''~ Eb4+Eb5 |
                r'' Ab4'' Eb+Eb5'' Ab4'' C5'' Eb4+Eb5' G4'' | Eb4+Eb5'' G4'' Bb'' Eb+Eb5''~ Eb4+Eb5' r'' Eb4+Eb5'' |
                r'' Ab4'' Cb5'' Fb4+Fb5'' r'' Eb4+Eb5'' r'' Eb4+Eb5'' | r'' Ab4'' Cb5'' Fb4+Fb5'' r'' Eb4+Eb5'' r' | r |
                r'' Ab4'' Cb5'' Ab'' r'' Ab'' Cb6'' Ab'' | Ab5+Ab6' Ab5+Ab6' Ab5+Ab6' Ab5+Ab6'' Ab5+Ab6''~ |
                Ab5+Ab6'' Eb'' F'' C'' Eb'' Ab5+F6' Fb5+Ab''~ | Fb5+Ab'' Bb'' Fb+Cb6'' Ab5'' Bb'' Eb+C6' Ab5'' |
                Eb5+C6'' Ab5'' Eb+Bb' Eb+Ab' r'' Ab4+Ab5''~ | Ab4+Ab5' Ab4+Ab5' Ab4+Ab5' Ab4+Ab5'' Ab4+Ab5''~ |
                Ab4+Ab5'' Eb'' Ab4+F5'' C'' Eb'' Ab4+F5' Fb4+Ab''~ | Fb4+Ab'' Bb'' Fb+Cb5'' Ab4'' Bb'' Eb+C5' Ab4'' |
                Eb4+C5'' Ab4'' Eb+Bb' Eb+Ab' Ab+Ab5' | Ab4+C5+Eb+Ab'. Bb4+C5+Eb+Ab''~ Bb4+C5+Eb+Ab'' C+Eb'' Bb4' |
                Ab4+C5+Eb+Ab'. Bb4+C5+Eb+Ab''~ Bb4+C5+Eb+Ab'' C+Eb'' Bb4'' C5+Eb'' | Ab4'' Db5'' Bb4'' Db5'' F'' Ab4'' Db5'' F'' |
                Bb4'' Db5'' F'' Ab4''~ Ab'' F5'' Bb4'' F5'' | Ab4+C5+Eb+Ab'. Bb4+C5+Eb+Ab''~ Bb4+C5+Eb+Ab'' C+Eb'' Bb4' |
                Ab4+C5+Eb+Ab'. Bb4+C5+Eb+Ab''~ Bb4+C5+Eb+Ab'' C+Eb'' Bb4'' C5+Eb'' | Ab4'' Db5'' Bb4'' Db5'' F'' Ab4'' Db5'' F'' |
                Bb4'' Db5'' F'' Ab4''~ Ab'' F5'' A4'' Eb5+F'' | Bb4+D5+F+Bb'. C+D+F+Bb''~ C+D+F+Bb'' D+F'' C' |
                Bb4+D5+F+Bb'. C+D+F+Bb''~ C+D+F+Bb'' D+F'' C'' D+F'' | r'' Eb5'' Bb4+Bb5'' Eb'' Gb'' C+C6' Eb5'' |
                Bb4+Bb5'' Eb'' Gb'' C+C6''~ C5+C6'' Eb5'' Bb4+Bb5' | Db5+Fb+Db6' Db5+Fb+Db6' C5+Fb+C6' Bb4+Fb5+Bb' |
                Ab4+F5'' Db'' Eb'' Bb4+Gb5''~ Bb4+Gb5'' Bb4'' Ab+F5' | G4+F5'' Db'' Eb'' Gb4+F5''~ Gb4+F5'' C'' Gb4+Eb5'' F4+Db5''~ |
                F4+Db5'' Db'' F'' Ab'' Db+Db6' r' | Ab4+Ab5' Ab4+F5' Ab4+Ab5' Ab4+F5' | F5+Ab' F+Bb'' F+C6''~ F5+C6'' Bb5'' Ab'' F'' |
                Eb5'' F' Ab4+C5''~ Ab4+C5 | r'' Eb5'' Ab4+F5'' C'' Eb'' Ab4+F5' C'' | G4+Eb5' F'' G4+Bb''~ G+Bb |
                r'' Db5'' G4+F5'' Bb4'' Db5'' G4+F5' Ab4+C5''~ | Ab4+C5'' Eb'' Ab4+F5'' C'' Eb'' Ab4+F5' Ab4+C5''~ |
                Ab4+C5'' Eb'' Ab4+F5'' C'' Eb'' Ab4+F5' Eb'' | Ab4+Ab5' Ab4+F5' Ab4+Ab5' Ab4+F5' |
                F5+Ab' F+Bb'' F+C6''~ F5+C6'' Bb5'' Ab'' F'' | Ab5' F' Eb'' Ab' Ab4+C5''~ |
                Ab4+C5'' Eb'' Ab4+F5'' C'' Eb'' Ab4+F5' F4+Ab''~ | F4+Ab'' Bb'' F+Ab' Fb+Ab' Fb+Bb'' Eb+Ab''~ |
                Eb4+Ab'' Bb'' Eb+C5'' Ab4'' Bb'' Eb+C5' D4+Ab''~ | D4+Ab'' Bb'' D+C5'' Ab4'' r'' Db+Bb' Eb'' |
                C4+Ab' G+Db5+Eb' Ab4+C5+Eb+Ab'
                """,
            left: """
                Eb2+Eb3' | Ab2+Ab3' Eb+Ab+C4' Eb3+Ab+C4' A2+A3' | Bb2+Bb3' Eb+G+Db4' Eb3+G+Db4' Eb2+Eb3' |
                Ab2+Ab3' Eb+Ab+C4' Eb3+Ab+C4' A2+A3' | Bb2+Bb3' Eb+G+Db4' Eb3+G+Db4' Eb2+Eb3' | Fb2+Fb3 Eb2+Eb3' Eb2+Eb3' |
                Fb2+Fb3 Eb2+Eb3' r' | r'' Ab2'' Cb3'' Ab'' r'' Ab'' Cb4'' Ab'' | Ab3' r' Ab4' r' |
                D4+F+Ab+B' D+F+Ab+B' D+F+Ab+B' D+F+Ab+B' | Eb4+Ab+C5' Eb4+Ab+C5' Eb4+Ab+C5' Eb4+Ab+C5' |
                Fb4+Ab+Cb5' Fb4+Ab+Cb5' Eb4+Ab+C5' Eb4+Ab+C5' | Eb4+Ab+C5' Eb4+G+Db5' Ab4+C5' r' |
                D3+F+Ab+B' D+F+Ab+B' D+F+Ab+B' D+F+Ab+B' | Eb3+Ab+C4' Eb3+Ab+C4' Eb3+Ab+C4' Eb3+Ab+C4' |
                Fb3+Ab+Cb4' Fb3+Ab+Cb4' Eb3+Ab+C4' Eb3+Ab+C4' | Eb3+Ab+C4' Eb3+G+Db4' Ab3+C4' A2+A3' |
                Bb2+Bb3' Eb+G+Db4' Eb2+Eb3' Eb+G+Db4' | Bb2+Bb3' Eb+G+Db4' Eb2+Eb3' G2+G3' | Ab2+Ab3' Eb+Ab+C4' Eb2+Eb3' Eb+Ab+C4' |
                Ab2+Ab3' Eb+Ab+C4' Ab2+Ab3' A2+A3' | Bb2+Bb3' Eb+G+Db4' Eb2+Eb3' Eb+G+Db4' | Bb2+Bb3' Eb+G+Db4' Bb2+Bb3' B2+B3' |
                C3+C4' Eb3+Ab+C4' Eb2+Eb3' Eb+Ab+C4' | Ab2+Ab3' Eb+Ab+C4' Ab2+Ab3' A2+A3' | Bb2+Bb3' Eb+G+Db4' Eb2+Eb3' Eb+G+Db4' |
                Bb2+Bb3' Eb+G+Db4' Eb2+Eb3' G2+G3' | Ab2+Ab3' Eb+Ab+C4' Eb2+Eb3' Eb+Ab+C4' | Ab2+Ab3' Ab2+Ab3' G2+G3' Gb2+Gb3' |
                F2+F3' F2+F3' A2+A3' A2+A3' | Bb2+Bb3' F+Bb+Db4' F3+Bb+Db4' F3+Bb+Db4' | Bb2+F3+Bb' Bb2+F3+Bb' Eb2+Eb3' G2+G3' |
                Ab2+Ab3' Ab+C4+Eb' Ab3+C4+Eb' Eb2+Eb3' | Ab2+Ab3' Eb+Ab+C4' Eb3+Ab+C4' A2+A3' |
                Bb2+Bb3' Eb+G+Db4' Eb3+G+Db4' Eb2+Eb3' | Ab2+Ab3' Eb+Ab+C4' Eb3+Ab+C4' A2+A3' |
                Bb2+Bb3' Eb+G+Db4' Eb3+G+Db4' Eb2+Eb3' | Fb2+Fb3 Eb2+Eb3' Eb2+Eb3' | Fb2+Fb3 Eb2+Eb3' r' |
                r'' Ab2'' Cb3'' Ab'' r'' Ab'' Cb4'' Ab'' | Ab3' r' Ab4' r' | D4+F+Ab+B' D+F+Ab+B' D+F+Ab+B' D+F+Ab+B' |
                Eb4+Ab+C5' Eb4+Ab+C5' Eb4+Ab+C5' Eb4+Ab+C5' | Fb4+Ab+Cb5' Fb4+Ab+Cb5' Eb4+Ab+C5' Eb4+Ab+C5' |
                Eb4+Ab+C5' Eb4+G+Db5' Ab4+C5' r' | D3+F+Ab+B' D+F+Ab+B' D+F+Ab+B' D+F+Ab+B' |
                Eb3+Ab+C4' Eb3+Ab+C4' Eb3+Ab+C4' Eb3+Ab+C4' | Fb3+Ab+Cb4' Fb3+Ab+Cb4' Eb3+Ab+C4' Eb3+Ab+C4' |
                Eb3+Ab+C4' Eb3+G+Db4' Ab3+C4' r' | Eb2+Eb3' Ab+C4+Gb' Gb2+Gb3' Ab+C4+Gb' | F2+F3' Ab+C4+Gb' Eb2+Eb3' C2+C3' |
                Db2+Db3' Ab+Db4+F' Ab2+Ab3' Ab+Db4+F' | F2+F3' Ab+Db4+F' Db2+Db3' D2+D3' | Eb2+Eb3' Ab+C4+Gb' Gb2+Gb3' Ab+C4+Gb' |
                F2+F3' Ab+C4+Gb' Eb2+Eb3' C2+C3' | Db2+Db3' Ab+Db4+F' Ab2+Ab3' Ab+Db4+F' | F2+F3' Ab+Db4+F' Db2+Db3' C2+C3' |
                Bb1+Bb2' Bb3+D4+Ab' D2+D3' Bb+D4+Ab' | F2+F3' Bb+D4+Ab' Bb2+Bb3' Bb+D4+Ab' | Eb2+Eb3' Bb+Eb4+Gb' Gb2+Gb3' Bb+Eb4+Gb' |
                Eb2+Eb3' Bb+Eb4+Gb' Gb2+Gb3' Bb+Eb4+Gb' | G3'' Bb' Db4'' Fb'' Db'' Bb3'' G'' | Ab2+Ab3' Ab+Db4+F' Bb2' Ab3+Bb+D4' |
                Eb3+Bb+Db4' Eb3+Bb+Db4' Ab3+C4' Ab3+C4' | Db3+Db4' Ab2+Ab3' Db2+Db3' C+C4' | Db3+Db4' Ab3+Db4+F' Ab3+Db4+F' C3+C4' |
                Db3+Db4' Ab3+Db4+F' Bb2+Bb3' B2+B3' | C3+C4' Ab3+C4+Eb' Ab3+C4+Eb' Eb2+Eb3' | Ab2+Ab3' Eb+Ab+C4' Eb2+Eb3' A2+A3' |
                Bb2+Bb3' Eb+G+Db4' Eb2+Eb3' A2+A3' | Bb2+Bb3' Eb+G+Db4' Eb2+Eb3' G2+G3' | Ab2+Ab3' Eb+Ab+C4' Eb2+Eb3' Eb+Ab+C4' |
                Ab2+Ab3' Eb+Ab+C4' Bb2+Bb3' C+C4' | Db3+Db4' Ab3+Db4+F' Ab3+Db4+F' C3+C4' | Db3+Db4' Ab3+Db4+F' Bb2+Bb3' B2+B3' |
                C3+C4' Ab3+C4+Eb' Ab3+C4+Eb' Eb2+Eb3' | Ab2+Ab3' Eb+Ab+C4' Eb2+Eb3' Eb+Ab+C4' | Db2+Db3' Db2+Db3' Bb1+Bb2' D+D3' |
                Eb2+Eb3' Eb+Ab+C4' Eb2+Eb3' E2+E3' | F2+F3' F2+F3' G2+G3' G2+G3' | Ab2+Ab3' Eb2+Eb3' Ab1+Ab2'
                """,
            leftLower: """
                s | s | s | s | s | s | s | Ab1' r' Ab2' r' | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s |
                s | s | s | s | s | s | s | s | s | s | s | s | s | Ab1' r' Ab2' r' | s | s | s | s | s | s | s | s | s | s | s | s |
                s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s | s
                """),
    ]
}
