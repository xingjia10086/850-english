import Foundation

enum LessonEngine {
    static func makeQuestions(forLevel level: Int) -> [QuizQuestion] {
        makeQuestions(for: WordCatalog.words(forLevel: level).shuffled())
    }

    static func makeQuestions(for words: [Word]) -> [QuizQuestion] {
        guard !words.isEmpty else { return [] }
        let types: [QuestionType] = [
            .englishToChinese, .chineseToEnglish, .listening, .cloze, .sentenceBuild, .spelling
        ]
        return words.enumerated().map { index, word in
            makeQuestion(type: types[index % types.count], word: word)
        }
    }

    static func makeQuestion(type: QuestionType, word: Word) -> QuizQuestion {
        let others = WordCatalog.words.filter { $0.id != word.id }
        switch type {
        case .englishToChinese:
            return QuizQuestion(
                type: type,
                targetWord: word,
                prompt: "这个单词的中文意思是？",
                options: distractors(correct: word.translation, pool: others.map(\.translation), excluding: word.translation),
                correctAnswer: word.translation
            )
        case .chineseToEnglish:
            return QuizQuestion(
                type: type,
                targetWord: word,
                prompt: "选出对应的英文单词：\(word.translation)",
                options: distractors(correct: word.word, pool: others.map(\.word), excluding: word.word),
                correctAnswer: word.word
            )
        case .listening:
            return QuizQuestion(
                type: type,
                targetWord: word,
                prompt: "听发音，选出你听到的单词。",
                options: distractors(correct: word.word, pool: others.map(\.word), excluding: word.word),
                correctAnswer: word.word
            )
        case .cloze:
            let cloze = word.exampleSentence.replacingOccurrences(of: word.word, with: "______", options: .caseInsensitive)
            return QuizQuestion(
                type: type,
                targetWord: word,
                prompt: "根据句意填空：\(word.exampleTranslation)",
                options: distractors(correct: word.word, pool: others.map(\.word), excluding: word.word),
                correctAnswer: word.word,
                sentencePlaceholder: cloze
            )
        case .sentenceBuild:
            let tokens = tokenize(word.exampleSentence)
            let extras = ["you", "good", "water", "like", "they"].filter { extra in
                !tokens.contains { $0.caseInsensitiveCompare(extra) == .orderedSame }
            }
            return QuizQuestion(
                type: type,
                targetWord: word,
                prompt: "把词卡排成句子：\(word.exampleTranslation)",
                correctAnswer: tokens.joined(separator: " "),
                distractorTokens: extras
            )
        case .spelling:
            return QuizQuestion(
                type: type,
                targetWord: word,
                prompt: "根据中文和音标拼写：\(word.translation)  \(word.ipa)",
                correctAnswer: word.word
            )
        }
    }

    static func tokenize(_ sentence: String) -> [String] {
        sentence
            .replacingOccurrences(of: ".", with: "")
            .replacingOccurrences(of: "?", with: "")
            .replacingOccurrences(of: "!", with: "")
            .replacingOccurrences(of: ",", with: "")
            .split(separator: " ")
            .map(String.init)
            .filter { !$0.isEmpty }
    }

    static func isCorrect(question: QuizQuestion, selectedOption: String?, builtTokens: [String], typedAnswer: String) -> Bool {
        switch question.type {
        case .englishToChinese, .chineseToEnglish, .listening, .cloze:
            return selectedOption == question.correctAnswer
        case .sentenceBuild:
            return builtTokens.joined(separator: " ").caseInsensitiveCompare(question.correctAnswer) == .orderedSame
        case .spelling:
            return typedAnswer.trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare(question.correctAnswer) == .orderedSame
        }
    }

    private static func distractors(correct: String, pool: [String], excluding: String) -> [String] {
        let unique = Array(Set(pool.filter { $0 != excluding })).shuffled()
        return (Array(unique.prefix(3)) + [correct]).shuffled()
    }
}
