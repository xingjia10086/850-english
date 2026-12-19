import Foundation

enum LessonEngine {
    static func makeQuestions(forLevel level: Int) -> [QuizQuestion] {
        let levelWords = WordCatalog.words(forLevel: level)
        guard !levelWords.isEmpty else { return [] }
        let otherWords = WordCatalog.words.filter { $0.levelIndex != level }

        var questions: [QuizQuestion] = []

        let w1 = levelWords.randomElement()!
        questions.append(
            QuizQuestion(
                type: .englishToChinese,
                targetWord: w1,
                prompt: "这个单词的中文意思是？",
                options: distractors(correct: w1.translation, pool: (levelWords + otherWords).map(\.translation), excluding: w1.translation),
                correctAnswer: w1.translation
            )
        )

        let w2 = levelWords.filter { $0.id != w1.id }.randomElement() ?? w1
        questions.append(
            QuizQuestion(
                type: .chineseToEnglish,
                targetWord: w2,
                prompt: "选出对应的英文单词：\(w2.translation)",
                options: distractors(correct: w2.word, pool: (levelWords + otherWords).map(\.word), excluding: w2.word),
                correctAnswer: w2.word
            )
        )

        let w3 = levelWords.randomElement()!
        questions.append(
            QuizQuestion(
                type: .listening,
                targetWord: w3,
                prompt: "听发音，选出你听到的单词。",
                options: distractors(correct: w3.word, pool: (levelWords + otherWords).map(\.word), excluding: w3.word),
                correctAnswer: w3.word
            )
        )

        let w4 = levelWords.randomElement()!
        let cloze = w4.exampleSentence.replacingOccurrences(of: w4.word, with: "______", options: .caseInsensitive)
        questions.append(
            QuizQuestion(
                type: .cloze,
                targetWord: w4,
                prompt: "根据句意填空：\(w4.exampleTranslation)",
                options: distractors(correct: w4.word, pool: (levelWords + otherWords).map(\.word), excluding: w4.word),
                correctAnswer: w4.word,
                sentencePlaceholder: cloze
            )
        )

        let w5 = levelWords.filter { $0.id != w4.id }.randomElement() ?? w4
        let tokens = tokenize(w5.exampleSentence)
        let extras = ["you", "good", "water", "like", "they"].filter { extra in
            !tokens.contains { $0.caseInsensitiveCompare(extra) == .orderedSame }
        }
        questions.append(
            QuizQuestion(
                type: .sentenceBuild,
                targetWord: w5,
                prompt: "把词卡排成句子：\(w5.exampleTranslation)",
                correctAnswer: tokens.joined(separator: " "),
                distractorTokens: extras
            )
        )

        let w6 = levelWords.filter { $0.id != w5.id }.randomElement() ?? w5
        questions.append(
            QuizQuestion(
                type: .spelling,
                targetWord: w6,
                prompt: "根据中文和音标拼写：\(w6.translation)  \(w6.ipa)",
                correctAnswer: w6.word
            )
        )

        return questions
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
