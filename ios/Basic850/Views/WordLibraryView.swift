import SwiftUI

struct WordLibraryView: View {
    @EnvironmentObject private var progress: ProgressStore
    @EnvironmentObject private var speech: SpeechService
    @State private var query = ""
    @State private var category: WordCategory = .all
    @State private var bookmarksOnly = false

    var body: some View {
        NavigationStack {
            List(filtered) { word in
                WordRow(word: word)
            }
            .listStyle(.plain)
            .navigationTitle("词库")
            .searchable(text: $query, prompt: "搜索单词或中文")
            .toolbar {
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
                Text(word.word).font(.title3.bold()).foregroundStyle(AppTheme.teal)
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
        .accessibilityIdentifier("word_card_\(word.word)")
    }

    private func masteryLabel(_ value: Int) -> String {
        switch value {
        case 2: return "已掌握"
        case 1: return "复习中"
        default: return "未学习"
        }
    }
}
