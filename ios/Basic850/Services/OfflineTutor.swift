import Foundation

enum OfflineTutor {
    static let welcome = ChatMessage(
        sender: .tutor,
        content: "Hello! I am Lily. I can talk with you using simple Basic English. How are you today?",
        translation: "你好！我是莉莉。我可以用简单的基础英语和你聊天。你今天怎么样？"
    )

    static let chatSystemPrompt = """
    You are Lily, a cheerful English tutor. The user is a beginner learning Ogden Basic English 850.
    Always chat in extremely simple English, 1 to 3 short sentences.
    At the end, append an accurate Chinese translation in square brackets.
    If the user makes a small mistake, gently correct it first.
    Keep the conversation friendly and about daily life.
    """

    static func chatReply(to message: String) -> ChatMessage {
        let lower = message.lowercased()
        if lower.contains("how are you") {
            return ChatMessage(sender: .tutor, content: "I am good, thank you. How are you?", translation: "我很好，谢谢。你怎么样？")
        }
        if lower.contains("food") || lower.contains("eat") || lower.contains("bread") {
            return ChatMessage(sender: .tutor, content: "Food is good. I like bread and fruit. What food do you like?", translation: "食物很好。我喜欢面包和水果。你喜欢什么食物？")
        }
        if lower.contains("friend") {
            return ChatMessage(sender: .tutor, content: "A good friend is kind. Do you have a good friend?", translation: "好朋友很友善。你有好朋友吗？")
        }
        if lower.contains("weather") || lower.contains("rain") || lower.contains("sun") {
            return ChatMessage(sender: .tutor, content: "The weather is important. Is the sun bright today?", translation: "天气很重要。今天阳光灿烂吗？")
        }
        if lower.contains("family") || lower.contains("mother") || lower.contains("father") {
            return ChatMessage(sender: .tutor, content: "Family is warm. Tell me about your family.", translation: "家庭很温暖。跟我说说你的家人吧。")
        }
        if lower.contains("work") || lower.contains("school") {
            return ChatMessage(sender: .tutor, content: "Work and school take time. What do you do today?", translation: "工作和学校都要花时间。你今天做什么？")
        }
        if lower.contains("happy") || lower.contains("good") {
            return ChatMessage(sender: .tutor, content: "That is good. What makes you happy?", translation: "那很好。什么让你快乐？")
        }
        if lower.contains("name") {
            return ChatMessage(sender: .tutor, content: "My name is Lily. What is your name?", translation: "我叫莉莉。你叫什么名字？")
        }
        return ChatMessage(
            sender: .tutor,
            content: "That is a good start. Please say one short sentence about your day.",
            translation: "这是个不错的开始。请用一句短句说说你的一天。"
        )
    }

    static func grammarReview(for sentence: String) -> String {
        let trimmed = sentence.trimmingCharacters(in: .whitespacesAndNewlines)
        var notes: [String] = []

        if trimmed.isEmpty {
            return "请先写一句英语。"
        }
        if trimmed.first?.isUppercase != true {
            notes.append("Correction: Start the sentence with a capital letter. / 句子开头请用大写字母。")
        }
        if let last = trimmed.last, !".!?".contains(last) {
            notes.append("Correction: End with a period, question mark, or exclamation mark. / 句末请加上标点。")
        }
        if trimmed.lowercased().contains("i wanting") {
            notes.append("Correction: Say “I want”, not “I wanting”. / 请说 I want，不要说 I wanting。")
        }
        if trimmed.lowercased().contains("because and") {
            notes.append("Correction: Use either “because” or “and”, not both together. / because 和 and 不要叠用。")
        }
        if trimmed.lowercased().contains("i am go") {
            notes.append("Correction: Say “I go” or “I am going”. / 请说 I go 或 I am going。")
        }
        if trimmed.lowercased().contains("he go ") || trimmed.lowercased().hasSuffix("he go") {
            notes.append("Correction: Say “he goes”. / 请说 he goes。")
        }
        if trimmed.lowercased().contains("more better") {
            notes.append("Correction: Say “better”, not “more better”. / 请说 better，不要说 more better。")
        }

        if notes.isEmpty {
            notes.append("Correction: Great! Your sentence looks clear in Basic English. / 很好，这句基础英语清楚可读。")
        }
        notes.append("Word Usage: Keep words short and common. Prefer Basic 850 words when you can. / 尽量使用简短、常见的基础词。")
        notes.append("Better Phrase: I want to do good work and make my family happy. / 我想把事情做好，让家人快乐。")
        notes.append("当前为离线评阅。若要使用 Gemini，请在「我的」中填写自己的 API Key。")
        return notes.joined(separator: "\n\n")
    }

    static func splitGeminiReply(_ raw: String) -> (content: String, translation: String?) {
        guard let start = raw.firstIndex(of: "["), let end = raw.lastIndex(of: "]"), end > start else {
            return (raw.trimmingCharacters(in: .whitespacesAndNewlines), nil)
        }
        let translation = String(raw[raw.index(after: start)..<end]).trimmingCharacters(in: .whitespacesAndNewlines)
        let content = String(raw[..<start]).trimmingCharacters(in: .whitespacesAndNewlines)
        return (content.isEmpty ? raw : content, translation.isEmpty ? nil : translation)
    }
}
