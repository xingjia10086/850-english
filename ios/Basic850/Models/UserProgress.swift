import Foundation

struct WordProgress: Codable, Hashable {
    var masteryState: Int
    var bookmarked: Bool
    var ease: Double
    var intervalDays: Double
    var dueAt: Date?
    var reps: Int
    var lapses: Int
    var correctCount: Int
    var wrongCount: Int
    var lastReviewedAt: Date?

    static let fresh = WordProgress(
        masteryState: 0,
        bookmarked: false,
        ease: 2.5,
        intervalDays: 0,
        dueAt: nil,
        reps: 0,
        lapses: 0,
        correctCount: 0,
        wrongCount: 0,
        lastReviewedAt: nil
    )

    var isWeak: Bool {
        wrongCount > 0 && wrongCount >= correctCount
    }

    init(
        masteryState: Int,
        bookmarked: Bool,
        ease: Double,
        intervalDays: Double,
        dueAt: Date?,
        reps: Int,
        lapses: Int,
        correctCount: Int,
        wrongCount: Int,
        lastReviewedAt: Date?
    ) {
        self.masteryState = masteryState
        self.bookmarked = bookmarked
        self.ease = ease
        self.intervalDays = intervalDays
        self.dueAt = dueAt
        self.reps = reps
        self.lapses = lapses
        self.correctCount = correctCount
        self.wrongCount = wrongCount
        self.lastReviewedAt = lastReviewedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        masteryState = try container.decodeIfPresent(Int.self, forKey: .masteryState) ?? 0
        bookmarked = try container.decodeIfPresent(Bool.self, forKey: .bookmarked) ?? false
        ease = try container.decodeIfPresent(Double.self, forKey: .ease) ?? 2.5
        intervalDays = try container.decodeIfPresent(Double.self, forKey: .intervalDays) ?? 0
        dueAt = try container.decodeIfPresent(Date.self, forKey: .dueAt)
        reps = try container.decodeIfPresent(Int.self, forKey: .reps) ?? 0
        lapses = try container.decodeIfPresent(Int.self, forKey: .lapses) ?? 0
        correctCount = try container.decodeIfPresent(Int.self, forKey: .correctCount) ?? 0
        wrongCount = try container.decodeIfPresent(Int.self, forKey: .wrongCount) ?? 0
        lastReviewedAt = try container.decodeIfPresent(Date.self, forKey: .lastReviewedAt)
    }
}

struct UserStats: Codable, Hashable {
    var streak: Int
    var lastActiveTime: Date
    var xp: Int
    var goldCoins: Int
    var lastCompletedLevel: Int
    var hasSeenOnboarding: Bool
    var dailyGoal: Int
    var reviewsDoneToday: Int
    var lessonsDoneToday: Int
    var todayStamp: String

    static let initial = UserStats(
        streak: 1,
        lastActiveTime: Date(),
        xp: 0,
        goldCoins: 50,
        lastCompletedLevel: 0,
        hasSeenOnboarding: false,
        dailyGoal: 12,
        reviewsDoneToday: 0,
        lessonsDoneToday: 0,
        todayStamp: UserStats.stamp(for: Date())
    )

    static func stamp(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    init(
        streak: Int,
        lastActiveTime: Date,
        xp: Int,
        goldCoins: Int,
        lastCompletedLevel: Int,
        hasSeenOnboarding: Bool,
        dailyGoal: Int,
        reviewsDoneToday: Int,
        lessonsDoneToday: Int,
        todayStamp: String
    ) {
        self.streak = streak
        self.lastActiveTime = lastActiveTime
        self.xp = xp
        self.goldCoins = goldCoins
        self.lastCompletedLevel = lastCompletedLevel
        self.hasSeenOnboarding = hasSeenOnboarding
        self.dailyGoal = dailyGoal
        self.reviewsDoneToday = reviewsDoneToday
        self.lessonsDoneToday = lessonsDoneToday
        self.todayStamp = todayStamp
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        streak = try container.decodeIfPresent(Int.self, forKey: .streak) ?? 1
        lastActiveTime = try container.decodeIfPresent(Date.self, forKey: .lastActiveTime) ?? Date()
        xp = try container.decodeIfPresent(Int.self, forKey: .xp) ?? 0
        goldCoins = try container.decodeIfPresent(Int.self, forKey: .goldCoins) ?? 50
        lastCompletedLevel = try container.decodeIfPresent(Int.self, forKey: .lastCompletedLevel) ?? 0
        hasSeenOnboarding = try container.decodeIfPresent(Bool.self, forKey: .hasSeenOnboarding) ?? false
        dailyGoal = try container.decodeIfPresent(Int.self, forKey: .dailyGoal) ?? 12
        reviewsDoneToday = try container.decodeIfPresent(Int.self, forKey: .reviewsDoneToday) ?? 0
        lessonsDoneToday = try container.decodeIfPresent(Int.self, forKey: .lessonsDoneToday) ?? 0
        todayStamp = try container.decodeIfPresent(String.self, forKey: .todayStamp) ?? UserStats.stamp(for: Date())
    }
}

struct PersistedState: Codable {
    var stats: UserStats
    var wordProgress: [Int: WordProgress]
    var chatMessages: [ChatMessage]
}

enum ReviewGrade: String, CaseIterable, Identifiable {
    case again
    case hard
    case good
    case easy

    var id: String { rawValue }

    var title: String {
        switch self {
        case .again: return "忘了"
        case .hard: return "吃力"
        case .good: return "记得"
        case .easy: return "很熟"
        }
    }
}

enum StudyMode: String, Identifiable {
    case dailyReview
    case weakWords
    case flashcards

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dailyReview: return "今日复习"
        case .weakWords: return "错词加练"
        case .flashcards: return "闪卡记忆"
        }
    }
}
