import Foundation

/// The statistics as files other apps can read. Column names and numbers are the same in every language.
public enum StatsExport: CaseIterable, Sendable {
    /// A row per day and mode.
    case days
    /// A row per note, chord, scale…
    case items
    /// Everything, in the format of the app's own file.
    case everything

    public var fileExtension: String { self == .everything ? "json" : "csv" }

    public func data(from book: StatsBook) throws -> Data {
        switch self {
        case .days: Data(Self.dayTable(book).utf8)
        case .items: Data(Self.itemTable(book).utf8)
        case .everything: try JSONEncoder.stats.encode(book)
        }
    }

    static func dayTable(_ book: StatsBook) -> String {
        let rows = book.history.days.sorted { $0.key < $1.key }.flatMap { day, modes in
            modes.sorted { $0.key < $1.key }.map { mode, activity in
                // From before results, or times, were kept: empty rather than 0.
                [day, mode, activity.answers == 0 ? "" : "\(activity.answers)",
                 activity.judged == 0 ? "" : "\(activity.judged)", activity.judged == 0 ? "" : "\(activity.correct)",
                 activity.answers == 0 ? "" : number(activity.seconds / 60, places: 1)]
            }
        }
        return csv([["day", "mode", "answers", "answers_with_result", "correct", "minutes"]] + rows)
    }

    static func itemTable(_ book: StatsBook) -> String {
        let rows = book.entries.sorted { $0.key < $1.key }.map { key, stats in
            let mode = PracticeHistory.modeID(ofKey: key)
            return [mode, String(key.dropFirst(mode.count + 1)), "\(stats.attempts)", "\(stats.correct)",
                    stats.accuracy.map { number($0, places: 3) } ?? "",
                    stats.averageResponseTime.map { number($0, places: 3) } ?? "",
                    measureName(Mastery.Measure(mode: mode)),
                    stats.lastSeen.map { $0.formatted(.iso8601) } ?? ""]
        }
        return csv([["mode", "item", "answers", "correct", "accuracy", "average_seconds", "seconds_measure", "last_answered"]] + rows)
    }

    private static func measureName(_ measure: Mastery.Measure) -> String {
        switch measure {
        case .responseTime: "time_to_answer"
        case .beatDistance: "distance_from_beat"
        // Not seconds, but a share of the time between two notes.
        case .unevenness: "unevenness_share"
        case .none: ""
        }
    }

    /// Always with a point, whatever the Mac's region.
    private static func number(_ value: Double, places: Int) -> String { String(format: "%.\(places)f", value) }

    /// RFC 4180: CRLF, and quotes where a field needs them.
    static func csv(_ rows: [[String]]) -> String {
        rows.map { row in
            row.map { field in
                field.contains { ",\"\r\n".contains($0) } ? "\"\(field.replacingOccurrences(of: "\"", with: "\"\""))\"" : field
            }.joined(separator: ",") + "\r\n"
        }.joined()
    }
}
