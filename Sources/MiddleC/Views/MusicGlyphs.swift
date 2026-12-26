import CoreText
import SwiftUI

/// Music glyphs taken as vector outlines from Apple Symbols, a font that ships with every Mac.
///
/// Outlines rather than `Text`, so each glyph's exact bounding box can be mapped onto staff positions:
/// text layout would add line-height and baseline offsets that differ per font.
enum MusicGlyph: UInt32, CaseIterable {
    case trebleClef = 0x1D11E
    case bassClef = 0x1D122
    case sharp = 0x266F
    case flat = 0x266D
    case natural = 0x266E

    private static let outlines: [MusicGlyph: Path] = {
        let font = CTFontCreateWithName("Apple Symbols" as CFString, 100, nil)
        var result: [MusicGlyph: Path] = [:]
        for glyph in MusicGlyph.allCases {
            var utf16 = Array(String(UnicodeScalar(glyph.rawValue)!).utf16)
            var ids = [CGGlyph](repeating: 0, count: utf16.count)
            guard CTFontGetGlyphsForCharacters(font, &utf16, &ids, utf16.count),
                  let cgPath = CTFontCreatePathForGlyph(font, ids[0], nil) else { continue }
            // Font space is y-up. Flip to SwiftUI's y-down and move the bounding box to the origin.
            let flipped = Path(cgPath).applying(CGAffineTransform(scaleX: 1, y: -1))
            let box = flipped.boundingRect
            result[glyph] = flipped.applying(CGAffineTransform(translationX: -box.minX, y: -box.minY))
        }
        return result
    }()

    /// The outline scaled to `height`, with its top-left at `origin`. Width follows the aspect ratio.
    func path(height: CGFloat, origin: CGPoint) -> Path {
        guard let outline = Self.outlines[self] else { return Path() }
        let scale = height / outline.boundingRect.height
        return outline.applying(
            CGAffineTransform(scaleX: scale, y: scale).concatenating(.init(translationX: origin.x, y: origin.y))
        )
    }

    func width(forHeight height: CGFloat) -> CGFloat {
        guard let box = Self.outlines[self]?.boundingRect, box.height > 0 else { return 0 }
        return box.width * height / box.height
    }
}
