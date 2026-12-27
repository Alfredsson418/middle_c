import Foundation
import MiddleCCore
import Observation

/// Practice settings, saved as JSON in UserDefaults on every change. Preferences belong in UserDefaults
/// (the macOS norm); stats get their own file in milestone 5.
@MainActor
@Observable
final class SettingsStore {
    var value: PracticeSettings {
        didSet { if value != oldValue, isSaved { save() } }
    }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let isSaved: Bool
    private static let key = "practiceSettings"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        isSaved = true
        if let data = defaults.data(forKey: Self.key),
           let decoded = try? JSONDecoder().decode(PracticeSettings.self, from: data) {
            value = decoded
        } else {
            value = PracticeSettings()
        }
    }

    /// A copy to change freely, for practice with a setup of its own.
    init(unsaved value: PracticeSettings) {
        defaults = .standard
        isSaved = false
        self.value = value
    }

    private func save() {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: Self.key)
        }
    }
}
