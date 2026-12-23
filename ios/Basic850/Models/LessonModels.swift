import Foundation

enum QuestionType: String, Codable {
    case englishToChinese
    case chineseToEnglish
    case listening
    case cloze
    case sentenceBuild
    case spelling
}

struct QuizQuestion: Identifiable, Hashable {
    let id: UUID
    let type: QuestionType
    let targetWord: Word
    let prompt: String
    let options: [String]
    let correctAnswer: String
    let sentencePlaceholder: String
    let distractorTokens: [String]

    init(
        type: QuestionType,
        targetWord: Word,
        prompt: String,
        options: [String] = [],
        correctAnswer: String,
        sentencePlaceholder: String = "",
        distractorTokens: [String] = []
    ) {
        self.id = UUID()
        self.type = type
        self.targetWord = targetWord
        self.prompt = prompt
        self.options = options
        self.correctAnswer = correctAnswer
        self.sentencePlaceholder = sentencePlaceholder
        self.distractorTokens = distractorTokens
    }
}

struct LessonResult: Hashable {
    let score: Int
    let maxScore: Int
    let xpEarned: Int
    let coinsEarned: Int
    let passed: Bool
}

struct ChatMessage: Identifiable, Codable, Hashable {
    var id: UUID
    var sender: Sender
    var content: String
    var translation: String?
    var timestamp: Date

    enum Sender: String, Codable {
        case user
        case tutor
    }

    init(id: UUID = UUID(), sender: Sender, content: String, translation: String? = nil, timestamp: Date = Date()) {
        self.id = id
        self.sender = sender
        self.content = content
        self.translation = translation
        self.timestamp = timestamp
    }
}
