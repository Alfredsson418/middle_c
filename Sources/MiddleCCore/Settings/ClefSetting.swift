/// Which staff to practise on. The grand staff mixes both clefs at random.
public enum ClefSetting: String, CaseIterable, Codable, Sendable {
    case treble
    case bass
    case grand

    public var clefs: [Clef] {
        switch self {
        case .treble: [.treble]
        case .bass: [.bass]
        case .grand: [.treble, .bass]
        }
    }

    public var title: String {
        switch self {
        case .treble: "Treble"
        case .bass: "Bass"
        case .grand: "Grand Staff"
        }
    }
}
