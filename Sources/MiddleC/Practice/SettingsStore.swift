import Foundation
import MiddleCCore
import Observation

/// Practice settings, saved as JSON in UserDefaults on every change. Preferences belong in UserDefaults
/// (the macOS norm); stats get their own file in milestone 5.
@MainActor
@Observable
final class SettingsStore {
    var value: PracticeSettings {
        didSet { if value != oldValue { save() } }
    }

    @ObservationIgnored private let defaults: UserDefaults
    private static let key = "practiceSettings"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.key),
           let decoded = try? JSONDecoder().decode(PracticeSettings.self, from: data) {
            value = decoded
        } else {
            value = PracticeSettings()
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: Self.key)
        }
    }
}
