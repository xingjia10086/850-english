import SwiftUI

struct PracticeView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var progress: ProgressStore
    @State private var mode = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                studyStrip
                Picker("练习模式", selection: $mode) {
                    Text("伴聊").tag(0)
                    Text("评阅").tag(1)
                }
                .pickerStyle(.segmented)
                .padding()

                if mode == 0 {
                    ChatPracticeView()
                } else {
                    GrammarPracticeView()
                }
            }
            .background(AppTheme.cream.ignoresSafeArea())
            .navigationTitle("练习")
        }
    }

    private var studyStrip: some View {
        let today = progress.reviewQueue(maxLevel: model.maxAccessibleLevel).count
        let weak = progress.weakWords(maxLevel: model.maxAccessibleLevel).count
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                practiceChip("今日复习 \(today)", enabled: today > 0, id: "practice_review") {
                    model.startStudy(.dailyReview)
                }
                practiceChip("错词 \(weak)", enabled: weak > 0, id: "practice_weak") {
                    model.startStudy(.weakWords)
                }
                practiceChip("闪卡", enabled: true, id: "practice_flashcards") {
                    model.startStudy(.flashcards)
                }
            }
            .padding(.horizontal)
            .padding(.top, 8)
        }
    }

    private func practiceChip(_ title: String, enabled: Bool, id: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .buttonStyle(.borderedProminent)
            .tint(enabled ? AppTheme.teal : .gray)
            .disabled(!enabled)
            .accessibilityIdentifier(id)
    }
}

private struct ChatPracticeView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var speech: SpeechService
    @EnvironmentObject private var subscriptions: SubscriptionStore
    @State private var draft = ""
    @State private var revealed: Set<UUID> = []

    private let prompts = [
        "How are you today?",
        "I like bread and fruit.",
        "The sun is bright.",
        "Tell me about your family."
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading) {
                    Text("Lily · 基础英语陪练").font(.headline)
                    Text(subscriptions.isPremium && KeychainStore.hasAPIKey ? "Gemini 在线模式" : "离线陪练模式")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("重置") {
                    progress.resetChat(welcome: OfflineTutor.welcome)
                }
                .accessibilityIdentifier("clear_chat_button")
            }
            .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack {
                    ForEach(prompts, id: \.self) { prompt in
                        Button(prompt) {
                            Task { await model.sendChat(prompt) }
                        }
                        .buttonStyle(.bordered)
                        .disabled(model.isTutorBusy)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
            }

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(progress.chatMessages) { message in
                            bubble(message)
                                .id(message.id)
                        }
                        if model.isTutorBusy {
                            Text("Lily 正在回复…").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding()
                }
                .onChange(of: progress.chatMessages.count) { _, _ in
                    if let last = progress.chatMessages.last {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }

            HStack {
                TextField("用英语说一句…", text: $draft)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityIdentifier("chat_input")
                Button {
                    let text = draft
                    draft = ""
                    Task { await model.sendChat(text) }
                } label: {
                    Image(systemName: "paperplane.fill")
                }
                .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || model.isTutorBusy)
                .accessibilityIdentifier("chat_send_button")
            }
            .padding()
        }
    }

    private func bubble(_ message: ChatMessage) -> some View {
        let isUser = message.sender == .user
        return VStack(alignment: isUser ? .trailing : .leading, spacing: 6) {
            Text(message.content)
                .padding(12)
                .background(isUser ? AppTheme.teal : AppTheme.card, in: RoundedRectangle(cornerRadius: 16))
                .foregroundStyle(isUser ? .white : AppTheme.ink)
            if !isUser {
                HStack {
                    if message.translation != nil {
                        Button(revealed.contains(message.id) ? "隐藏翻译" : "显示翻译") {
                            if revealed.contains(message.id) {
                                revealed.remove(message.id)
                            } else {
                                revealed.insert(message.id)
                            }
                        }
                        .font(.caption)
                    }
                    Button("朗读") { speech.speak(message.content) }
                        .font(.caption)
                }
                if revealed.contains(message.id), let translation = message.translation {
                    Text(translation).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: isUser ? .trailing : .leading)
    }
}

private struct GrammarPracticeView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var progress: ProgressStore
    @State private var text = ""
    @FocusState private var editorFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("写一两句英语。没有 Gemini Key 时使用离线评阅；填写 Key 且开通会员后可走云端教练。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                TextEditor(text: $text)
                    .focused($editorFocused)
                    .frame(minHeight: 120)
                    .padding(8)
                    .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityIdentifier("grammar_textarea")

                let nextLevel = min(progress.stats.lastCompletedLevel + 1, model.maxAccessibleLevel)
                let chips = WordCatalog.words(forLevel: nextLevel)
                FlexibleWordChips(words: chips.map(\.word)) { word in
                    if text.isEmpty || text.hasSuffix(" ") {
                        text += word
                    } else {
                        text += " \(word)"
                    }
                }

                if let result = model.grammarResult {
                    Text(result)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppTheme.card, in: RoundedRectangle(cornerRadius: 16))
                        .accessibilityIdentifier("grammar_result_card")
                }
            }
            .padding()
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            HStack {
                Button("清空") {
                    text = ""
                    model.grammarResult = nil
                    editorFocused = false
                }
                .buttonStyle(.bordered)
                Spacer()
                Button("开始评阅") {
                    editorFocused = false
                    Task { await model.checkGrammar(text) }
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.teal)
                .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || model.isTutorBusy)
                .accessibilityIdentifier("grammar_submit_button")
            }
            .padding()
            .background(.bar)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("完成") { editorFocused = false }
            }
        }
    }
}

private struct FlexibleWordChips: View {
    let words: [String]
    let onTap: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("本关可用词汇").font(.caption.bold())
            WrapHStack(words: words, onTap: onTap)
        }
    }
}

private struct WrapHStack: View {
    let words: [String]
    let onTap: (String) -> Void

    var body: some View {
        FlexibleChipLayout(spacing: 8) {
            ForEach(words, id: \.self) { word in
                Button(word) { onTap(word) }
                    .buttonStyle(.bordered)
            }
        }
    }
}
