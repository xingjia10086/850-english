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

    func markLevelMastered(_ level: Int) {
        for word in WordCatalog.words(forLevel: level) {
            var current = progress(for: word.id)
            current.masteryState = 2
            wordProgress[word.id] = current
        }
        persist()
    }

    func markOnboardingSeen() {
        stats.hasSeenOnboarding = true
        persist()
    }

    func applyLessonReward(level: Int, passed: Bool, score: Int) -> (xp: Int, coins: Int) {
        guard passed else { return (0, 0) }
        let xp = 100
        let coins = 25 + (score * 5)
        markLevelMastered(level)
        stats = updatedStreak(from: stats)
        stats.xp += xp
        stats.goldCoins += coins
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
