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
    @Published var isTutorBusy = false
    @Published var grammarResult: String?
    @Published var geminiKeyDraft = KeychainStore.loadAPIKey()

    enum AppTab: Hashable {
        case learn, words, practice, me
    }

    func bootstrap() async {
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

    func check() {
        guard !answered else { return }
        isCorrect = LessonEngine.isCorrect(
            question: current,
            selectedOption: selectedOption,
            builtTokens: builtTokens,
            typedAnswer: typedAnswer
        )
        if isCorrect { score += 1 }
        answered = true
    }

    func goNext(progress: ProgressStore) {
        if index + 1 < questions.count {
            index += 1
            selectedOption = nil
            builtTokens = []
            typedAnswer = ""
            answered = false
            isCorrect = false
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
