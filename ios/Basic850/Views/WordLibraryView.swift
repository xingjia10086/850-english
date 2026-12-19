import SwiftUI

struct WordLibraryView: View {
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var model: AppModel
    @State private var query = ""
    @State private var category: WordCategory = .all
    @State private var bookmarksOnly = false
    @State private var selectedWord: Word?

    var body: some View {
        NavigationStack {
            List(filtered) { word in
                WordRow(word: word)
                    .contentShape(Rectangle())
                    .onTapGesture { selectedWord = word }
            }
            .listStyle(.plain)
            .navigationTitle("词库")
            .searchable(text: $query, prompt: "搜索单词或中文")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("闪卡") {
                        model.startStudy(.flashcards)
                    }
                    .accessibilityIdentifier("library_flashcards")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Toggle(isOn: $bookmarksOnly) {
                        Image(systemName: bookmarksOnly ? "bookmark.fill" : "bookmark")
                    }
                    .accessibilityIdentifier("bookmark_toggle")
                }
            }
            .safeAreaInset(edge: .top) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(WordCategory.allCases) { item in
                            Button(item.label) { category = item }
                                .buttonStyle(.bordered)
                                .tint(category == item ? AppTheme.teal : .secondary)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                }
                .background(.bar)
            }
            .sheet(item: $selectedWord) { word in
                WordDetailView(word: word)
            }
        }
    }

    private var filtered: [Word] {
        WordCatalog.words.filter { word in
            let matchesQuery = query.isEmpty
                || word.word.localizedCaseInsensitiveContains(query)
                || word.translation.contains(query)
            let matchesCategory = category == .all || word.category == category.rawValue
            let matchesBookmark = !bookmarksOnly || progress.progress(for: word.id).bookmarked
            return matchesQuery && matchesCategory && matchesBookmark
        }
    }
}

private struct WordRow: View {
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var speech: SpeechService
    let word: Word

    var body: some View {
        let state = progress.progress(for: word.id)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(word.word)
                    .font(.title3.bold())
                    .foregroundStyle(AppTheme.teal)
                    .accessibilityIdentifier("word_card_\(word.word)")
                Text(word.ipa).font(.caption).foregroundStyle(.secondary)
                Button {
                    speech.speak(word.word)
                } label: {
                    Image(systemName: "speaker.wave.2.fill")
                }
                .accessibilityIdentifier("tts_\(word.word)")
                Spacer()
                Text(masteryLabel(state.masteryState))
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.gray.opacity(0.12), in: Capsule())
                Button {
                    progress.toggleBookmark(wordID: word.id)
                } label: {
                    Image(systemName: state.bookmarked ? "bookmark.fill" : "bookmark")
                        .foregroundStyle(state.bookmarked ? .orange : .secondary)
                }
                .accessibilityIdentifier("bookmark_\(word.word)")
            }
            Text(word.translation).font(.headline)
            Text(word.exampleSentence)
            Text(word.exampleTranslation).font(.subheadline).foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
    }

    private func masteryLabel(_ value: Int) -> String {
        switch value {
        case 2: return "已掌握"
        case 1: return "复习中"
        default: return "未学习"
        }
    }
}

struct WordDetailView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var speech: SpeechService
    @EnvironmentObject private var subscriptions: SubscriptionStore
    @Environment(\.dismiss) private var dismiss
    let word: Word

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text(word.word)
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(AppTheme.ink)
                Text("\(word.ipa)  ·  \(word.translation)")
                    .font(.title3)
                    .foregroundStyle(AppTheme.teal)
                Text(word.exampleSentence).font(.title3)
                Text(word.exampleTranslation).foregroundStyle(.secondary)

                let state = progress.progress(for: word.id)
                LabeledContent("掌握", value: state.masteryState >= 2 ? "已掌握" : (state.masteryState == 1 ? "复习中" : "未学习"))
                LabeledContent("答对 / 答错", value: "\(state.correctCount) / \(state.wrongCount)")
                if let due = state.dueAt {
                    LabeledContent("下次复习", value: due.formatted(.dateTime.month().day().hour().minute().locale(Locale(identifier: "zh_CN"))))
                }

                HStack {
                    Button("听发音") { speech.speak(word.word) }
                    Button("慢速") { speech.speak(word.word, slow: true) }
                    Spacer()
                    Button(state.bookmarked ? "已收藏" : "收藏") {
                        progress.toggleBookmark(wordID: word.id)
                    }
                }
                .buttonStyle(.bordered)
                .tint(AppTheme.teal)

                Spacer()

                Button("用闪卡练这个词") {
                    dismiss()
                    if subscriptions.canAccess(level: word.levelIndex) {
                        model.startStudy(.flashcards, words: [word])
                    } else {
                        model.showPaywall = true
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.teal)
                .controlSize(.large)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("word_detail_flashcard")
            }
            .padding(24)
            .background(AppTheme.cream.ignoresSafeArea())
            .navigationTitle("单词详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
