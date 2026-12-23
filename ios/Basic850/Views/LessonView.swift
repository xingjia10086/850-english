import SwiftUI

struct LessonView: View {
    @ObservedObject var session: LessonSession
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var speech: SpeechService
    @State private var shuffledPool: [String] = []

    var body: some View {
        NavigationStack {
            Group {
                if let result = session.result {
                    resultView(result)
                } else {
                    questionView
                }
            }
            .background(AppTheme.cream.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { model.activeLesson = nil }
                        .accessibilityIdentifier("quiz_close")
                }
            }
        }
        .onAppear { reshufflePool() }
        .onChange(of: session.index) { _, _ in
            reshufflePool()
            if session.current.type == .listening {
                speech.speak(session.current.targetWord.word)
            }
        }
    }

    private var questionView: some View {
        VStack(alignment: .leading, spacing: 16) {
            ProgressView(value: Double(session.index), total: Double(session.total))
                .tint(AppTheme.teal)
            Text("\(session.index + 1) / \(session.total)")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(session.current.prompt)
                .font(.title3.bold())
                .foregroundStyle(AppTheme.ink)

            questionBody
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)

            if session.answered {
                feedback
            }

            Button(session.answered ? "继续" : "检查答案") {
                if session.answered {
                    session.goNext(progress: progress)
                } else {
                    session.check(progress: progress)
                    speech.speak(session.current.targetWord.word)
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(session.answered ? (session.isCorrect ? AppTheme.success : AppTheme.danger) : AppTheme.teal)
            .controlSize(.large)
            .frame(maxWidth: .infinity)
            .disabled(!session.answered && !canCheck)
            .accessibilityIdentifier("quiz_action_button")
        }
        .padding(20)
    }

    @ViewBuilder
    private var questionBody: some View {
        switch session.current.type {
        case .englishToChinese:
            VStack(spacing: 16) {
                Text(session.current.targetWord.word)
                    .font(.system(size: 40, weight: .bold))
                    .accessibilityIdentifier("quiz_word_display")
                speakButton(session.current.targetWord.word)
                optionList
            }
        case .chineseToEnglish:
            VStack(spacing: 16) {
                Text(session.current.targetWord.translation)
                    .font(.largeTitle.bold())
                optionList
            }
        case .listening:
            VStack(spacing: 16) {
                Button {
                    speech.speak(session.current.targetWord.word)
                } label: {
                    Image(systemName: "speaker.wave.2.circle.fill")
                        .font(.system(size: 84))
                        .foregroundStyle(AppTheme.teal)
                }
                .accessibilityIdentifier("listening_audio_button")
                Text("点击播放发音").font(.caption).foregroundStyle(.secondary)
                optionList
            }
        case .cloze:
            VStack(spacing: 16) {
                Text(session.current.sentencePlaceholder)
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 16))
                optionList
            }
        case .sentenceBuild:
            sentenceBuilder
        case .spelling:
            VStack(spacing: 16) {
                if session.revealedHint {
                    Text(hint)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    Button("花 5 金币看提示") {
                        if progress.spendCoins(5) {
                            session.revealedHint = true
                        }
                    }
                    .disabled(progress.stats.goldCoins < 5)
                    .accessibilityIdentifier("spelling_hint_button")
                }
                TextField("输入拼写", text: $session.typedAnswer)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .multilineTextAlignment(.center)
                    .font(.title.bold())
                    .padding()
                    .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 14))
                    .disabled(session.answered)
                    .accessibilityIdentifier("spelling_input")
            }
        }
    }

    private var optionList: some View {
        VStack(spacing: 10) {
            ForEach(Array(session.current.options.enumerated()), id: \.offset) { index, option in
                Button {
                    session.select(option)
                } label: {
                    HStack {
                        Text(String(UnicodeScalar(65 + index)!))
                            .font(.caption.bold())
                            .frame(width: 28, height: 28)
                            .background(session.selectedOption == option ? AppTheme.teal : Color.gray.opacity(0.2), in: Circle())
                            .foregroundStyle(session.selectedOption == option ? .white : AppTheme.ink)
                        Text(option)
                            .font(.headline)
                            .foregroundStyle(AppTheme.ink)
                        Spacer()
                    }
                    .padding()
                    .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(session.selectedOption == option ? AppTheme.teal : Color.clear, lineWidth: 2)
                    )
                }
                .disabled(session.answered)
                .accessibilityIdentifier("quiz_option_\(index)")
            }
        }
    }

    private var sentenceBuilder: some View {
        VStack(alignment: .leading, spacing: 16) {
            FlowWrap(tokens: session.builtTokens, filled: true) { _ in
                session.removeLastToken()
            }
            .frame(minHeight: 88)
            .padding(10)
            .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 14))

            Text("可用词卡").font(.caption).foregroundStyle(.secondary)
            FlowWrap(tokens: shuffledPool, filled: false) { token in
                let used = session.builtTokens.filter { $0 == token }.count
                let available = shuffledPool.filter { $0 == token }.count
                if used < available {
                    session.addToken(token)
                }
            }
        }
    }

    private var feedback: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(session.isCorrect ? "完全正确" : "正确答案：\(session.current.correctAnswer)")
                .font(.headline)
                .foregroundStyle(session.isCorrect ? AppTheme.success : AppTheme.danger)
            Text(session.current.targetWord.exampleSentence)
            Text(session.current.targetWord.exampleTranslation)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background((session.isCorrect ? AppTheme.success : AppTheme.danger).opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
        .accessibilityIdentifier("result_panel")
    }

    private func resultView(_ result: LessonResult) -> some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: result.passed ? "checkmark.seal.fill" : "arrow.counterclockwise.circle.fill")
                .font(.system(size: 72))
                .foregroundStyle(result.passed ? AppTheme.success : AppTheme.danger)
                .accessibilityIdentifier("completed_icon")
            Text(result.passed ? "本关完成" : "再练一次")
                .font(.largeTitle.bold())
            Text("答对 \(result.score) / \(result.maxScore) 题")
                .foregroundStyle(.secondary)
            if result.passed {
                Text("+\(result.xpEarned) XP    +\(result.coinsEarned) 金币")
                    .font(.headline)
                Text("这些词已进入复习队列，记得回来巩固。")
                    .foregroundStyle(.secondary)
            } else {
                Text("至少答对 70% 才能解锁下一关。错词会进入加练。")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if result.passed {
                Button("马上复习本关") {
                    let words = WordCatalog.words(forLevel: session.level)
                    model.activeLesson = nil
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(400))
                        model.startStudy(.flashcards, words: words)
                    }
                }
                .buttonStyle(.bordered)
                .tint(AppTheme.teal)
            }
            Button("返回路径") { model.activeLesson = nil }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.teal)
                .controlSize(.large)
                .accessibilityIdentifier("completed_continue_button")
        }
        .padding(24)
    }

    private var canCheck: Bool {
        switch session.current.type {
        case .sentenceBuild:
            return !session.builtTokens.isEmpty
        case .spelling:
            return !session.typedAnswer.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        default:
            return session.selectedOption != nil
        }
    }

    private var hint: String {
        let word = session.current.correctAnswer
        guard word.count > 1 else { return word }
        if word.count > 3 {
            return "提示：\(word.first!)\(String(repeating: "_", count: word.count - 2))\(word.last!)（\(word.count) 个字母）"
        }
        return "提示：\(word.first!)\(String(repeating: "_", count: word.count - 1))（\(word.count) 个字母）"
    }

    private func speakButton(_ text: String) -> some View {
        Button {
            speech.speak(text)
        } label: {
            Label("听发音", systemImage: "speaker.wave.2.fill")
        }
    }

    private func reshufflePool() {
        guard session.result == nil else { return }
        shuffledPool = (LessonEngine.tokenize(session.current.targetWord.exampleSentence) + session.current.distractorTokens).shuffled()
    }
}

private struct FlowWrap: View {
    let tokens: [String]
    let filled: Bool
    let onTap: (String) -> Void

    var body: some View {
        FlexibleChipLayout(spacing: 8) {
            ForEach(Array(tokens.enumerated()), id: \.offset) { _, token in
                Button(token) { onTap(token) }
                    .buttonStyle(.bordered)
                    .tint(filled ? AppTheme.teal : AppTheme.ink)
            }
        }
    }
}

struct FlexibleChipLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(in: proposal.width ?? 0, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(in: bounds.width, subviews: subviews)
        for (index, origin) in result.origins.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y), proposal: .unspecified)
        }
    }

    private func arrange(in width: CGFloat, subviews: Subviews) -> (origins: [CGPoint], size: CGSize) {
        var origins: [CGPoint] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
            maxX = max(maxX, x)
        }
        return (origins, CGSize(width: max(width, maxX), height: y + rowHeight))
    }
}
