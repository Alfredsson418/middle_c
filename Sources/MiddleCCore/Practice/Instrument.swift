/// What's being practised on. Each instrument has its own modes, daily session and progress; the days practised are shared.
public enum Instrument: String, CaseIterable, Codable, Sendable, Identifiable {
    case piano, drums

    public var id: Self { self }

    public var title: String {
        switch self {
        case .piano: "Piano"
        case .drums: "Finger Drumming"
        }
    }

    /// The instrument a mode belongs to, by its id. Songs count as the piano's.
    public init(mode: String) {
        self = [DrumSettings.padsMode, DrumSettings.groovesMode].contains(mode) ? .drums : .piano
    }
}
