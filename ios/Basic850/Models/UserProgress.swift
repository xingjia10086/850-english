import Foundation

struct WordProgress: Codable, Hashable {
    var masteryState: Int
    var bookmarked: Bool

    static let fresh = WordProgress(masteryState: 0, bookmarked: false)
}

struct UserStats: Codable, Hashable {
    var streak: Int
    var lastActiveTime: Date
    var xp: Int
    var goldCoins: Int
    var lastCompletedLevel: Int
    var hasSeenOnboarding: Bool

    static let initial = UserStats(
        streak: 1,
        lastActiveTime: Date(),
        xp: 0,
        goldCoins: 50,
        lastCompletedLevel: 0,
        hasSeenOnboarding: false
    )
}

struct PersistedState: Codable {
    var stats: UserStats
    var wordProgress: [Int: WordProgress]
    var chatMessages: [ChatMessage]
}
