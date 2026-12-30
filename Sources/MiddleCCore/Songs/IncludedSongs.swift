/// The songs in the app. The tunes are traditional, or by composers who died long enough ago. In these and in `mediumSongs` the
/// left hands are our own, and some tunes are in easier keys than they were written in, or shortened. They’re long enough to
/// settle into: a verse that comes again has another left hand, or the tune changes hands or becomes a round.
extension IncludedSong {
    public static let all = easySongs + mediumSongs + mediumPieces + hardPieces + furtherPieces

    static let easySongs: [IncludedSong] = [
        IncludedSong("clair", "Au clair de la lune", "French traditional", .easy, bpm: 104,
            right: """
                C4 C C D | E4- D- | C4 E D D | C4-. r | C4 C C D | E4- D- | C4 E D D | C4-. r | D4 D D D | A3- A- | D4 C B3 A |
                G3-. r | C4 C C D | E4- D- | C4 E D D | C4-. r | C4 C C D | E4- D- | C4 E D D | C4-. r | C4 C C D | E4- D- |
                C4 E D D | C4-. r | D4 D D D | A3- A- | D4 C B3 A | G3-. r | C4 C C D | E4- D- | C4 E D D | C4-. r
                """,
            left: """
                C3= | C3- G2- | C3- G2- | C3-. r | C3= | C3- G2- | C3- G2- | C3-. r | G2= | F3- F- | D3- D- | G2-. r | C3= | C3- G2- |
                C3- G2- | C3-. r | C3 E G E | C3 E G2 B | C3 E G2 B | C3 G C r | C3 E G E | C3 E G2 B | C3 E G2 B | C3 G C r |
                G2 B D3 B2 | F3 C F C | D3 F D F | G2 B D3 r | C3 E G E | C3 E G2 B | C3 E G2 B | C3 G C r
                """),
        IncludedSong("row-2", "Row, Row, Row Your Boat", "Traditional", .easy, 6, 8, bpm: 150,
            right: """
                C4. C. | C4 D' E. | E4 D' E F' | G4-. | C5' C' C' G4' G' G' | E4' E' E' C' C' C' | G4 F' E D' | C4-. | E4-. | E4-. |
                G4-. | E4-. | E4-. | G4-. | F4-. | E4-. | C4. C. | C4 D' E. | E4 D' E F' | G4-. | C5' C' C' G4' G' G' |
                E4' E' E' C' C' C' | G4 F' E D' | C4-. | E4-. | C4-.
                """,
            left: """
                C3-. | C3-. | C3-. | C3. E. | C3-. | C3-. | G2-. | C3-. | C3. C. | C3 D' E. | E3 D' E F' | G3-. |
                C4' C' C' G3' G' G' | E3' E' E' C' C' C' | G3 F' E D' | C3-. | C3-. | C3-. | C3. C. | C3 D' E. | E3 D' E F' | G3-. |
                C4' C' C' G3' G' G' | E3' E' E' C' C' C' | G3 F' E D' | C3-.
                """),
        IncludedSong("frere-2", "Frère Jacques", "Traditional", .easy, bpm: 100,
            right: """
                C4 D E C | C4 D E C | E4 F G- | E4 F G- | G4' A' G' F' E C | G4' A' G' F' E C | C4 G3 C4- | C4 G3 C4- | E4= | E4= |
                G4- E- | G4- E- | E4= | E4= | E4 D E- | E4 D E- | C4 D E C | C4 D E C | E4 F G- | E4 F G- | G4' A' G' F' E C |
                G4' A' G' F' E C | C4 G3 C4- | C4 G3 C4- | E4 D E- | E4 D C-
                """,
            left: """
                C3= | C3= | C3- E- | C3- E- | C3= | C3= | C3 G2 C3- | C3 G2 C3- | C3 D E C | C3 D E C | E3 F G- | E3 F G- |
                G3' A' G' F' E C | G3' A' G' F' E C | C3 G2 C3- | C3 G2 C3- | C3= | C3= | C3 D E C | C3 D E C | E3 F G- | E3 F G- |
                G3' A' G' F' E C | G3' A' G' F' E C | C3 G2 C3- | C3 G2 C3-
                """),
        IncludedSong("twinkle-2", "Twinkle, Twinkle, Little Star", "Traditional", .easy, bpm: 100,
            right: """
                C4 C G G | A4 A G- | F4 F E E | D4 D C- | G4 G F F | E4 E D- | G4 G F F | E4 E D- | C4 C G G | A4 A G- | F4 F E E |
                D4 D C- | E4= | F4- E- | A4- G- | F4- E- | E4- A- | G4- D- | E4- A- | G4- D- | E4= | F4- E- | A4- G- | F4- E- |
                C4' C' C' C' G' G' G' G' | A4' A' A' A' G- | F4' F' F' F' E' E' E' E' | D4' D' D' D' C- | G4' G' G' G' F' F' F' F' |
                E4' E' E' E' D- | G4' G' G' G' F' F' F' F' | E4' E' E' E' D- | C4' C' C' C' G' G' G' G' | A4' A' A' A' G- |
                F4' F' F' F' E' E' E' E' | D4' D' D' D' C-
                """,
            left: """
                C3= | F3- C- | F3- C- | G2- C3- | C3- F- | C3- G2- | C3- F- | C3- G2- | C3= | F3- C- | F3- C- | G2- C3- | C3 C G G |
                A3 A G- | F3 F E E | D3 D C- | G3 G F F | E3 E D- | G3 G F F | E3 E D- | C3 C G G | A3 A G- | F3 F E E | D3 D C- |
                C3- E- | F3- E- | D3- C- | G2- C3- | E3- D- | C3- G2- | E3- D- | C3- G2- | C3- E- | F3- E- | D3- C- | G2- C3-
                """),
        IncludedSong("joy-2", "Ode to Joy", "Ludwig van Beethoven", .easy, bpm: 112,
            right: """
                E4 E F G | G4 F E D | C4 C D E | E4. D' D- | E4 E F G | G4 F E D | C4 C D E | D4. C' C- | D4 D E C | D4 E' F' E C |
                D4 E' F' E D | C4 D G3- | E4 E F G | G4 F E D | C4 C D E | D4. C' C- | E5 E F G | G5 F E D | C5 C D E | E5. D' D- |
                E5 E F G | G5 F E D | C5 C D E | D5. C' C- | D5 D E C | D5 E' F' E C | D5 E' F' E D | C5 D G4- | E5 E F G | G5 F E D |
                C5 C D E | D5. C' C-
                """,
            left: """
                C3= | G2= | C3= | C3- G2- | C3= | G2= | C3= | G2- C3- | G2- C3- | G2- C3- | G2- B- | A2- G- | C3= | G2= | C3= |
                G2- C3- | C3 G E G | B2 G3 D G | C3 G E G | C3 E G2 G | C3 G E G | B2 G3 D G | C3 G E G | G2 B C3- | G2 B C3 E |
                G2 B C3 E | G2 B E3 G#2 | A2 C3 G2- | C3 G E G | B2 G3 D G | C3 G E G | G2 B C3-
                """),
        IncludedSong("saints", "When the Saints Go Marching In", "American traditional", .easy, bpm: 152,
            right: """
                C4 E F | G4=~ | G4 C E F | G4=~ | G4 C E F | G4- E- | C4- E- | D4=~ | D4 E E D | C4-. C | E4- G G | F4=~ | F4 r E F |
                G4- E- | C4- D- | C4 C E F | G4=~ | G4 C E F | G4=~ | G4 C E F | G4- E- | C4- E- | D4=~ | D4 E E D | C4-. C |
                E4- G G | F4=~ | F4 r E F | G4- E- | C4- D- | C4
                """,
            left: """
                r | C3- G- | C3- G- | C3- G- | C3- G- | C3- G- | A2- C3- | G2- D3- | G2- B- | C3- G- | C3- Bb- | F3- C- | F3- A- |
                C3- G- | G2- B- | C3= | C3 E+G C E+G | C3 E+G C E+G | C3 E+G C E+G | C3 E+G C E+G | C3 E+G C E+G | A2 C3+E A2 C3+E |
                G2 D3+F G2 D3+F | G2 D3+F G2 B+D3 | C3 E+G C E+G | C3 E+Bb C E+Bb | F3 A+C4 F3 A+C4 | F3 A+C4 F3 A+C4 | C3 E+G C E+G |
                G2 D3+F G2 D3+F | C3
                """),
        IncludedSong("yankee", "Yankee Doodle", "American traditional", .easy, bpm: 160,
            right: """
                C5 C D E | C5 E D- | C5 C D E | C5- B4- | C5 C D E | F5 E D C | B4 G A B | C5- C- | A4. B' A G | A4 B C5- |
                G4. A' G F | E4- G- | A4. B' A G | A4 B C5 A4 | G4 C5 B4 D5 | C5- C- | C5 C D E | C5 E D- | C5 C D E | C5- B4- |
                C5 C D E | F5 E D C | B4 G A B | C5- C- | A4. B' A G | A4 B C5- | G4. A' G F | E4- G- | A4. B' A G | A4 B C5 A4 |
                G4 C5 B4 D5 | C5- C-
                """,
            left: """
                C3- E- | C3- G2- | C3- E- | C3- G2- | C3- E- | F3- D- | G2- B- | C3- C- | F3- A- | F3- A- | C3- E- | C3- E- | F3- A- |
                F3- A- | G2- B- | C3- C- | C3 G E G | C3 G G2 B | C3 G E G | C3 G G2 B | C3 G E G | F3 A D A | G2 D3 G D | C3 G C- |
                F3 A F A | F3 A F A | C3 G E G | C3 G E G | F3 A F A | F3 A F A | G2 D3 F D | C3 G C-
                """),
        IncludedSong("birthday-2", "Happy Birthday to You", "Patty and Mildred J. Hill", .easy, 3, 4, bpm: 96,
            right: """
                G4'. G'' | A4 G C5 | B4- G'. G'' | A4 G D5 | C5- G4'. G'' | G5 E C | B4 A F5'. F'' | E5 C D | C5- G4'. G'' | A4 G C5 |
                B4- G'. G'' | A4 G D5 | C5- G4'. G'' | G5 E C | B4 A F5'. F'' | E5 C D | C5-
                """,
            left: """
                r | C3-. | G2-. | G2-. | C3-. | C3-. | F3-. | C3- G2 | C3- r | C3 E G | G2 B D3 | G2 B D3 | C3 E G | C3 E G |
                F3 A C4 | C3 E G2 | C3-
                """),
        IncludedSong("clementine-2", "Oh My Darling, Clementine", "American traditional", .easy, fifths: -1, 3, 4, bpm: 108,
            right: """
                F4'. F'' | F4 C A'. A'' | A4 F F'. A'' | C5 C Bb4'. A'' | G4- G'. A'' | Bb4 Bb A'. G'' | A4 F F'. A'' | G4 C E'. G'' |
                F4- F'. F'' | F4 C A'. A'' | A4 F F'. A'' | C5 C Bb4'. A'' | G4- G'. A'' | Bb4 Bb A'. G'' | A4 F F'. A'' |
                G4 C E'. G'' | F4- F'. F'' | F4 C A'. A'' | A4 F F'. A'' | C5 C Bb4'. A'' | G4- G'. A'' | Bb4 Bb A'. G'' |
                A4 F F'. A'' | G4 C E'. G'' | F4-
                """,
            left: """
                r | F3-. | F3-. | F3-. | C3-. | C3-. | F3-. | C3-. | F3- r | F3 A C4 | F3 A C4 | F3 A C4 | C3 E Bb | C3 E Bb |
                F3 A C4 | C3 E Bb | F3- r | F3 A A | F3 A A | F3 A A | C3 E+Bb E+Bb | C3 E+Bb E+Bb | F3 A A | C3 E+Bb E+Bb | F3-
                """),
        IncludedSong("largo", "Largo (From the New World)", "Antonín Dvořák", .easy, bpm: 66,
            right: """
                E4. G' G- | E4. D' C- | D4. E' G. E' | D4= | E4. G' G- | E4. D' C- | D4 E D. C' | C4= | A4. C5' C- | B4 G A- |
                A4 C5 B4 G | A4= | A4. C5' C- | B4 G A- | A4 C5 B4 G | A4= | E4. G' G- | E4. D' C- | D4. E' G. E' | D4= | E4. G' G- |
                E4. D' C- | D4 E D. C' | C4= | E4. D' C- | D4 E G. A' | C5=~ | C5=
                """,
            left: """
                C3- G- | C3- E- | G2- B- | G2- D3- | C3- G- | C3- E- | G2- B- | C3= | F3- F- | G3- F- | F3- G- | D3= | F3- F- |
                G3- F- | F3- G- | G2= | C3 G E G | A2 E3 C E | G2 D3 B2 D3 | G2 D3 B2 D3 | C3 G E G | A2 E3 C E | G2 D3 B2 D3 |
                C3 G C- | A2- F- | F2- G- | C3 G E G | C3=
                """),
        IncludedSong("jingle-2", "Jingle Bells", "James Pierpont", .easy, bpm: 160,
            right: """
                G3 E4 D C | G3-. G' G' | G3 E4 D C | A3-. r | A3 F4 E D | B3-. r | G4 G F D | E4-. r | G3 E4 D C | G3-. r |
                G3 E4 D C | A3-. A | A3 F4 E D | G4 G G G | A4 G F D | C4-. r | E4 E E- | E4 E E- | E4 G C. D' | E4= | F4 F F. F' |
                F4 E E E' E' | E4 D D E | D4- G- | E4 E E- | E4 E E- | E4 G C. D' | E4= | F4 F F. F' | F4 E E E' E' | G4 G F D | C4=
                """,
            left: """
                C3- E- | C3- E- | C3- E- | F3- C- | F3- D- | G2- D3- | G2- B- | C3- E- | C3- E- | C3- E- | C3- E- | F3- C- | F3- D- |
                G2- B- | D3- G2- | C3- G2- | C3- G- | C3- G- | C3- G- | C3- G- | F3- A- | C3- G- | D3- A- | G3- G2- | C3- G- |
                C3- G- | C3- G- | C3- G- | F3- A- | C3- G- | G2- B- | C3=
                """),
        IncludedSong("grace-2", "Amazing Grace", "American traditional", .easy, fifths: 1, 3, 4, bpm: 88,
            right: """
                D4 | G4- B' G' | B4- A | G4- E | D4- D | G4- B' G' | B4- A | D5-.~ | D5- B4 | D5. B4' D5' B4' | G4- D | E4. G' G' E' |
                D4- D | G4- B' G' | B4- A | G4-.~ | G4- D | G4- B' G' | B4- A | G4- E | D4- D | G4- B' G' | B4- A | D5-.~ | D5- B4 |
                D5. B4' D5' B4' | G4- D | E4. G' G' E' | D4- D | G4- B' G' | B4- A | G4-.~ | G4-
                """,
            left: """
                r | G2+D3-. | G2+D3-. | C3+G-. | G2+D3-. | G2+D3-. | G2+D3-. | D3+A-. | D3+A-. | G2+D3-. | G2+D3-. | C3+G-. |
                G2+D3-. | G2+D3-. | D3+A-. | G2+D3-.~ | G2+D3- r | G2 D3 B | G2 D3 B | C3 G C4 | G2 D3 B | G2 D3 B | G2 D3 B |
                D3 A D4 | D3 A D4 | G2 D3 B | G2 D3 B | C3 G C4 | G2 D3 B | G2 D3 B | D3 A D4 | G2 D3 B | G2+D3-
                """),
    ]
}
