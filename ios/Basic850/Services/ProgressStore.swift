import Foundation

@MainActor
final class ProgressStore: ObservableObject {
    @Published private(set) var stats: UserStats
    @Published private(set) var wordProgress: [Int: WordProgress]
    @Published private(set) var chatMessages: [ChatMessage]

    private let fileURL: URL

    init(fileURL: URL? = nil) {
        let url = fileURL ?? Self.defaultURL()
        self.fileURL = url
        if let loaded = Self.load(from: url) {
            stats = loaded.stats
            wordProgress = loaded.wordProgress
            chatMessages = loaded.chatMessages
        } else {
            stats = .initial
            wordProgress = [:]
            chatMessages = []
            persist()
        }
        seedMissingWords()
        refreshTodayIfNeeded()
    }

    func progress(for wordID: Int) -> WordProgress {
        wordProgress[wordID] ?? .fresh
    }

    func toggleBookmark(wordID: Int) {
        var current = progress(for: wordID)
        current.bookmarked.toggle()
        wordProgress[wordID] = current
        persist()
    }

    func markOnboardingSeen() {
        stats.hasSeenOnboarding = true
        persist()
    }

    func recordLessonAnswer(wordID: Int, correct: Bool) {
        refreshTodayIfNeeded()
        let grade: ReviewGrade = correct ? .good : .again
        wordProgress[wordID] = ReviewScheduler.apply(grade, to: progress(for: wordID))
        persist()
    }

    func gradeReview(wordID: Int, grade: ReviewGrade) {
        refreshTodayIfNeeded()
        wordProgress[wordID] = ReviewScheduler.apply(grade, to: progress(for: wordID))
        stats.reviewsDoneToday += 1
        stats = updatedStreak(from: stats)
        persist()
    }

    func applyLessonReward(level: Int, passed: Bool, score: Int) -> (xp: Int, coins: Int) {
        refreshTodayIfNeeded()
        guard passed else { return (0, 0) }
        let xp = 100
        let coins = 25 + (score * 5)
        stats = updatedStreak(from: stats)
        stats.xp += xp
        stats.goldCoins += coins
        stats.lessonsDoneToday += 1
        if level > stats.lastCompletedLevel {
            stats.lastCompletedLevel = level
        }
        persist()
        return (xp, coins)
    }

    func appendChat(_ message: ChatMessage) {
        chatMessages.append(message)
        persist()
    }

    func resetChat(welcome: ChatMessage) {
        chatMessages = [welcome]
        persist()
    }

    func refreshTodayIfNeeded() {
        let stamp = UserStats.stamp(for: Date())
        guard stats.todayStamp != stamp else { return }
        stats.todayStamp = stamp
        stats.reviewsDoneToday = 0
        stats.lessonsDoneToday = 0
        persist()
    }

    func learnedTodayWords(maxLevel: Int, now: Date = Date()) -> [Word] {
        let stamp = UserStats.stamp(for: now)
        return WordCatalog.words.filter { word in
            guard word.levelIndex <= maxLevel else { return false }
            let state = progress(for: word.id)
            guard state.masteryState > 0, let last = state.lastReviewedAt else { return false }
            return UserStats.stamp(for: last) == stamp
        }
    }

    func reviewQueue(maxLevel: Int, now: Date = Date()) -> [Word] {
        let due = dueWords(maxLevel: maxLevel, now: now)
        if !due.isEmpty { return due }
        return learnedTodayWords(maxLevel: maxLevel, now: now).filter { progress(for: $0.id).reps <= 1 }
    }

    func dueWords(maxLevel: Int, now: Date = Date()) -> [Word] {
        WordCatalog.words.filter { word in
            word.levelIndex <= maxLevel && ReviewScheduler.isDue(progress(for: word.id), now: now)
        }
        .sorted { lhs, rhs in
            let left = progress(for: lhs.id)
            let right = progress(for: rhs.id)
            if left.lapses != right.lapses { return left.lapses > right.lapses }
            return (left.dueAt ?? .distantPast) < (right.dueAt ?? .distantPast)
        }
    }

    func weakWords(maxLevel: Int) -> [Word] {
        WordCatalog.words.filter { word in
            word.levelIndex <= maxLevel && progress(for: word.id).isWeak
        }
    }

    func learnedCount(maxLevel: Int) -> Int {
        WordCatalog.words.filter { word in
            word.levelIndex <= maxLevel && progress(for: word.id).masteryState > 0
        }.count
    }

    func masteredCount(maxLevel: Int) -> Int {
        WordCatalog.words.filter { word in
            word.levelIndex <= maxLevel && progress(for: word.id).masteryState >= 2
        }.count
    }

    func accessibleWordCount(maxLevel: Int) -> Int {
        WordCatalog.words.filter { $0.levelIndex <= maxLevel }.count
    }

    var todayCompletedUnits: Int {
        stats.reviewsDoneToday + (stats.lessonsDoneToday * 6)
    }

    func spendCoins(_ amount: Int) -> Bool {
        guard amount > 0, stats.goldCoins >= amount else { return false }
        stats.goldCoins -= amount
        persist()
        return true
    }

    private func seedMissingWords() {
        var changed = false
        for word in WordCatalog.words where wordProgress[word.id] == nil {
            wordProgress[word.id] = .fresh
            changed = true
        }
        if changed { persist() }
    }

    private func updatedStreak(from stats: UserStats) -> UserStats {
        var next = stats
        let now = Date()
        let hours = now.timeIntervalSince(stats.lastActiveTime) / 3600
        if hours < 48 {
            if hours >= 12 {
                next.streak += 1
            }
        } else {
            next.streak = 1
        }
        next.lastActiveTime = now
        return next
    }

    private func persist() {
        let state = PersistedState(stats: stats, wordProgress: wordProgress, chatMessages: chatMessages)
        do {
            let data = try JSONEncoder().encode(state)
            try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("Failed to persist progress: \(error)")
        }
    }

    private static func load(from url: URL) -> PersistedState? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(PersistedState.self, from: data)
    }

    private static func defaultURL() -> URL {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return folder.appendingPathComponent("Basic850/progress.json")
    }
}
