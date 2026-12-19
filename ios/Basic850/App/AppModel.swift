import Foundation
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    let progress = ProgressStore()
    let speech = SpeechService()
    let subscriptions = SubscriptionStore()
    let gemini = GeminiClient()

    @Published var selectedTab: AppTab = .learn
    @Published var showPaywall = false
    @Published var activeLesson: LessonSession?
    @Published var activeStudy: StudySession?
    @Published var isTutorBusy = false
    @Published var grammarResult: String?
    @Published var geminiKeyDraft = KeychainStore.loadAPIKey()

    enum AppTab: Hashable {
        case learn, words, practice, me
    }

    var maxAccessibleLevel: Int { subscriptions.maxAccessibleLevel }

    func bootstrap() async {
        progress.refreshTodayIfNeeded()
        if progress.chatMessages.isEmpty {
            progress.resetChat(welcome: OfflineTutor.welcome)
        }
        await subscriptions.start()
    }

    func openLevel(_ level: Int) {
        if subscriptions.canAccess(level: level) {
            return
        }
        showPaywall = true
    }

    func startLesson(level: Int) {
        guard subscriptions.canAccess(level: level) else {
            showPaywall = true
            return
        }
        let questions = LessonEngine.makeQuestions(forLevel: level)
        guard !questions.isEmpty else { return }
        activeLesson = LessonSession(level: level, questions: questions)
        if questions[0].type == .listening {
            speech.speak(questions[0].targetWord.word)
        }
    }

    func startStudy(_ mode: StudyMode, words: [Word]? = nil) {
        progress.refreshTodayIfNeeded()
        let selected = words ?? studyWords(for: mode)
        guard !selected.isEmpty else { return }
        activeStudy = StudySession(mode: mode, words: selected)
        speech.speak(selected[0].word)
    }

    func studyWords(for mode: StudyMode) -> [Word] {
        let maxLevel = maxAccessibleLevel
        switch mode {
        case .dailyReview:
            return Array(progress.reviewQueue(maxLevel: maxLevel).prefix(20))
        case .weakWords:
            return Array(progress.weakWords(maxLevel: maxLevel).prefix(20))
        case .flashcards:
            let learned = WordCatalog.words.filter {
                $0.levelIndex <= maxLevel && progress.progress(for: $0.id).masteryState > 0
            }
            if !learned.isEmpty {
                return Array(learned.shuffled().prefix(16))
            }
            return Array(WordCatalog.words(forLevel: min(progress.stats.lastCompletedLevel + 1, maxLevel)).prefix(10))
        }
    }

    func saveGeminiKey() {
        KeychainStore.saveAPIKey(geminiKeyDraft.trimmingCharacters(in: .whitespacesAndNewlines))
        geminiKeyDraft = KeychainStore.loadAPIKey()
    }

    func sendChat(_ text: String) async {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        progress.appendChat(ChatMessage(sender: .user, content: trimmed))
        isTutorBusy = true
        defer { isTutorBusy = false }

        if subscriptions.isPremium && KeychainStore.hasAPIKey {
            do {
                let raw = try await gemini.generate(prompt: trimmed, systemPrompt: OfflineTutor.chatSystemPrompt)
                let split = OfflineTutor.splitGeminiReply(raw)
                progress.appendChat(ChatMessage(sender: .tutor, content: split.content, translation: split.translation))
                return
            } catch {
                progress.appendChat(
                    ChatMessage(
                        sender: .tutor,
                        content: "I cannot reach Gemini now. Let us keep talking offline.",
                        translation: error.localizedDescription
                    )
                )
            }
        }

        progress.appendChat(OfflineTutor.chatReply(to: trimmed))
    }

    func checkGrammar(_ sentence: String) async {
        isTutorBusy = true
        defer { isTutorBusy = false }
        if subscriptions.isPremium && KeychainStore.hasAPIKey {
            let prompt = """
            Check this English sentence written by a beginner: "\(sentence)".
            Provide a supportive review with Correction, Word Usage, and Better Phrase.
            Keep it brief, in English and Chinese.
            """
            do {
                grammarResult = try await gemini.generate(prompt: prompt, systemPrompt: nil)
                return
            } catch {
                grammarResult = OfflineTutor.grammarReview(for: sentence) + "\n\n" + error.localizedDescription
                return
            }
        }
        grammarResult = OfflineTutor.grammarReview(for: sentence)
        if !subscriptions.isPremium {
            grammarResult? += "\n\n开通会员并填写 Gemini Key 后，可使用云端语法教练。离线评阅始终可用。"
        }
    }
}

@MainActor
final class LessonSession: ObservableObject {
    let level: Int
    let questions: [QuizQuestion]

    @Published var index = 0
    @Published var selectedOption: String?
    @Published var builtTokens: [String] = []
    @Published var typedAnswer = ""
    @Published var answered = false
    @Published var isCorrect = false
    @Published var score = 0
    @Published var result: LessonResult?
    @Published var revealedHint = false

    init(level: Int, questions: [QuizQuestion]) {
        self.level = level
        self.questions = questions
    }

    var current: QuizQuestion { questions[index] }
    var total: Int { questions.count }
    var poolTokens: [String] {
        (LessonEngine.tokenize(current.targetWord.exampleSentence) + current.distractorTokens).shuffled()
    }

    func select(_ option: String) {
        guard !answered else { return }
        selectedOption = option
    }

    func addToken(_ token: String) {
        guard !answered else { return }
        builtTokens.append(token)
    }

    func removeLastToken() {
        guard !answered, !builtTokens.isEmpty else { return }
        builtTokens.removeLast()
    }

    func check(progress: ProgressStore) {
        guard !answered else { return }
        isCorrect = LessonEngine.isCorrect(
            question: current,
            selectedOption: selectedOption,
            builtTokens: builtTokens,
            typedAnswer: typedAnswer
        )
        if isCorrect { score += 1 }
        answered = true
        progress.recordLessonAnswer(wordID: current.targetWord.id, correct: isCorrect)
    }

    func goNext(progress: ProgressStore) {
        if index + 1 < questions.count {
            index += 1
            selectedOption = nil
            builtTokens = []
            typedAnswer = ""
            answered = false
            isCorrect = false
            revealedHint = false
        } else {
            let passed = Double(score) / Double(total) >= 0.7
            let reward = progress.applyLessonReward(level: level, passed: passed, score: score)
            result = LessonResult(
                score: score,
                maxScore: total,
                xpEarned: reward.xp,
                coinsEarned: reward.coins,
                passed: passed
            )
        }
    }
}

@MainActor
final class StudySession: ObservableObject {
    let mode: StudyMode
    let words: [Word]

    @Published var index = 0
    @Published var flipped = false
    @Published var finished = false
    @Published var gradedCount = 0

    init(mode: StudyMode, words: [Word]) {
        self.mode = mode
        self.words = words
    }

    var current: Word { words[index] }
    var total: Int { words.count }

    func flip() {
        flipped.toggle()
    }

    func grade(_ grade: ReviewGrade, progress: ProgressStore) {
        progress.gradeReview(wordID: current.id, grade: grade)
        gradedCount += 1
        if index + 1 < words.count {
            index += 1
            flipped = false
        } else {
            finished = true
        }
    }
}
