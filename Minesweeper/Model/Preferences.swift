import Foundation

struct Preferences {
    private enum Key {
        static let difficulty = "difficulty"
        static let marksEnabled = "marksEnabled"
        static let bestTimes = "bestTimes"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var difficulty: Difficulty {
        get {
            defaults.data(forKey: Key.difficulty)
                .flatMap { try? JSONDecoder().decode(Difficulty.self, from: $0) }?
                .normalized ?? .beginner
        }
        nonmutating set {
            defaults.set(try? JSONEncoder().encode(newValue), forKey: Key.difficulty)
        }
    }

    var marksEnabled: Bool {
        get { defaults.bool(forKey: Key.marksEnabled) }
        nonmutating set { defaults.set(newValue, forKey: Key.marksEnabled) }
    }

    func bestTime(for level: DifficultyLevel) -> Int? {
        bestTimes[level.rawValue]
    }

    func recordTime(_ seconds: Int, for level: DifficultyLevel) -> Bool {
        guard level != .custom else { return false }
        if let best = bestTime(for: level), best <= seconds { return false }
        var times = bestTimes
        times[level.rawValue] = seconds
        defaults.set(times, forKey: Key.bestTimes)
        return true
    }

    func resetBestTimes() {
        defaults.removeObject(forKey: Key.bestTimes)
    }

    private var bestTimes: [String: Int] {
        defaults.dictionary(forKey: Key.bestTimes) as? [String: Int] ?? [:]
    }
}
