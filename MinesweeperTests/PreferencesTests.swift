import Foundation
import Testing
@testable import Minesweeper

@Suite(.serialized)
final class PreferencesTests {
    private static let suiteName = "MinesweeperTests"
    private let defaults: UserDefaults
    private let preferences: Preferences

    init() {
        defaults = UserDefaults(suiteName: Self.suiteName)!
        defaults.removePersistentDomain(forName: Self.suiteName)
        preferences = Preferences(defaults: defaults)
    }

    deinit {
        defaults.removePersistentDomain(forName: Self.suiteName)
    }

    @Test func defaultsToBeginner() {
        #expect(preferences.difficulty == .beginner)
    }

    @Test func storedDifficultyRoundTrips() {
        preferences.difficulty = .expert

        #expect(preferences.difficulty == .expert)
    }

    @Test func invalidStoredDifficultyIsNormalized() throws {
        let invalid = Difficulty(rows: 500, columns: 2, mines: 99_999)
        defaults.set(try JSONEncoder().encode(invalid), forKey: "difficulty")

        #expect(preferences.difficulty == .custom(rows: 24, columns: 9, mines: 184))
    }

    @Test func recordsOnlyImprovedTimes() {
        let results = [
            preferences.recordTime(50, for: .beginner),
            preferences.recordTime(60, for: .beginner),
            preferences.recordTime(50, for: .beginner),
            preferences.recordTime(40, for: .beginner),
        ]

        #expect(results == [true, false, false, true])
        #expect(preferences.bestTime(for: .beginner) == 40)
        #expect(preferences.bestTime(for: .expert) == nil)
    }

    @Test func customTimesAreNotRecorded() {
        #expect(!preferences.recordTime(1, for: .custom))
        #expect(preferences.bestTime(for: .custom) == nil)
    }

    @Test func resetClearsBestTimes() {
        _ = preferences.recordTime(10, for: .expert)

        preferences.resetBestTimes()

        #expect(preferences.bestTime(for: .expert) == nil)
    }
}
